# BiteRadius: AWS setup handoff

Goal: the GitHub deploy workflow (`.github/workflows/deploy.yml`) works, and the site runs on AWS with both databases.

Next action: open AWS CloudShell in `ca-central-1`, clone the repo, and run `bash deploy/01-setup-ecr.sh`.

## What gets built

- **Site:** ECS Express Mode service (Fargate, HTTPS load balancer, auto scaling) running the Docker image from ECR.
- **Database 1, curated spots:** SQLite built from `server/data/biteradius.sql` at image build time, read-only. No AWS setup needed; it ships inside the image.
- **Database 2, user-added spots:** DynamoDB table `biteradius-user-locations`. Required on ECS because Fargate disks are ephemeral. Selected by `USER_STORE=dynamodb`.
- **GitHub to AWS login:** OIDC role `biteradius-github-deploy-role`. No AWS keys stored. Trusts only `repo:pancakecup/BiteRadius:ref:refs/heads/main`.

## One-time setup (about 30 to 45 min, mostly waiting)

Run from the repo root in CloudShell (it has the AWS CLI and `jq`).

1. **Config.** Open `deploy/config.env`. `GITHUB_REPO` is already `pancakecup/BiteRadius`. Change `ALERT_EMAIL` from `you@example.com` to a real address (only `04-setup-budget.sh` needs it).
2. **ECR repo:** `bash deploy/01-setup-ecr.sh` (~1 min)
3. **IAM roles and OIDC provider:** `bash deploy/02-setup-iam.sh` (~1 min). Wait about a minute for roles to propagate.
4. **DynamoDB table and app task role:** `bash deploy/05-setup-dynamodb.sh` (~1 min). Must run before step 6.
5. **First image:** `bash deploy/push-image.sh`. The service cannot be created without an image in ECR.
6. **Create the service:** `bash deploy/03-create-service.sh` (~5 to 10 min). Prints the service URL and ARN.
7. **Add 4 GitHub secrets** (repo > Settings > Secrets and variables > Actions):

| Secret | Value |
|---|---|
| `AWS_ROLE_ARN` | `arn:aws:iam::<account-id>:role/biteradius-github-deploy-role` |
| `AWS_REGION` | `ca-central-1` |
| `ECR_REPOSITORY` | `biteradius` |
| `ECS_SERVICE_ARN` | ARN printed in step 6 |

8. **Cost alert (optional):** `bash deploy/04-setup-budget.sh` (email at 80% of $10/month).

## What the deploy workflow does

Triggers: push to `main`, or run by hand (`workflow_dispatch`).

1. Builds `biteradius.db` as a validity check.
2. Assumes the OIDC role.
3. Builds the image and pushes it to ECR, tagged with the commit SHA and `latest`.
4. Updates the service via `update_service` in `deploy/lib.sh`. This re-sends the task role and the `config.env` settings.
5. Polls `/api/config` for about 4 minutes until it reports the new 7-character SHA. This catches AWS rolling the canary back.

## Common failures

- **`sts:AssumeRoleWithWebIdentity` not authorized:** the repo name in `config.env` is wrong, or the run is not on `main`. Fix `config.env`, then re-run `02-setup-iam.sh` to update the trust policy.
- **"Could not find the service URL":** the `ECS_SERVICE_ARN` secret is wrong.
- **Region errors:** ECS Express Mode is not in every region. `ca-central-1` is set in `config.env`.
- **User spots vanish or error:** confirm the service runs with `USER_STORE=dynamodb` (set by `env_json` in `deploy/lib.sh`, not yet verified). The DynamoDB path has only been tested against a stand-in client, so test adding a spot on the live site after the first deploy.
- **Ongoing cost:** the load balancer and Fargate bill 24/7. `deploy/teardown.sh` removes everything.

## Open items

- Not yet read: `deploy/policies/github-deploy-policy.json` (does it allow passing the task role?) and the rest of `deploy/lib.sh`.
- Not yet run: none of the scripts have been run from this session. Nothing is deployed yet as far as this session knows.
