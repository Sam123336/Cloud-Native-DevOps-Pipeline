#!/bin/bash

# create-secrets.sh - Helper script to create Kubernetes secrets from .env.secrets file
# This script loads environment variables from .env.secrets and creates/updates K8s secrets

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env.secrets"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🔐 Kubernetes Secrets Creator${NC}"
echo "================================"

# Check if .env.secrets exists
if [ ! -f "$ENV_FILE" ]; then
    echo -e "${RED}❌ Error: .env.secrets file not found!${NC}"
    echo ""
    echo "Please create it from the example:"
    echo "  cp infrastructure/kubernetes/.env.secrets.example infrastructure/kubernetes/.env.secrets"
    echo "  vi infrastructure/kubernetes/.env.secrets"
    echo ""
    exit 1
fi

# Load environment variables
echo -e "${YELLOW}📥 Loading secrets from .env.secrets...${NC}"
set -a
source "$ENV_FILE"
set +a

# Validate required variables
REQUIRED_VARS=(
    "MONGODB_URI"
    "JWT_SECRET"
    "GROQ_API_KEY"
    "TAVILY_API_KEY"
    "DOCKER_REGISTRY_SERVER"
    "DOCKER_USERNAME"
    "DOCKER_PASSWORD"
    "DOCKER_EMAIL"
)

echo -e "${YELLOW}✅ Validating environment variables...${NC}"
MISSING_VARS=0
for VAR in "${REQUIRED_VARS[@]}"; do
    if [ -z "${!VAR}" ]; then
        echo -e "${RED}  ❌ Missing: $VAR${NC}"
        MISSING_VARS=1
    else
        echo -e "${GREEN}  ✓ $VAR${NC}"
    fi
done

if [ $MISSING_VARS -eq 1 ]; then
    echo -e "${RED}❌ Please fill in all required variables in .env.secrets${NC}"
    exit 1
fi

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ kubectl is not installed or not in PATH${NC}"
    exit 1
fi

# Check if namespace exists
echo -e "${YELLOW}🔍 Checking namespace...${NC}"
if ! kubectl get namespace supportbro &> /dev/null; then
    echo -e "${YELLOW}📦 Creating supportbro namespace...${NC}"
    kubectl create namespace supportbro
fi

# Create backend-secrets
echo -e "${YELLOW}🔑 Creating backend-secrets...${NC}"
kubectl create secret generic backend-secrets \
    --from-literal=MONGODB_URI="${MONGODB_URI}" \
    --from-literal=JWT_SECRET="${JWT_SECRET}" \
    --from-literal=GROQ_API_KEY="${GROQ_API_KEY}" \
    --from-literal=TAVILY_API_KEY="${TAVILY_API_KEY}" \
    --namespace=supportbro \
    --dry-run=client -o yaml | kubectl apply -f -

echo -e "${GREEN}✅ backend-secrets created/updated${NC}"

# Create gitlab-registry secret
echo -e "${YELLOW}🐳 Creating GitLab registry secret...${NC}"
kubectl create secret docker-registry gitlab-registry \
    --docker-server="${DOCKER_REGISTRY_SERVER}" \
    --docker-username="${DOCKER_USERNAME}" \
    --docker-password="${DOCKER_PASSWORD}" \
    --docker-email="${DOCKER_EMAIL}" \
    --namespace=supportbro \
    --dry-run=client -o yaml | kubectl apply -f -

echo -e "${GREEN}✅ gitlab-registry secret created/updated${NC}"

# Verify secrets
echo ""
echo -e "${YELLOW}🔍 Verifying secrets...${NC}"
kubectl get secrets -n supportbro

echo ""
echo -e "${GREEN}🎉 All secrets created successfully!${NC}"
echo ""
echo "Next steps:"
echo "  1. Deploy your application: kubectl apply -f infrastructure/kubernetes/"
echo "  2. Verify pods are running: kubectl get pods -n supportbro"
echo ""
echo -e "${YELLOW}⚠️  Security reminder:${NC}"
echo "  - NEVER commit .env.secrets to Git"
echo "  - Rotate secrets regularly"
echo "  - Use different secrets for staging/production"
