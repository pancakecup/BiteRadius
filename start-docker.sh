#!/usr/bin/env bash
# Run BiteRadius locally in a Docker container (macOS / Linux / WSL / Git Bash).
set -e
cd "$(dirname "$0")"
command -v docker >/dev/null 2>&1 || { echo "Docker is required: https://docs.docker.com/get-docker/"; exit 1; }
echo "Building and starting on http://localhost:8080  (Ctrl+C to stop)"
docker compose up --build
