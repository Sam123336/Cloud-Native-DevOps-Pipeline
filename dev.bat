@echo off
REM SupportBro Development Script for Windows

echo Starting SupportBro in Development Mode...
echo.

REM Check if node_modules exists in root
if not exist "node_modules" (
    echo Installing root dependencies...
    call npm install
)

REM Check if backend dependencies are installed
if not exist "support-ticket-system\node_modules" (
    echo Installing backend dependencies...
    cd support-ticket-system
    call npm install
    cd ..
)

REM Check if frontend dependencies are installed
if not exist "support-frontend\node_modules" (
    echo Installing frontend dependencies...
    cd support-frontend
    call npm install
    cd ..
)

echo.
echo All dependencies installed!
echo.
echo Starting servers...
echo    - Backend:  http://localhost:5000
echo    - Frontend: http://localhost:3000
echo.
echo Press Ctrl+C to stop both servers
echo.

REM Run both servers
npm run dev
