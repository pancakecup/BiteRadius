#!/usr/bin/env bash
# Creates the DynamoDB table for user-added spots and the task role that lets the app use it.
# Run before 03-create-service.sh, or before the next deploy of an existing service. Safe to re-run.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
if command -v cygpath >/dev/null 2>&1; then TMP="$(cygpath -m "$TMP")"; fi

# ---- Table (on-demand billing; the keys must match server/user-store.js) ----
if aws dynamodb describe-table --table-name "$USER_TABLE" >/dev/null 2>&1; then
  log "Table $USER_TABLE exists"
else
  log "Creating table $USER_TABLE"
  aws dynamodb create-table --table-name "$USER_TABLE" --billing-mode PAY_PER_REQUEST \
    --attribute-definitions AttributeName=ownerId,AttributeType=S AttributeName=locationId,AttributeType=S \
    --key-schema AttributeName=ownerId,KeyType=HASH AttributeName=locationId,KeyType=RANGE >/dev/null
fi
aws dynamodb wait table-exists --table-name "$USER_TABLE"

# ---- Protect the saved spots (also applied to a table that already existed) ----
log "Turning on point-in-time recovery"
aws dynamodb update-continuous-backups --table-name "$USER_TABLE" \
  --point-in-time-recovery-specification PointInTimeRecoveryEnabled=true >/dev/null
PROTECTED="$(aws dynamodb describe-table --table-name "$USER_TABLE" \
  --query 'Table.DeletionProtectionEnabled' --output text | tr -d '\r')"
if [[ "$PROTECTED" != "True" ]]; then
  log "Turning on deletion protection"
  aws dynamodb update-table --table-name "$USER_TABLE" --deletion-protection-enabled >/dev/null
fi

# ---- Task role (what the app itself may do; separate from the execution role) ----
if role_exists "$TASK_ROLE_NAME"; then log "Role $TASK_ROLE_NAME exists"; else
  log "Creating $TASK_ROLE_NAME"
  aws iam create-role --role-name "$TASK_ROLE_NAME" \
    --assume-role-policy-document "file://$DEPLOY_DIR/policies/trust-ecs-tasks.json" >/dev/null
fi
render "$DEPLOY_DIR/policies/task-role-policy.json" > "$TMP/policy.json"
aws iam put-role-policy --role-name "$TASK_ROLE_NAME" --policy-name user-spots \
  --policy-document "file://$TMP/policy.json"

echo
echo "Done. Table $USER_TABLE and role $TASK_ROLE_NAME are ready."
