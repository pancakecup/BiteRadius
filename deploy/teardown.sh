#!/usr/bin/env bash
# Deletes the Express Mode service (and with it the load balancer, which is what costs money).
# Usage: deploy/teardown.sh          -> delete the service only
#        deploy/teardown.sh --all    -> also delete the ECR repo, the roles created by these scripts,
#                                       and the budget. The saved user spots are KEPT.
#        deploy/teardown.sh --all --delete-user-spots
#                                    -> the same, and delete the DynamoDB table too
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

ALL=false; SPOTS=false
for arg in "$@"; do
  case "$arg" in
    --all) ALL=true ;;
    --delete-user-spots) SPOTS=true ;;
    *) fail "Unknown option '$arg'" ;;
  esac
done
if $SPOTS && ! $ALL; then fail "--delete-user-spots only works together with --all"; fi
ARN="$(service_arn)"

echo "This will delete the service: $ARN"
$ALL && echo "and ALSO the ECR repository '$APP_NAME' (all images), the IAM roles $EXEC_ROLE_NAME, $INFRA_ROLE_NAME, $GH_ROLE_NAME, $TASK_ROLE_NAME, and the budget."
$SPOTS && echo "and the DynamoDB table $USER_TABLE (EVERY user-saved spot)."
read -r -p "Type 'delete' to continue: " ANSWER
[[ "$ANSWER" == "delete" ]] || fail "Cancelled"

log "Deleting the Express Mode service"
aws ecs delete-express-gateway-service --service-arn "$ARN" >/dev/null || echo "(service not found or already deleted)"
rm -f "$SERVICE_ARN_FILE"

if $ALL; then
  log "Deleting the ECR repository"
  aws ecr delete-repository --repository-name "$APP_NAME" --force >/dev/null 2>&1 || echo "(repository not found)"

  if $SPOTS; then
    log "Deleting the user spots table"
    aws dynamodb update-table --table-name "$USER_TABLE" --no-deletion-protection-enabled >/dev/null \
      && aws dynamodb wait table-exists --table-name "$USER_TABLE" \
      && aws dynamodb delete-table --table-name "$USER_TABLE" >/dev/null \
      || echo "($USER_TABLE not deleted or not found)"
  else
    echo "Kept the table $USER_TABLE and its saved spots."
  fi

  log "Deleting the roles"
  aws iam delete-role-policy --role-name "$TASK_ROLE_NAME" --policy-name user-spots 2>/dev/null || true
  aws iam delete-role --role-name "$TASK_ROLE_NAME" 2>/dev/null || echo "($TASK_ROLE_NAME not found)"

  aws iam delete-role-policy --role-name "$GH_ROLE_NAME" --policy-name deploy 2>/dev/null || true
  aws iam delete-role --role-name "$GH_ROLE_NAME" 2>/dev/null || echo "($GH_ROLE_NAME not found)"
  aws iam detach-role-policy --role-name "$EXEC_ROLE_NAME" \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy 2>/dev/null || true
  aws iam delete-role --role-name "$EXEC_ROLE_NAME" 2>/dev/null || echo "($EXEC_ROLE_NAME not found)"
  aws iam detach-role-policy --role-name "$INFRA_ROLE_NAME" \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSInfrastructureRoleforExpressGatewayServices 2>/dev/null || true
  aws iam delete-role --role-name "$INFRA_ROLE_NAME" 2>/dev/null || echo "($INFRA_ROLE_NAME not found)"

  aws budgets delete-budget --region us-east-1 --account-id "$ACCOUNT_ID" --budget-name "$APP_NAME-monthly" 2>/dev/null || true
  echo "The GitHub OIDC provider and the 'default' ECS cluster were left in place (they may be shared)."
fi

cat <<MSG

Done. Now open the AWS console and confirm nothing is still running:
  - EC2 > Load Balancers (the Express Mode load balancer should be gone)
  - ECS > Clusters > default > Services
MSG
