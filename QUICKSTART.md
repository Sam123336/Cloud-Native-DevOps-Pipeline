# 🚀 SupportBro - Quick Start Guide

## Monorepo Setup Complete! ✅

Your project is now configured as a monorepo that can run both frontend and backend simultaneously.

## 📋 What Was Created

1. **Root `package.json`** - Monorepo configuration with workspace scripts
2. **Helper Scripts** - Easy-to-use scripts for development
3. **Documentation** - Complete setup and usage guides
4. **Git Ignore** - Proper .gitignore for the monorepo

## 🎯 How to Use

### First Time Setup

**Option 1: Using npm (Recommended)**
```bash
npm run install:all
```

**Option 2: Using setup script**
```bash
./setup.sh          # Linux/Mac
dev.bat             # Windows
```

### Development (Run Both Servers)

**Option 1: Using npm**
```bash
npm run dev
```

**Option 2: Using dev script**
```bash
./dev.sh            # Linux/Mac
dev.bat             # Windows
```

This will start:
- 🔵 **Backend** on http://localhost:5000 (API endpoints at /api/*)
- 🟢 **Frontend** on http://localhost:3000 (React app)

### Run Individually

```bash
npm run dev:backend   # Backend only
npm run dev:frontend  # Frontend only
```

## 📦 All Available Commands

| Command | Description |
|---------|-------------|
| `npm run dev` | 🚀 Run both servers in dev mode with hot reload |
| `npm run dev:backend` | Run only backend with nodemon |
| `npm run dev:frontend` | Run only frontend with React dev server |
| `npm start` | Run both servers in production mode |
| `npm run install:all` | Install all dependencies (root + both apps) |
| `npm run build` | Build frontend for production |
| `npm test` | Run frontend tests |
| `npm run clean` | Remove all node_modules and lock files |

## 🔧 Environment Setup

### Backend (.env in support-ticket-system/)
```env
MONGODB_URI=mongodb+srv://...
JWT_SECRET=your-secret-key
GROQ_API_KEY=gsk_...
TAVILY_API_KEY=tvly-...
PORT=5000
CORS_ORIGINS=http://localhost:3000,http://localhost:5000
```

### Frontend (.env in support-frontend/)
```env
REACT_APP_API_URL=http://localhost:5000/api
REACT_APP_SOCKET_URL=http://localhost:5000
REACT_APP_FRONTEND_URL=http://localhost:3000
NODE_ENV=development
```

✅ Both files are already configured!

## 🎨 Features

- ✅ **Concurrent Running** - Both servers run together with colored logs
- ✅ **Hot Reload** - Changes auto-reload in both frontend and backend
- ✅ **Workspace Management** - npm workspaces for efficient dependency handling
- ✅ **CORS Configured** - Frontend and backend properly connected
- ✅ **Scripts for All Platforms** - Works on Linux, Mac, and Windows

## 📊 Log Colors

When running `npm run dev`:
- 🔵 **Blue** = Backend logs
- 🟢 **Green** = Frontend logs

## 🐛 Troubleshooting

### Port Already in Use
```bash
# Kill port 3000
npx kill-port 3000

# Kill port 5000
npx kill-port 5000
```

### Dependencies Not Found
```bash
npm run clean
npm run install:all
```

### CORS Errors
Make sure `CORS_ORIGINS` in backend .env includes `http://localhost:3000`

### Module Resolution Issues
```bash
cd support-frontend && npm install
cd ../support-ticket-system && npm install
```

## 🚦 Next Steps

1. **Install Dependencies** (if not done):
   ```bash
   npm run install:all
   ```

2. **Start Development**:
   ```bash
   npm run dev
   ```

3. **Open in Browser**:
   - Frontend: http://localhost:3000
   - Backend API: http://localhost:5000/api

4. **Start Coding!** 🎉

## 📚 Additional Resources

- See `MONOREPO.md` for detailed documentation
- Check individual README files in `support-frontend/` and `support-ticket-system/`
- Environment files are already configured with CORS origins

---

**Happy Coding! 🎉**

Need help? Check the logs for detailed error messages.
