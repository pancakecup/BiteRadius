#!/usr/bin/env bash
# Run BiteRadius locally with Node.js (macOS / Linux / WSL / Git Bash).
set -e
cd "$(dirname "$0")/server"
command -v node >/dev/null 2>&1 || { echo "Node.js 22.13 or newer is required: https://nodejs.org"; exit 1; }
node check-node.js
if [ ! -f node_modules/express/package.json ]; then
  echo "Installing dependencies (first run only)..."
  npm install
fi
echo "Starting BiteRadius on http://localhost:${PORT:-8080}  (Ctrl+C to stop)"
exec node --disable-warning=ExperimentalWarning server.js
