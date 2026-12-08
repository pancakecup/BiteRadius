#!/usr/bin/env bash
# Changes container environment variables on the running service (the live "config update" demo).
# Usage: deploy/set-config.sh BANNER_TEXT="Hello class" [DETOUR_FACTOR=1.5] [WALK_M_PER_MIN=90]
# Variables you do not pass take the values from deploy/config.env, and the complete set is sent.
# The next deploy sends config.env again, so edit that file to keep a change.
# ADMIN_PASSWORD is sent too, from the shell or deploy/.admin-password (see admin_password in lib.sh).
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[[ $# -gt 0 ]] || fail 'Usage: set-config.sh BANNER_TEXT="Hello" [DETOUR_FACTOR=1.5] [WALK_M_PER_MIN=90]'
for kv in "$@"; do
  key="${kv%%=*}"; val="${kv#*=}"
  case "$key" in
    BANNER_TEXT|DETOUR_FACTOR|WALK_M_PER_MIN) printf -v "$key" '%s' "$val" ;;
    *) fail "Unknown setting '$key' (allowed: BANNER_TEXT, DETOUR_FACTOR, WALK_M_PER_MIN)" ;;
  esac
done

ARN="$(service_arn)"
# Keep the image the service is running now; fall back to :latest if it can't be read.
CURRENT_IMAGE="$(aws ecs describe-express-gateway-service --service-arn "$ARN" --output json \
  | jq -r '[.. | objects | .image? // empty | strings | select(test("amazonaws\\.com"))] | .[0] // empty')"
CURRENT_IMAGE="${CURRENT_IMAGE:-$REPO_URI:latest}"

log "Updating config (image stays $CURRENT_IMAGE)"
update_service "$CURRENT_IMAGE"

echo "Update started. Expect about 6 to 8 minutes for the canary rollout to reach 100% of traffic."
