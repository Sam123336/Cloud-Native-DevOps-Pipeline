#!/bin/bash

# Setup script for SupportBro Monorepo

echo "🔧 Setting up SupportBro Monorepo..."
echo ""

# Check if Node.js is installed
if ! command -v node &> /dev/null; then
    echo "❌ Node.js is not installed!"
    echo "Please install Node.js from https://nodejs.org/ or use nvm:"
    echo ""
    echo "  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash"
    echo "  nvm install --lts"
    echo ""
    exit 1
fi

# Check if npm is installed
if ! command -v npm &> /dev/null; then
    echo "❌ npm is not installed!"
    echo "Please install npm (usually comes with Node.js)"
    exit 1
fi

echo "✅ Node.js version: $(node --version)"
echo "✅ npm version: $(npm --version)"
echo ""

# Install root dependencies
echo "📦 Installing root dependencies..."
npm install

# Install backend dependencies
echo "📦 Installing backend dependencies..."
cd support-ticket-system
npm install
cd ..

# Install frontend dependencies
echo "📦 Installing frontend dependencies..."
cd support-frontend
npm install
cd ..

echo ""
echo "✅ Setup complete!"
echo ""
echo "🎯 You can now run:"
echo "   npm run dev        - Start both frontend and backend"
echo "   ./dev.sh           - Same as above (using bash script)"
echo "   npm run dev:backend - Start only backend"
echo "   npm run dev:frontend - Start only frontend"
echo ""
