#!/bin/bash

# SupportBro Development Script
# This script starts both frontend and backend servers concurrently

echo "🚀 Starting SupportBro in Development Mode..."
echo ""

# Check if node_modules exists in root
if [ ! -d "node_modules" ]; then
    echo "📦 Installing root dependencies..."
    npm install
fi

# Check if backend dependencies are installed
if [ ! -d "support-ticket-system/node_modules" ]; then
    echo "📦 Installing backend dependencies..."
    cd support-ticket-system && npm install && cd ..
fi

# Check if frontend dependencies are installed
if [ ! -d "support-frontend/node_modules" ]; then
    echo "📦 Installing frontend dependencies..."
    cd support-frontend && npm install && cd ..
fi

echo ""
echo "✅ All dependencies installed!"
echo ""
echo "🎯 Starting servers..."
echo "   - Backend:  http://localhost:5000"
echo "   - Frontend: http://localhost:3000"
echo ""
echo "Press Ctrl+C to stop both servers"
echo ""

# Run both servers
npm run dev
