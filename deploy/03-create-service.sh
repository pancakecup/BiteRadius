#!/usr/bin/env bash
# Creates the ECS Express Mode service (Fargate + HTTPS load balancer + auto scaling).
# Requires an image already in ECR: run deploy/push-image.sh first.
# Usage: deploy/03-create-service.sh [image-tag]     (default: latest)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

TAG="${1:-latest}"
aws ecr describe-images --repository-name "$APP_NAME" --image-ids imageTag="$TAG" >/dev/null 2>&1 \
  || fail "No image tagged '$TAG' in ECR. Run deploy/push-image.sh first."

role_exists "$TASK_ROLE_NAME" || fail "Role $TASK_ROLE_NAME not found. Run deploy/05-setup-dynamodb.sh first."
PRIMARY="$(primary_container "$REPO_URI:$TAG")"
SCALING="$(jq -cn --argjson min "$MIN_TASKS" --argjson max "$MAX_TASKS" '{minTaskCount:$min, maxTaskCount:$max}')"

EXTRA=()
[[ -n "${TASK_CPU:-}" ]]    && EXTRA+=(--cpu "$TASK_CPU")
[[ -n "${TASK_MEMORY:-}" ]] && EXTRA+=(--memory "$TASK_MEMORY")

log "Creating Express Mode service '$APP_NAME'"
OUT=""
for attempt in 1 2 3 4; do
  if OUT="$(aws ecs create-express-gateway-service \
        --service-name "$APP_NAME" \
        --execution-role-arn "$EXEC_ROLE_ARN" \
        --infrastructure-role-arn "$INFRA_ROLE_ARN" \
        --task-role-arn "$TASK_ROLE_ARN" \
        --primary-container "$PRIMARY" \
        --health-check-path /healthz \
        --scaling-target "$SCALING" \
        "${EXTRA[@]}" --output json 2>&1)"; then
    break
  fi
  if echo "$OUT" | grep -qi "assume"; then
    echo "IAM roles are still propagating; retrying in 20s (attempt $attempt of 4)..."
    sleep 20
  else
    echo "$OUT" >&2; fail "Service creation failed"
  fi
  [[ $attempt -lt 4 ]] || { echo "$OUT" >&2; fail "Service creation failed"; }
done

ARN="$(echo "$OUT" | jq -r '.service.serviceArn')"
[[ -n "$ARN" && "$ARN" != "null" ]] || { echo "$OUT"; fail "Could not read the service ARN from the response"; }
echo "$ARN" > "$SERVICE_ARN_FILE"
echo "Service ARN: $ARN"

log "Waiting for the service to become stable (a few minutes)"
aws ecs wait services-stable --cluster default --services "$APP_NAME" || \
  echo "Still not stable after the waiter timeout; check: deploy/status.sh"

echo
echo "Service URL: $(service_url_text "$ARN")"
echo "GitHub secret ECS_SERVICE_ARN = $ARN"
