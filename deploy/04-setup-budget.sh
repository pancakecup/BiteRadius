#!/usr/bin/env bash
# Creates a monthly AWS Budget with an email alert at 80% of the limit. Safe to re-run:
# an existing budget gets the current BUDGET_USD (the alert email is not changed).
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[[ "$ALERT_EMAIL" != "you@example.com" ]] || fail "Set ALERT_EMAIL in deploy/config.env first"
NAME="$APP_NAME-monthly"

if aws budgets describe-budget --region us-east-1 --account-id "$ACCOUNT_ID" --budget-name "$NAME" >/dev/null 2>&1; then
  log "Budget '$NAME' exists; setting its limit to $BUDGET_USD USD"
  aws budgets update-budget --region us-east-1 --account-id "$ACCOUNT_ID" --new-budget \
    "$(jq -cn --arg name "$NAME" --arg amt "$BUDGET_USD" \
      '{BudgetName:$name, BudgetLimit:{Amount:$amt, Unit:"USD"}, TimeUnit:"MONTHLY", BudgetType:"COST"}')"
  exit 0
fi

BUDGET="$(jq -cn --arg name "$NAME" --arg amt "$BUDGET_USD" \
  '{BudgetName:$name, BudgetLimit:{Amount:$amt, Unit:"USD"}, TimeUnit:"MONTHLY", BudgetType:"COST"}')"
NOTIFY="$(jq -cn --arg email "$ALERT_EMAIL" '[{
  Notification:{NotificationType:"ACTUAL", ComparisonOperator:"GREATER_THAN", Threshold:80, ThresholdType:"PERCENTAGE"},
  Subscribers:[{SubscriptionType:"EMAIL", Address:$email}]}]')"

log "Creating budget '$NAME' ($BUDGET_USD USD/month, alert to $ALERT_EMAIL at 80%)"
aws budgets create-budget --region us-east-1 --account-id "$ACCOUNT_ID" \
  --budget "$BUDGET" --notifications-with-subscribers "$NOTIFY"
