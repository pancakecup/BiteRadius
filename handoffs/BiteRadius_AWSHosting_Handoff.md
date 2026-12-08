# BiteRadius: AWS hosting handoff

Written 2026-12-03 from reading the repo. No AWS commands were run and no code was changed.
Check the files named here before acting, as they may have changed.

## Current state

| Data | Source | On AWS |
|---|---|---|
| Team picks | `server/data/biteradius.sql` | Built into a read-only SQLite file in the Docker image; ships on each deploy |
| User spots | `server/user-store.js` | DynamoDB table `biteradius-user-locations` (code and script exist) |

- Region: `us-east-2` (`deploy/config.env`).
- Merging to `main` deploys.
- Not checked: whether the table, roles or service exist in the AWS account. The README says
  DynamoDB and real AWS calls are unconfirmed.

## Open tasks

### 1. Fix GitHub's AWS login (security, do first)

`.github/workflows/deploy.yml` uses long-lived keys (`AWS_ACCESS_KEY_ID`,
`AWS_SECRET_ACCESS_KEY`). `deploy/02-setup-iam.sh` creates an OIDC role that goes unused.

1. Run `deploy/02-setup-iam.sh`.
2. Add the GitHub secret `AWS_ROLE_ARN` (printed by the script).
3. Replace the credentials step's `with:` block:

   ```yaml
           with:
             role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
             aws-region: ${{ secrets.AWS_REGION }}
   ```

4. After one successful deploy, delete the two key secrets and deactivate the key in IAM.

The role is trusted only for the `main` branch of the repo in `GITHUB_REPO`.

### 2. Keep the alert email out of Git

In `deploy/config.env`, set:

```bash
ALERT_EMAIL="${ALERT_EMAIL:-you@example.com}"
```

Then run `ALERT_EMAIL="your-address" deploy/04-setup-budget.sh`.

### 3. Set up user-spot hosting

Log in first (`aws configure sso` or `aws configure`), check with `aws sts get-caller-identity`,
and run scripts in Git Bash from the repo root.

- New service, in order: `04-setup-budget.sh`, `01-setup-ecr.sh`, `02-setup-iam.sh`,
  `05-setup-dynamodb.sh`, `push-image.sh`, `03-create-service.sh` (all in `deploy/`).
- Existing service: run `02` and `05`, then redeploy.

GitHub secrets needed: `AWS_ROLE_ARN`, `AWS_REGION` (`us-east-2`), `ECR_REPOSITORY`,
`ECS_SERVICE_ARN`.

Test: save a shared spot, add Boolean `approved` = `true` to its item in the DynamoDB console,
then tick **Other users' spots** in a private window. Moderation rules: README, "Approving shared
spots".

### 4. Optional: move team picks to RDS PostgreSQL (not decided)

Recommendation: keep the current setup unless spots must be edited without a redeploy. The reason
for moving has not been stated. Rough RDS cost is $15-25/month (check current pricing).

If it goes ahead:

1. Create a `db.t4g.micro` in `us-east-2`, in the service's VPC, password managed in Secrets
   Manager, port 5432 open only to the ECS tasks.
2. Keep `biteradius.sql` in SQLite syntax (local build and `same-place.test.js` use it). Add
   `server/data/schema.pg.sql` (identity columns, `DOUBLE PRECISION`, `now()`, no `PRAGMA`) and
   `server/load-pg.js` (copies the built SQLite data in one transaction).
3. In `server/server.js`, use `pg` when `DATABASE_HOST` is set, SQLite otherwise. Load spots and
   cuisines once before `app.listen`. Use TLS. Add new server files to the Dockerfile `COPY` line.
4. In `deploy/lib.sh`, add settings to `env_json`, pass the password through container `secrets`,
   and grant the execution role `secretsmanager:GetSecretValue`.
5. Finish AWS setup before merging. Compare `/api/locations` counts. Roll back with
   `deploy/rollback.sh`.

## Rules for secrets

- Never commit access keys, `.env` files, a real email or the AWS account ID.
- The `__ACCOUNT_ID__`-style placeholders in `deploy/policies/` stay as they are; `render` in
  `deploy/lib.sh` fills temporary copies.
- Variables in `02` and `05` come from `config.env`, `lib.sh` and the AWS login. Nothing in those
  two scripts needs editing.
- A key that was ever committed must be deactivated.

## Known limits of user spots

- Ownership is a browser cookie; clearing it loses access to saved spots.
- Reading shared spots scans the whole table (fine below a few thousand rows).
- The rate limit is counted per task.
