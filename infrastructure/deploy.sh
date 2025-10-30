#!/bin/bash
set -e

#######################################
# SupportBro AWS EKS Deployment Script
#######################################

echo "========================================"
echo "  SupportBro - AWS EKS Deployment"
echo "========================================"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
AWS_REGION="${AWS_REGION:-us-east-1}"
CLUSTER_NAME="${CLUSTER_NAME:-supportbro-eks-cluster}"
TERRAFORM_DIR="./infrastructure/terraform"
K8S_DIR="./infrastructure/kubernetes"

# Functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_prerequisites() {
    log_info "Checking prerequisites..."
    
    local missing_tools=()
    
    if ! command -v aws &> /dev/null; then
        missing_tools+=("aws-cli")
    fi
    
    if ! command -v terraform &> /dev/null; then
        missing_tools+=("terraform")
    fi
    
    if ! command -v kubectl &> /dev/null; then
        missing_tools+=("kubectl")
    fi
    
    if ! command -v helm &> /dev/null; then
        missing_tools+=("helm")
    fi
    
    if [ ${#missing_tools[@]} -ne 0 ]; then
        log_error "Missing required tools: ${missing_tools[*]}"
        log_error "Please install them before continuing."
        exit 1
    fi
    
    log_info "All prerequisites met!"
}

configure_aws() {
    log_info "Checking AWS credentials..."
    
    if ! aws sts get-caller-identity &> /dev/null; then
        log_error "AWS credentials not configured!"
        log_info "Run: aws configure"
        exit 1
    fi
    
    log_info "AWS credentials configured successfully!"
}

deploy_terraform() {
    log_info "Deploying infrastructure with Terraform..."
    
    cd "$TERRAFORM_DIR"
    
    # Initialize Terraform
    log_info "Initializing Terraform..."
    terraform init
    
    # Plan
    log_info "Creating Terraform plan..."
    terraform plan -out=tfplan
    
    # Apply
    read -p "Do you want to apply this plan? (yes/no): " confirm
    if [ "$confirm" != "yes" ]; then
        log_warn "Deployment cancelled."
        exit 0
    fi
    
    log_info "Applying Terraform configuration..."
    terraform apply tfplan
    
    # Output
    log_info "Terraform deployment complete!"
    terraform output
    
    cd - > /dev/null
}

configure_kubectl() {
    log_info "Configuring kubectl for EKS..."
    
    aws eks update-kubeconfig \
        --region "$AWS_REGION" \
        --name "$CLUSTER_NAME"
    
    log_info "Testing cluster connection..."
    kubectl get nodes
    
    log_info "kubectl configured successfully!"
}

install_ingress_controller() {
    log_info "Installing NGINX Ingress Controller..."
    
    helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
    helm repo update
    
    helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
        --namespace ingress-nginx \
        --create-namespace \
        --set controller.service.type=LoadBalancer \
        --set controller.metrics.enabled=true \
        --set controller.podAnnotations."prometheus\.io/scrape"=true \
        --set controller.podAnnotations."prometheus\.io/port"=10254
    
    log_info "Waiting for LoadBalancer..."
    kubectl wait --namespace ingress-nginx \
        --for=condition=ready pod \
        --selector=app.kubernetes.io/component=controller \
        --timeout=120s
    
    log_info "NGINX Ingress Controller installed!"
}

install_cert_manager() {
    log_info "Installing cert-manager..."
    
    kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml
    
    log_info "Waiting for cert-manager..."
    kubectl wait --namespace cert-manager \
        --for=condition=ready pod \
        --selector=app.kubernetes.io/instance=cert-manager \
        --timeout=120s
    
    log_info "cert-manager installed!"
}

install_argocd() {
    log_info "Installing ArgoCD..."
    
    kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
    kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
    
    log_info "Waiting for ArgoCD..."
    kubectl wait --namespace argocd \
        --for=condition=ready pod \
        --selector=app.kubernetes.io/name=argocd-server \
        --timeout=300s
    
    # Get initial admin password
    log_info "ArgoCD installed!"
    log_info "Initial admin password:"
    kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
    echo ""
}

install_prometheus_stack() {
    log_info "Installing Prometheus Stack..."
    
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
    helm repo update
    
    helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
        --namespace supportbro-monitoring \
        --create-namespace \
        --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false \
        --set prometheus.prometheusSpec.podMonitorSelectorNilUsesHelmValues=false
    
    log_info "Prometheus Stack installed!"
}

deploy_application() {
    log_info "Deploying SupportBro application..."
    
    cd "$K8S_DIR"
    
    # Apply namespaces
    kubectl apply -f 00-namespaces.yaml
    
    # Apply configmaps and secrets
    log_warn "Please update secrets in 02-secrets.yaml before applying!"
    read -p "Have you updated the secrets? (yes/no): " secrets_updated
    if [ "$secrets_updated" != "yes" ]; then
        log_warn "Please update secrets and run this step manually."
        return
    fi
    
    kubectl apply -f 01-configmaps.yaml
    kubectl apply -f 02-secrets.yaml
    
    # Deploy backend and frontend
    kubectl apply -f 03-backend-deployment.yaml
    kubectl apply -f 04-frontend-deployment.yaml
    kubectl apply -f 05-ingress.yaml
    kubectl apply -f 06-prometheus-monitors.yaml
    
    log_info "Waiting for deployments..."
    kubectl wait --namespace supportbro \
        --for=condition=available deployment/backend \
        --timeout=300s
    
    kubectl wait --namespace supportbro \
        --for=condition=available deployment/frontend \
        --timeout=300s
    
    log_info "Application deployed successfully!"
    
    cd - > /dev/null
}

deploy_nagios() {
    log_info "Deploying Nagios monitoring..."
    
    kubectl apply -f infrastructure/monitoring/nagios.yaml
    
    log_info "Nagios deployed!"
}

deploy_argocd_app() {
    log_info "Creating ArgoCD application..."
    
    kubectl apply -f infrastructure/kubernetes/argocd-application.yaml
    
    log_info "ArgoCD application created!"
    log_info "ArgoCD will automatically sync deployments from Git."
}

get_endpoints() {
    log_info "Getting service endpoints..."
    
    echo ""
    echo "========================================"
    echo "  Service Endpoints"
    echo "========================================"
    
    INGRESS_LB=$(kubectl get svc -n ingress-nginx ingress-nginx-controller -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
    echo "LoadBalancer: $INGRESS_LB"
    
    ARGOCD_URL=$(kubectl get svc -n argocd argocd-server -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "Not exposed via LoadBalancer")
    echo "ArgoCD: $ARGOCD_URL"
    
    echo ""
    echo "Update your DNS to point to: $INGRESS_LB"
    echo "========================================"
}

# Main execution
main() {
    check_prerequisites
    configure_aws
    
    echo ""
    echo "Choose deployment option:"
    echo "1) Full deployment (Infrastructure + Application)"
    echo "2) Infrastructure only (Terraform)"
    echo "3) Application only (Kubernetes)"
    echo "4) Install monitoring tools only"
    echo "5) Get service endpoints"
    read -p "Enter choice [1-5]: " choice
    
    case $choice in
        1)
            deploy_terraform
            configure_kubectl
            install_ingress_controller
            install_cert_manager
            install_argocd
            install_prometheus_stack
            deploy_nagios
            deploy_application
            deploy_argocd_app
            get_endpoints
            ;;
        2)
            deploy_terraform
            configure_kubectl
            ;;
        3)
            configure_kubectl
            deploy_application
            ;;
        4)
            configure_kubectl
            install_prometheus_stack
            deploy_nagios
            ;;
        5)
            get_endpoints
            ;;
        *)
            log_error "Invalid choice!"
            exit 1
            ;;
    esac
    
    log_info "Deployment complete!"
}

main "$@"
