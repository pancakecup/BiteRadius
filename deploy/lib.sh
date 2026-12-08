#!/usr/bin/env bash
# Shared helpers, sourced by the other scripts. Not meant to be run directly.
# shellcheck disable=SC2034  # variables here are used by the scripts that source this file
set -euo pipefail

DEPLOY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$DEPLOY_DIR/.." && pwd)"

# Git Bash on Windows: the AWS CLI needs C:/... paths in file:// arguments, and
# "/healthz" must not be rewritten into a Windows file path.
if command -v cygpath >/dev/null 2>&1; then
  DEPLOY_DIR="$(cygpath -m "$DEPLOY_DIR")"
  ROOT_DIR="$(cygpath -m "$ROOT_DIR")"
  export MSYS2_ARG_CONV_EXCL="/healthz"
fi

set -a
# shellcheck disable=SC1091
source "$DEPLOY_DIR/config.env"
set +a

log()  { printf '\n==> %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
need() { for c in "$@"; do command -v "$c" >/dev/null 2>&1 || fail "Missing required tool: $c"; done; }

need aws jq
export AWS_DEFAULT_REGION="$AWS_REGION"
export AWS_PAGER=""

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)" \
  || fail "AWS credentials are not configured (try: aws configure, or run this in AWS CloudShell)"
REGISTRY="$ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com"
REPO_URI="$REGISTRY/$APP_NAME"

EXEC_ROLE_NAME="$APP_NAME-task-execution-role"
INFRA_ROLE_NAME="$APP_NAME-express-infra-role"
GH_ROLE_NAME="$APP_NAME-github-deploy-role"
TASK_ROLE_NAME="$APP_NAME-task-role"
USER_TABLE="$APP_NAME-user-locations"   # DynamoDB table for user spots; matches the server's default USER_TABLE
EXEC_ROLE_ARN="arn:aws:iam::$ACCOUNT_ID:role/$EXEC_ROLE_NAME"
INFRA_ROLE_ARN="arn:aws:iam::$ACCOUNT_ID:role/$INFRA_ROLE_NAME"
GH_ROLE_ARN="arn:aws:iam::$ACCOUNT_ID:role/$GH_ROLE_NAME"
TASK_ROLE_ARN="arn:aws:iam::$ACCOUNT_ID:role/$TASK_ROLE_NAME"

SERVICE_ARN_FILE="$DEPLOY_DIR/.service-arn"
EXPECTED_SERVICE_ARN="arn:aws:ecs:$AWS_REGION:$ACCOUNT_ID:service/default/$SERVICE_NAME"

# The service ARN comes from $ECS_SERVICE_ARN, or the file written by 03-create-service.sh,
# or (since the service name is fixed) the expected ARN.
service_arn() {
  if [[ -n "${ECS_SERVICE_ARN:-}" ]]; then echo "$ECS_SERVICE_ARN"
  elif [[ -s "$SERVICE_ARN_FILE" ]]; then cat "$SERVICE_ARN_FILE"
  else echo "$EXPECTED_SERVICE_ARN"
  fi
}

# The admin page password: $ADMIN_PASSWORD from the shell (GitHub Actions: the ADMIN_PASSWORD secret),
# else the first line of the gitignored deploy/.admin-password. Never put it in config.env.
# Empty turns the admin page off. It is a plain env var: anyone with ECS read access can see it.
ADMIN_PASSWORD_FILE="$DEPLOY_DIR/.admin-password"
admin_password() {
  if [[ -n "${ADMIN_PASSWORD:-}" ]]; then printf '%s' "$ADMIN_PASSWORD"
  elif [[ -s "$ADMIN_PASSWORD_FILE" ]]; then head -n 1 "$ADMIN_PASSWORD_FILE" | tr -d '\r\n'
  fi
}

# Environment variables for the container, as a JSON array (values passed through jq, so quotes are safe)
env_json() {
  local admin; admin="$(admin_password)"
  [[ -n "$admin" ]] || echo "Note: no ADMIN_PASSWORD (shell or deploy/.admin-password), so the admin page is off." >&2
  jq -cn \
    --arg walk "$WALK_M_PER_MIN" --arg detour "$DETOUR_FACTOR" --arg banner "$BANNER_TEXT" --arg proxy "$TRUST_PROXY" \
    --arg arn "$(service_arn)" --arg admin "$admin" \
    '[{name:"WALK_M_PER_MIN",value:$walk},{name:"DETOUR_FACTOR",value:$detour},{name:"BANNER_TEXT",value:$banner},{name:"TRUST_PROXY",value:$proxy},
      {name:"USER_STORE",value:"dynamodb"},{name:"ECS_SERVICE_ARN",value:$arn},{name:"ADMIN_PASSWORD",value:$admin}]'
}

# Secrets injected by ECS from Secrets Manager (the database URL is never a plain environment variable)
secrets_json() {
  [[ -n "${POSTGRESQL_ARN:-}" ]] || fail "POSTGRESQL_ARN is not set in deploy/config.env"
  jq -cn --arg arn "$POSTGRESQL_ARN" '[{name:"DATABASE_URL",valueFrom:$arn}]'
}

# The complete container definition for an image
primary_container() {
  jq -cn --arg image "$1" --argjson env "$(env_json)" --argjson secrets "$(secrets_json)" \
    '{image:$image, containerPort:8080, environment:$env, secrets:$secrets}'
}

# Task count limits, as JSON
scaling_json() {
  jq -cn --argjson min "$MIN_TASKS" --argjson max "$MAX_TASKS" '{minTaskCount:$min, maxTaskCount:$max}'
}

# Task size options, left out when blank (AWS then chooses)
SIZE_ARGS=()
[[ -n "${TASK_CPU:-}" ]]    && SIZE_ARGS+=(--cpu "$TASK_CPU")
[[ -n "${TASK_MEMORY:-}" ]] && SIZE_ARGS+=(--memory "$TASK_MEMORY")

# Every update sends the complete settings, so none depend on AWS keeping the previous ones.
# User spots need USER_STORE=dynamodb and the task role; team picks need the DATABASE_URL secret (RDS).
update_service() {
  aws ecs update-express-gateway-service --service-arn "$(service_arn)" \
    --task-role-arn "$TASK_ROLE_ARN" \
    --primary-container "$(primary_container "$1")" \
    --scaling-target "$(scaling_json)" \
    ${SIZE_ARGS[@]+"${SIZE_ARGS[@]}"} >/dev/null
}

# Find the public URL in the describe output without depending on its exact structure
service_url() {
  aws ecs describe-express-gateway-service --service-arn "$1" --output json 2>/dev/null \
    | grep -oE '[a-zA-Z0-9.-]+\.ecs\.[a-z0-9-]+\.on\.aws' | head -n 1 || true
}

# Prints "https://<host>/" for a service, or a hint if the URL is not available yet
service_url_text() {
  local host
  host="$(service_url "$1")"
  if [[ -n "$host" ]]; then echo "https://$host/"; else echo "(not available yet, try deploy/status.sh in a minute)"; fi
}

# Fill __PLACEHOLDERS__ in a policy template and print the result
render() {
  sed -e "s|__ACCOUNT_ID__|$ACCOUNT_ID|g" -e "s|__REGION__|$AWS_REGION|g" \
      -e "s|__APP_NAME__|$APP_NAME|g" -e "s|__SERVICE_NAME__|$SERVICE_NAME|g" -e "s|__GITHUB_REPO__|$GITHUB_REPO|g" \
      -e "s|__EXEC_ROLE_ARN__|$EXEC_ROLE_ARN|g" -e "s|__INFRA_ROLE_ARN__|$INFRA_ROLE_ARN|g" \
      -e "s|__TASK_ROLE_ARN__|$TASK_ROLE_ARN|g" -e "s|__USER_TABLE__|$USER_TABLE|g" "$1"
}

role_exists() { aws iam get-role --role-name "$1" >/dev/null 2>&1; }
