#!/usr/bin/env bash
# Manual deploy (same thing the GitHub Actions workflow does): build, push, point the service at the new image.
# Usage: deploy/deploy.sh [tag]
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

TAG="${1:-$(git -C "$ROOT_DIR" rev-parse HEAD 2>/dev/null || date +%Y%m%d%H%M%S)}"
bash "$DEPLOY_DIR/push-image.sh" "$TAG"

log "Updating the service to $TAG"
aws ecs update-express-gateway-service --service-arn "$(service_arn)" \
  --primary-container "$(jq -cn --arg image "$REPO_URI:$TAG" '{image:$image}')" >/dev/null

echo "Deployment started. Express Mode uses a canary rollout: expect about 6 to 8 minutes until 100% of traffic is on the new version."
echo "Watch it with: deploy/status.sh"
