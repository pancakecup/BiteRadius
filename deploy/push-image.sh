#!/usr/bin/env bash
# Builds the image locally and pushes it to ECR as :<tag> and :latest.
# Usage: deploy/push-image.sh [tag]     (default tag: current git commit SHA, else a timestamp)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need docker

TAG="${1:-$(git -C "$ROOT_DIR" rev-parse HEAD 2>/dev/null || date +%Y%m%d%H%M%S)}"

log "Logging in to ECR"
aws ecr get-login-password | docker login --username AWS --password-stdin "$REGISTRY"

log "Building $REPO_URI:$TAG (linux/amd64, which is what Express Mode runs by default)"
docker build --platform linux/amd64 --build-arg IMAGE_TAG="$TAG" \
  -t "$REPO_URI:$TAG" -t "$REPO_URI:latest" "$ROOT_DIR"

log "Pushing"
docker push "$REPO_URI:$TAG"
docker push "$REPO_URI:latest"

echo "$TAG" > "$DEPLOY_DIR/.last-tag"
echo "Pushed $REPO_URI:$TAG"
