# SupportBro Monorepo

This is a monorepo containing both the frontend and backend for the SupportBro application.

## Structure

```
SupportBro/
├── support-frontend/          # React frontend application
├── support-ticket-system/     # Express.js backend API
├── package.json               # Root package.json with monorepo scripts
└── README.md                  # Project documentation
```

## Getting Started

### Prerequisites

- Node.js >= 14.0.0
- npm >= 6.0.0
- MongoDB (local or MongoDB Atlas)

### Installation

1. **Install all dependencies** (root, frontend, and backend):
   ```bash
   npm run install:all
   ```

   Or install individually:
   ```bash
   npm install              # Install root dependencies (concurrently)
   npm run install:backend  # Install backend dependencies
   npm run install:frontend # Install frontend dependencies
   ```

### Development

Run both frontend and backend simultaneously:

```bash
npm run dev
```

This will start:
- Backend API on `http://localhost:5000`
- Frontend on `http://localhost:3000`

### Running Individually

**Backend only:**
```bash
npm run dev:backend
```

**Frontend only:**
```bash
npm run dev:frontend
```

### Production

**Build the frontend:**
```bash
npm run build
```

**Start both servers:**
```bash
npm start
```

## Available Scripts

| Command | Description |
|---------|-------------|
| `npm run dev` | Run both frontend and backend in development mode |
| `npm run dev:backend` | Run only backend in development mode |
| `npm run dev:frontend` | Run only frontend in development mode |
| `npm start` | Run both frontend and backend in production mode |
| `npm run install:all` | Install all dependencies |
| `npm run build` | Build frontend for production |
| `npm test` | Run frontend tests |
| `npm run clean` | Remove all node_modules and lock files |

## Environment Variables

### Backend (.env in support-ticket-system/)
```env
MONGODB_URI=your_mongodb_connection_string
JWT_SECRET=your_jwt_secret
GROQ_API_KEY=your_groq_api_key
TAVILY_API_KEY=your_tavily_api_key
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

## Tech Stack

### Frontend
- React 19
- React Router
- Tailwind CSS
- Socket.IO Client
- Axios

### Backend
- Express.js
- MongoDB with Mongoose
- Socket.IO
- JWT Authentication
- Groq AI & Tavily APIs

## Development Tips

1. **Hot Reload**: Both frontend and backend support hot reloading during development
2. **Concurrent Logs**: When running `npm run dev`, logs are prefixed with `backend` (blue) or `frontend` (green)
3. **Port Configuration**: Make sure ports 3000 and 5000 are available
4. **Environment Files**: Don't commit `.env` files to version control

## Troubleshooting

### Port Already in Use
If you get a port conflict:
```bash
# Kill process on port 3000
npx kill-port 3000

# Kill process on port 5000
npx kill-port 5000
```

### Module Not Found
Clear and reinstall dependencies:
```bash
npm run clean
npm run install:all
```

### CORS Issues
Ensure `CORS_ORIGINS` in backend `.env` includes your frontend URL.

## Contributing

1. Create a feature branch
2. Make your changes
3. Test both frontend and backend
4. Submit a pull request

## License

ISC
