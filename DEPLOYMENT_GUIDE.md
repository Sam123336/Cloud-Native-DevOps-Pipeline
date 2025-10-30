# 🚀 SupportBro - Advanced Cloud-Native DevOps Platform

## 🎯 Project Overview

SupportBro is a production-ready, cloud-native support ticket system deployed on AWS EKS with full GitOps/DevOps automation including:

- ✅ **Microservices Architecture** - Frontend & Backend services
- ✅ **AWS EKS** - Managed Kubernetes cluster
- ✅ **Terraform** - Infrastructure as Code
- ✅ **GitLab CI/CD** - Automated build, test, and deploy
- ✅ **ArgoCD** - GitOps continuous deployment
- ✅ **Puppet** - Configuration management
- ✅ **Nagios + Prometheus + Grafana** - Comprehensive monitoring
- ✅ **Docker** - Containerized applications
- ✅ **Helm** - Kubernetes package management

## 📁 Project Structure

```
SupportBro/
├── infrastructure/
│   ├── terraform/                 # AWS Infrastructure as Code
│   │   ├── provider.tf           # Terraform providers
│   │   ├── main.tf               # Main infrastructure config
│   │   ├── variables.tf          # Variables
│   │   ├── outputs.tf            # Outputs
│   │   └── terraform.tfvars.example
│   ├── kubernetes/               # Kubernetes manifests
│   │   ├── 00-namespaces.yaml
│   │   ├── 01-configmaps.yaml
│   │   ├── 02-secrets.yaml
│   │   ├── 03-backend-deployment.yaml
│   │   ├── 04-frontend-deployment.yaml
│   │   ├── 05-ingress.yaml
│   │   ├── 06-prometheus-monitors.yaml
│   │   └── argocd-application.yaml
│   ├── docker/                   # Dockerfiles
│   │   ├── frontend.Dockerfile
│   │   ├── backend.Dockerfile
│   │   └── docker-compose.yml
│   ├── monitoring/               # Monitoring configs
│   │   └── nagios.yaml
│   ├── puppet/                   # Puppet manifests
│   │   └── init.pp
│   └── deploy.sh                 # Automated deployment script
├── support-frontend/             # React frontend
├── support-ticket-system/        # Node.js backend
├── .gitlab-ci.yml               # CI/CD pipeline
└── README.md                     # This file
```

## 🏗️ Architecture

### Infrastructure

- **VPC**: Custom VPC with public/private subnets across 3 AZs
- **EKS**: Managed Kubernetes cluster (v1.28)
- **Node Groups**: 
  - General: 2-10 nodes (t3.medium/large)
  - Monitoring: 1-3 nodes (t3.large)
- **RDS**: PostgreSQL for relational data
- **MongoDB Atlas**: Document database
- **Bastion**: EC2 jump server for secure access

### Application

- **Frontend**: React 19 + Tailwind CSS
- **Backend**: Node.js 18 + Express + Socket.IO
- **Database**: MongoDB Atlas + PostgreSQL RDS
- **API**: RESTful + WebSocket (Socket.IO)
- **AI**: Groq AI + Tavily integration

### DevOps Pipeline

```
┌─────────────┐
│  Developer  │
│   Push Code │
└──────┬──────┘
       │
       ▼
┌─────────────────────────────────┐
│      GitLab CI Pipeline         │
│  1. Test (unit + integration)   │
│  2. Security Scan               │
│  3. Build Docker Images         │
│  4. Push to Registry            │
└──────┬──────────────────────────┘
       │
       ▼
┌─────────────────────────────────┐
│         ArgoCD (GitOps)         │
│  1. Detect changes              │
│  2. Sync with K8s cluster       │
│  3. Deploy applications         │
│  4. Health checks               │
└──────┬──────────────────────────┘
       │
       ▼
┌─────────────────────────────────┐
│    AWS EKS Cluster              │
│  - Frontend Pods (3+ replicas)  │
│  - Backend Pods (3+ replicas)   │
│  - Auto-scaling (HPA)           │
│  - LoadBalancer Ingress         │
└──────┬──────────────────────────┘
       │
       ▼
┌─────────────────────────────────┐
│   Monitoring & Alerting         │
│  - Nagios (Service health)      │
│  - Prometheus (Metrics)         │
│  - Grafana (Dashboards)         │
└─────────────────────────────────┘
```

## 🚦 Quick Start

### Prerequisites

1. **AWS Account** with appropriate permissions
2. **Tools installed**:
   - AWS CLI (configured)
   - Terraform (>= 1.0)
   - kubectl (>= 1.28)
   - Helm (>= 3.0)
   - Docker
3. **GitLab account** (for CI/CD)
4. **Domain name** (for Ingress)

### Step 1: Configure AWS

```bash
# Configure AWS credentials
aws configure

# Verify access
aws sts get-caller-identity
```

### Step 2: Update Configuration

```bash
# Copy and update Terraform variables
cd infrastructure/terraform
cp terraform.tfvars.example terraform.tfvars

# Edit terraform.tfvars with your values
# - AWS region
# - Cluster name
# - Database passwords
# - Domain name
```

### Step 3: Deploy Infrastructure

```bash
# Option 1: Automated deployment
./infrastructure/deploy.sh

# Option 2: Manual deployment
cd infrastructure/terraform
terraform init
terraform plan
terraform apply

# Configure kubectl
aws eks update-kubeconfig --region us-east-1 --name supportbro-eks-cluster
```

### Step 4: Configure Secrets (IMPORTANT! 🔐)

⚠️ **Never commit actual secrets to Git!** We use a secure `.env.secrets` file.

```bash
# Step 1: Create your secrets file
cd infrastructure/kubernetes
cp .env.secrets.example .env.secrets

# Step 2: Edit with your actual credentials
vi .env.secrets
# Fill in:
# - MONGODB_URI (MongoDB Atlas connection string)
# - JWT_SECRET (generate with: openssl rand -base64 32)
# - GROQ_API_KEY (from https://console.groq.com/)
# - TAVILY_API_KEY (from https://tavily.com/)
# - DOCKER_USERNAME (GitLab username)
# - DOCKER_PASSWORD (GitLab access token)
# - DOCKER_EMAIL (your email)

# Step 3: Create Kubernetes secrets
./create-secrets.sh
```

✅ The `.env.secrets` file is in `.gitignore` and will **never** be pushed to GitHub!

### Step 5: Deploy Application

```bash
# Deploy all Kubernetes manifests
kubectl apply -f infrastructure/kubernetes/

# Check status
kubectl get pods -n supportbro
kubectl get svc -n supportbro
```

### Step 6: Setup GitLab CI/CD

```bash
# In GitLab project settings, add variables:
# - CI_REGISTRY_USER
# - CI_REGISTRY_PASSWORD
# - KUBE_URL
# - KUBE_TOKEN
# - NAGIOS_PASSWORD

# Push code to GitLab
git remote add gitlab https://gitlab.com/your-username/supportbro.git
git push gitlab main
```

### Step 7: Install ArgoCD

```bash
# Install ArgoCD
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Get admin password
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d

# Access ArgoCD UI
kubectl port-forward svc/argocd-server -n argocd 8080:443

# Create application
kubectl apply -f infrastructure/kubernetes/argocd-application.yaml
```

## 📊 Monitoring

### Prometheus

```bash
# Access Prometheus
kubectl port-forward -n supportbro-monitoring svc/kube-prometheus-stack-prometheus 9090:9090
# Open: http://localhost:9090
```

### Grafana

```bash
# Get Grafana password
kubectl get secret -n supportbro-monitoring kube-prometheus-stack-grafana -o jsonpath="{.data.admin-password}" | base64 -d

# Access Grafana
kubectl port-forward -n supportbro-monitoring svc/kube-prometheus-stack-grafana 3000:80
# Open: http://localhost:3000
```

### Nagios

```bash
# Access Nagios
kubectl port-forward -n supportbro-monitoring svc/nagios 8080:80
# Open: http://localhost:8080/nagios
# Default: nagiosadmin / nagios
```

## 🔧 Configuration Management (Puppet)

```bash
# Apply Puppet configuration to bastion server
cd infrastructure/puppet
puppet apply init.pp

# Or use Puppet master-agent setup
# On master:
puppet master --verbose

# On agent (bastion):
puppet agent --test
```

## 🧪 Testing

### Local Testing

```bash
# Run unit tests
npm test

# Run integration tests
npm run test:integration

# Local Docker testing
cd infrastructure/docker
docker-compose up
```

### CI/CD Testing

Pipeline automatically runs:
- Unit tests
- Integration tests
- Security scans (npm audit)
- Performance tests (k6)
- Endpoint verification

## 📈 Scaling

### Manual Scaling

```bash
# Scale backend
kubectl scale deployment backend --replicas=5 -n supportbro

# Scale frontend
kubectl scale deployment frontend --replicas=5 -n supportbro
```

### Auto-scaling (HPA)

Already configured in deployments:
- CPU threshold: 70%
- Memory threshold: 80%
- Min replicas: 3
- Max replicas: 10

## 🔒 Security Features

- ✅ Non-root container users
- ✅ Security contexts
- ✅ Network policies
- ✅ Secrets management
- ✅ TLS/SSL (cert-manager)
- ✅ AWS IAM roles
- ✅ Regular security scans

## 🌐 DNS Configuration

Update your DNS to point to the LoadBalancer:

```bash
# Get LoadBalancer hostname
kubectl get svc -n ingress-nginx ingress-nginx-controller

# Create DNS record
# supportbro.example.com -> <LoadBalancer-hostname>
```

## 📝 Environment Variables

### Backend

- `MONGODB_URI` - MongoDB connection string
- `JWT_SECRET` - JWT signing secret
- `GROQ_API_KEY` - Groq AI API key
- `TAVILY_API_KEY` - Tavily API key
- `PORT` - Server port (default: 5000)
- `CORS_ORIGINS` - Allowed CORS origins

### Frontend

- `REACT_APP_API_URL` - Backend API URL
- `REACT_APP_SOCKET_URL` - WebSocket URL
- `NODE_ENV` - Environment (production/development)

## 🔄 GitOps Workflow

1. **Developer** pushes code to GitLab
2. **GitLab CI** builds and tests
3. **Docker images** pushed to registry
4. **ArgoCD** detects changes
5. **Kubernetes** updates deployments
6. **Nagios** verifies health
7. **Prometheus** collects metrics

## 🚨 Troubleshooting

### Pods not starting

```bash
kubectl describe pod <pod-name> -n supportbro
kubectl logs <pod-name> -n supportbro
```

### Database connection issues

```bash
# Check secrets
kubectl get secret backend-secrets -n supportbro -o yaml

# Test connectivity
kubectl run test-pod --image=mongo:7.0 --rm -it -- mongosh "$MONGODB_URI"
```

### Ingress not working

```bash
# Check ingress
kubectl get ingress -n supportbro
kubectl describe ingress supportbro-ingress -n supportbro

# Check LoadBalancer
kubectl get svc -n ingress-nginx
```

## 📚 Additional Resources

- [Terraform AWS EKS Module](https://registry.terraform.io/modules/terraform-aws-modules/eks/aws)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [Kubernetes Best Practices](https://kubernetes.io/docs/concepts/configuration/overview/)
- [GitLab CI/CD](https://docs.gitlab.com/ee/ci/)

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Commit changes
4. Push to branch
5. Create Pull Request

## 📄 License

ISC

## 👨‍💻 Author

Sam123336

---

**🎉 Your production-ready, cloud-native DevOps platform is ready!**
