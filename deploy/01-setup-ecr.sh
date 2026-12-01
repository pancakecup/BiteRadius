#!/usr/bin/env bash
# Creates the private ECR repository (scan on push, keep the last 10 images). Safe to re-run.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if aws ecr describe-repositories --repository-names "$APP_NAME" >/dev/null 2>&1; then
  log "ECR repository '$APP_NAME' already exists"
else
  log "Creating private ECR repository '$APP_NAME' in $AWS_REGION"
  aws ecr create-repository --repository-name "$APP_NAME" \
    --image-scanning-configuration scanOnPush=true --image-tag-mutability MUTABLE >/dev/null
fi

log "Applying lifecycle rule (keep last 10 images)"
aws ecr put-lifecycle-policy --repository-name "$APP_NAME" \
  --lifecycle-policy-text "file://$DEPLOY_DIR/policies/ecr-lifecycle.json" >/dev/null

echo "Repository URI: $REPO_URI"
