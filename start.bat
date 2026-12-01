@echo off
setlocal
cd /d "%~dp0server"

where node >nul 2>nul
if errorlevel 1 goto nonode

node check-node.js
if errorlevel 1 goto oldnode

if exist node_modules\express\package.json goto run
echo Installing dependencies, first run only...
call npm install
if errorlevel 1 goto fail

:run
echo.
echo Starting BiteRadius on http://localhost:8080 - press Ctrl+C to stop
echo.
node --disable-warning=ExperimentalWarning server.js
echo.
echo The server stopped. See any messages above.
pause
exit /b 0

:nonode
echo Node.js 22.13 or newer is required. Download it from https://nodejs.org
echo Then close this window and double-click start.bat again.
pause
exit /b 1

:oldnode
echo Your Node.js is too old. Install the current LTS from https://nodejs.org
pause
exit /b 1

:fail
echo npm install failed. See the messages above.
pause
exit /b 1
