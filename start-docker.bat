@echo off
setlocal
cd /d "%~dp0"

where docker >nul 2>nul
if errorlevel 1 goto nodocker

echo Building and starting on http://localhost:8080 - press Ctrl+C to stop
echo Docker Desktop must be running.
echo.
docker compose up --build
echo.
echo Docker stopped. See any messages above.
pause
exit /b 0

:nodocker
echo Docker Desktop is required. Download it from https://docs.docker.com/get-docker/
pause
exit /b 1
