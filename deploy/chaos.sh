#!/usr/bin/env bash
# Redundancy demo: stops one running task and checks the site every second until ECS has replaced it.
# Usage: deploy/chaos.sh      (needs at least 2 running tasks)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need curl

task_arns() {
  aws ecs list-tasks --cluster default --service-name "$SERVICE_NAME" --desired-status RUNNING \
    --query 'taskArns' --output text | tr -d '\r' | tr '\t' '\n' | grep '^arn:' || true
}

# One line per task: ARN, zone, status
tasks() {
  local arns; arns="$(task_arns)"
  [[ -n "$arns" ]] || return 0
  # shellcheck disable=SC2086  # one argument per ARN
  aws ecs describe-tasks --cluster default --tasks $arns \
    --query 'tasks[].[taskArn,availabilityZone,lastStatus]' --output text | tr -d '\r'
}

show() { awk '{n=split($1,a,"/"); printf "  %s  %s  %s\n", a[n], $2, $3}' <<<"$1"; }

HOST="$(service_url "$(service_arn)")"
[[ -n "$HOST" ]] || fail "Could not find the service URL (try deploy/status.sh)"

BEFORE="$(tasks)"
COUNT="$(grep -c 'RUNNING' <<<"$BEFORE" || true)"
log "Tasks before"; show "$BEFORE"
[[ "$COUNT" -ge 2 ]] || fail "Need at least 2 running tasks, found $COUNT. Stopping one would take the site down."

VICTIM="$(awk '$3=="RUNNING"{print $1; exit}' <<<"$BEFORE")"
log "Stopping ${VICTIM##*/}"
aws ecs stop-task --cluster default --task "$VICTIM" --reason "chaos.sh redundancy demo" >/dev/null

ok=0; bad=0; recovered=false; start=$SECONDS; checked=$SECONDS
while (( SECONDS - start < 300 )); do
  if curl -fsS --max-time 3 -o /dev/null "https://$HOST/api/locations"; then
    ok=$((ok + 1)); printf '.'
  else
    bad=$((bad + 1)); printf 'X'
  fi
  if (( SECONDS - checked >= 10 )); then
    checked=$SECONDS
    NOW="$(tasks)"
    if [[ "$NOW" != *"$VICTIM"* && "$(grep -c 'RUNNING' <<<"$NOW" || true)" -ge "$COUNT" ]]; then
      recovered=true; break
    fi
  fi
  sleep 1
done

echo
log "Tasks after $((SECONDS - start))s"; show "$(tasks)"
echo "Requests answered: $ok, failed: $bad"
$recovered || fail "No replacement task was running after 5 minutes (check deploy/status.sh)"
