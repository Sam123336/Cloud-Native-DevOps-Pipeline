# 🔐 Secrets Management Guide

## Overview

This directory contains Kubernetes secrets configuration. **NEVER commit actual secrets to Git!**

## File Structure

- `02-secrets.yaml` - Kubernetes secret template (uses placeholders)
- `.env.secrets.example` - Template for your secrets (committed to Git)
- `.env.secrets` - **YOUR ACTUAL SECRETS** (in .gitignore, never committed)
- `create-secrets.sh` - Script to create K8s secrets from .env.secrets

## 🚨 Security Best Practices

### ✅ DO:
- Keep `.env.secrets` file locally only
- Use strong, randomly generated secrets
- Rotate secrets regularly
- Use different secrets for dev/staging/production
- Generate JWT secret: `openssl rand -base64 32`
- Use environment-specific secret files if needed

### ❌ DON'T:
- **NEVER** commit `.env.secrets` to Git
- **NEVER** put actual secrets in `02-secrets.yaml`
- **NEVER** share secrets via email/Slack/chat
- **NEVER** use the same secrets across environments
- **NEVER** hardcode secrets in application code

## Quick Start

### 1. Create Your Secrets File

```bash
# Copy the example template
cp .env.secrets.example .env.secrets

# Edit with your actual credentials
vi .env.secrets
```

### 2. Fill In Required Values

Open `.env.secrets` and update:

```bash
# MongoDB Connection (get from MongoDB Atlas)
MONGODB_URI=mongodb+srv://username:password@cluster.mongodb.net/supportbro

# JWT Secret (generate new one)
JWT_SECRET=$(openssl rand -base64 32)

# API Keys
GROQ_API_KEY=gsk_your_actual_groq_api_key
TAVILY_API_KEY=tvly_your_actual_tavily_api_key

# Docker Registry (GitLab)
DOCKER_REGISTRY_SERVER=registry.gitlab.com
DOCKER_USERNAME=your-gitlab-username
DOCKER_PASSWORD=glpat-your-gitlab-access-token
DOCKER_EMAIL=your-email@example.com
```

### 3. Create Kubernetes Secrets

```bash
# Run the automated script
./create-secrets.sh

# This will:
# ✅ Load variables from .env.secrets
# ✅ Validate all required secrets are present
# ✅ Create namespace if needed
# ✅ Create backend-secrets in Kubernetes
# ✅ Create gitlab-registry secret in Kubernetes
```

### 4. Verify Secrets

```bash
# List secrets
kubectl get secrets -n supportbro

# View secret (base64 encoded)
kubectl get secret backend-secrets -n supportbro -o yaml

# Decode a specific key (for debugging)
kubectl get secret backend-secrets -n supportbro -o jsonpath='{.data.JWT_SECRET}' | base64 -d
```

## Getting API Keys

### MongoDB URI
1. Go to [MongoDB Atlas](https://cloud.mongodb.com/)
2. Create a cluster (free tier available)
3. Click "Connect" → "Connect your application"
4. Copy the connection string
5. Replace `<password>` with your database password

### Groq API Key
1. Visit [Groq Console](https://console.groq.com/)
2. Sign up/login
3. Navigate to API Keys section
4. Create a new API key
5. Copy the key (starts with `gsk_`)

### Tavily API Key
1. Visit [Tavily](https://tavily.com/)
2. Sign up for an account
3. Get your API key from dashboard
4. Copy the key (starts with `tvly-`)

### GitLab Access Token
1. Go to GitLab → Settings → Access Tokens
2. Create a new token with scopes:
   - `read_registry`
   - `write_registry`
3. Copy the token (starts with `glpat-`)

## Environment-Specific Secrets

For multiple environments (dev/staging/production):

```bash
# Development
cp .env.secrets.example .env.secrets.dev

# Staging
cp .env.secrets.example .env.secrets.staging

# Production
cp .env.secrets.example .env.secrets.production

# Use specific file
source .env.secrets.production
./create-secrets.sh
```

## Troubleshooting

### Error: ".env.secrets file not found"
```bash
# Solution: Create the file from template
cp .env.secrets.example .env.secrets
vi .env.secrets
```

### Error: "Missing: MONGODB_URI"
```bash
# Solution: Fill in all required variables in .env.secrets
vi .env.secrets
```

### Error: "namespace 'supportbro' not found"
```bash
# Solution: Create the namespace first
kubectl create namespace supportbro
```

### Secrets not updating in pods
```bash
# Solution: Restart deployments to pick up new secrets
kubectl rollout restart deployment/backend -n supportbro
kubectl rollout restart deployment/frontend -n supportbro
```

## Rotating Secrets

To rotate secrets (recommended every 90 days):

```bash
# 1. Generate new secrets
NEW_JWT_SECRET=$(openssl rand -base64 32)

# 2. Update .env.secrets with new values
vi .env.secrets

# 3. Recreate Kubernetes secrets
./create-secrets.sh

# 4. Restart pods to use new secrets
kubectl rollout restart deployment/backend -n supportbro
kubectl rollout restart deployment/frontend -n supportbro

# 5. Verify pods are healthy
kubectl get pods -n supportbro
```

## Security Checklist

Before deploying to production:

- [ ] All secrets generated using cryptographically secure methods
- [ ] `.env.secrets` is NOT in version control
- [ ] Different secrets for dev/staging/production
- [ ] Secrets stored in password manager (1Password, LastPass, etc.)
- [ ] Team members have their own access tokens (not shared)
- [ ] Regular secret rotation scheduled
- [ ] Kubernetes RBAC configured to limit secret access
- [ ] Audit logging enabled for secret access

## Additional Resources

- [Kubernetes Secrets](https://kubernetes.io/docs/concepts/configuration/secret/)
- [12-Factor App: Config](https://12factor.net/config)
- [OWASP Secrets Management](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html)

---

⚠️ **Remember**: The security of your application depends on keeping these secrets safe!
