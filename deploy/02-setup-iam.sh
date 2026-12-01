#!/usr/bin/env bash
# Creates the two roles Express Mode needs, the GitHub OIDC provider, and the GitHub deploy role.
# Safe to re-run.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[[ "$GITHUB_REPO" != "your-github-user/biteradius" ]] || fail "Set GITHUB_REPO in deploy/config.env first"

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
if command -v cygpath >/dev/null 2>&1; then TMP="$(cygpath -m "$TMP")"; fi

# ---- Task execution role (lets ECS pull from ECR and write logs) ----
if role_exists "$EXEC_ROLE_NAME"; then log "Role $EXEC_ROLE_NAME exists"; else
  log "Creating $EXEC_ROLE_NAME"
  aws iam create-role --role-name "$EXEC_ROLE_NAME" \
    --assume-role-policy-document "file://$DEPLOY_DIR/policies/trust-ecs-tasks.json" >/dev/null
fi
aws iam attach-role-policy --role-name "$EXEC_ROLE_NAME" \
  --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy

# ---- Infrastructure role (lets Express Mode create the load balancer, etc.) ----
if role_exists "$INFRA_ROLE_NAME"; then log "Role $INFRA_ROLE_NAME exists"; else
  log "Creating $INFRA_ROLE_NAME"
  aws iam create-role --role-name "$INFRA_ROLE_NAME" \
    --assume-role-policy-document "file://$DEPLOY_DIR/policies/trust-ecs-infra.json" >/dev/null
fi
aws iam attach-role-policy --role-name "$INFRA_ROLE_NAME" \
  --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSInfrastructureRoleforExpressGatewayServices

# ---- GitHub OIDC identity provider (one per account) ----
OIDC_ARN="arn:aws:iam::$ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com"
if aws iam get-open-id-connect-provider --open-id-connect-provider-arn "$OIDC_ARN" >/dev/null 2>&1; then
  log "GitHub OIDC provider already exists"
else
  log "Creating GitHub OIDC provider"
  aws iam create-open-id-connect-provider \
    --url https://token.actions.githubusercontent.com \
    --client-id-list sts.amazonaws.com \
    --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1 >/dev/null
fi

# ---- GitHub deploy role (trusted only by this repo's main branch) ----
render "$DEPLOY_DIR/policies/trust-github-oidc.json"    > "$TMP/trust.json"
render "$DEPLOY_DIR/policies/github-deploy-policy.json" > "$TMP/policy.json"
if role_exists "$GH_ROLE_NAME"; then
  log "Updating trust policy of $GH_ROLE_NAME"
  aws iam update-assume-role-policy --role-name "$GH_ROLE_NAME" --policy-document "file://$TMP/trust.json"
else
  log "Creating $GH_ROLE_NAME"
  aws iam create-role --role-name "$GH_ROLE_NAME" --assume-role-policy-document "file://$TMP/trust.json" >/dev/null
fi
aws iam put-role-policy --role-name "$GH_ROLE_NAME" --policy-name deploy --policy-document "file://$TMP/policy.json"

cat <<MSG

Done. Add these GitHub repository secrets (Settings > Secrets and variables > Actions)
after you run 03-create-service.sh:

  AWS_ROLE_ARN      = $GH_ROLE_ARN
  AWS_REGION        = $AWS_REGION
  ECR_REPOSITORY    = $APP_NAME
  ECS_SERVICE_ARN   = $EXPECTED_SERVICE_ARN

Note: IAM roles take up to a minute to propagate before the next step can use them.
MSG
