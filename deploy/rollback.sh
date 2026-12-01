#!/usr/bin/env bash
# Rolls back by pointing the service at an older image tag (a commit SHA).
# Usage: deploy/rollback.sh <tag>      (run without arguments to list recent tags)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if [[ $# -eq 0 ]]; then
  echo "Recent images (oldest first):"
  aws ecr describe-images --repository-name "$APP_NAME" \
    --query 'sort_by(imageDetails,&imagePushedAt)[-10:].{pushed:imagePushedAt,tags:imageTags}' --output table
  fail "Pass a tag to roll back to, e.g. deploy/rollback.sh 3f2a9c1..."
fi

TAG="$1"
aws ecr describe-images --repository-name "$APP_NAME" --image-ids imageTag="$TAG" >/dev/null 2>&1 \
  || fail "No image tagged '$TAG' in ECR"

log "Rolling back to $TAG"
update_service "$REPO_URI:$TAG"
echo "Rollback started (canary rollout, about 6 to 8 minutes)."
