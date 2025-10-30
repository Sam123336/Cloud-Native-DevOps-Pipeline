#!/bin/bash

# Verification script for SupportBro Monorepo setup

echo "🔍 Verifying SupportBro Monorepo Setup..."
echo ""

# Color codes
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check Node.js
echo "Checking Node.js installation..."
if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version)
    echo -e "${GREEN}✓${NC} Node.js: $NODE_VERSION"
    
    # Extract major version
    NODE_MAJOR=$(echo $NODE_VERSION | cut -d'.' -f1 | sed 's/v//')
    
    if [ "$NODE_MAJOR" -lt 14 ]; then
        echo -e "${RED}✗${NC} Node.js version is too old (need 14+, recommended 18+)"
        NODE_TOO_OLD=1
    elif [ "$NODE_MAJOR" -lt 18 ]; then
        echo -e "${YELLOW}⚠${NC} Node.js works but 18+ recommended for best compatibility"
    fi
else
    echo -e "${RED}✗${NC} Node.js is not installed"
    NODE_MISSING=1
fi

# Check npm
echo "Checking npm installation..."
if command -v npm &> /dev/null; then
    echo -e "${GREEN}✓${NC} npm: $(npm --version)"
else
    echo -e "${RED}✗${NC} npm is not installed"
    NPM_MISSING=1
fi

echo ""
echo "Checking project structure..."

# Check root files
files=(
    "package.json"
    "README.md"
    "MONOREPO.md"
    "QUICKSTART.md"
    "SETUP_SUMMARY.md"
    "dev.sh"
    "setup.sh"
    ".gitignore"
)

for file in "${files[@]}"; do
    if [ -f "$file" ]; then
        echo -e "${GREEN}✓${NC} $file"
    else
        echo -e "${RED}✗${NC} $file missing"
    fi
done

# Check directories
echo ""
echo "Checking directories..."

dirs=(
    "support-frontend"
    "support-ticket-system"
    ".vscode"
)

for dir in "${dirs[@]}"; do
    if [ -d "$dir" ]; then
        echo -e "${GREEN}✓${NC} $dir/"
    else
        echo -e "${RED}✗${NC} $dir/ missing"
    fi
done

# Check environment files
echo ""
echo "Checking environment files..."

if [ -f "support-ticket-system/.env" ]; then
    echo -e "${GREEN}✓${NC} Backend .env exists"
    
    # Check CORS_ORIGINS
    if grep -q "CORS_ORIGINS.*localhost:3000" "support-ticket-system/.env"; then
        echo -e "${GREEN}✓${NC} CORS_ORIGINS configured"
    else
        echo -e "${YELLOW}⚠${NC} CORS_ORIGINS may need configuration"
    fi
else
    echo -e "${RED}✗${NC} Backend .env missing"
fi

if [ -f "support-frontend/.env" ]; then
    echo -e "${GREEN}✓${NC} Frontend .env exists"
    
    # Check API URL
    if grep -q "REACT_APP_API_URL" "support-frontend/.env"; then
        echo -e "${GREEN}✓${NC} API URL configured"
    else
        echo -e "${YELLOW}⚠${NC} API URL may need configuration"
    fi
else
    echo -e "${RED}✗${NC} Frontend .env missing"
fi

# Check dependencies
echo ""
echo "Checking dependencies..."

if [ -d "node_modules" ]; then
    echo -e "${GREEN}✓${NC} Root dependencies installed"
else
    echo -e "${YELLOW}⚠${NC} Root dependencies not installed (run: npm install)"
fi

if [ -d "support-ticket-system/node_modules" ]; then
    echo -e "${GREEN}✓${NC} Backend dependencies installed"
else
    echo -e "${YELLOW}⚠${NC} Backend dependencies not installed"
fi

if [ -d "support-frontend/node_modules" ]; then
    echo -e "${GREEN}✓${NC} Frontend dependencies installed"
else
    echo -e "${YELLOW}⚠${NC} Frontend dependencies not installed"
fi

# Summary
echo ""
echo "================================"
if [ -n "$NODE_TOO_OLD" ]; then
    echo -e "${RED}✗ Node.js version is too old!${NC}"
    echo ""
    echo "Your Node.js $(node --version) is too old for this project."
    echo ""
    echo "📖 Read NODE_UPGRADE_GUIDE.md for upgrade instructions"
    echo ""
    echo "Quick upgrade with NVM:"
    echo "  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash"
    echo "  source ~/.bashrc"
    echo "  nvm install 18"
    echo "  nvm use 18"
    echo ""
elif [ -z "$NODE_MISSING" ] && [ -z "$NPM_MISSING" ]; then
    echo -e "${GREEN}✓ Setup verification complete!${NC}"
    echo ""
    echo "Next steps:"
    echo "1. Install dependencies: npm run install:all"
    echo "2. Start development: npm run dev"
    echo "3. Open http://localhost:3000"
else
    echo -e "${RED}✗ Setup incomplete${NC}"
    echo ""
    echo "Please install Node.js and npm first:"
    echo "https://nodejs.org/"
    echo ""
    echo "Or use NVM (recommended):"
    echo "  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash"
    echo "  source ~/.bashrc"
    echo "  nvm install 18"
fi
echo "================================"
