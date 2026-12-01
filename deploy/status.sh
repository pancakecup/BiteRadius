#!/usr/bin/env bash
# Shows the public URL, service details and recent ECR images.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

ARN="$(service_arn)"
echo "Service ARN: $ARN"
echo "Public URL:  $(service_url_text "$ARN")"

log "Service details"
aws ecs describe-express-gateway-service --service-arn "$ARN" --output json | jq .

log "Recent images in ECR"
aws ecr describe-images --repository-name "$APP_NAME" \
  --query 'sort_by(imageDetails,&imagePushedAt)[-5:].{pushed:imagePushedAt,tags:imageTags,scan:imageScanStatus.status}' --output table
