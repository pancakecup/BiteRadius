# BiteRadius

A Toronto food finder: a Leaflet map with pins for food spots read from a SQL database.
Packaged as a Docker container, stored in a private Amazon ECR repository, and run on
**Amazon ECS Express Mode** (Fargate + HTTPS load balancer + auto scaling), deployed from GitHub Actions.

> **Why not App Runner?** AWS closed App Runner to new customers on April 30, 2026 and recommends
> ECS Express Mode instead. Express Mode is ECS on Fargate, which the NEST 206 Project 6 outline allows.
> Confirm this with your instructor.

## What is in this package

```
biteradius/
├── Dockerfile                  multi-stage, non-root, HEALTHCHECK, builds the database
├── docker-compose.yml          local run: docker compose up --build
├── .github/workflows/          deploy.yml (push to main), ci.yml (pull request check)
├── start.sh, start.bat         local launchers (start-docker.* for Docker)
├── server/
│   ├── server.js               Express: /healthz, /api/config, /api/locations, static site
│   ├── build-db.js             builds the SQLite file from data/biteradius.sql (Node's built-in SQLite)
│   ├── user-store.js           storage for user-added spots (separate writable database)
│   ├── data/biteradius.sql     schema + TEST locations (edit this to add real spots)
│   └── package.json + package-lock.json
├── site/                       front end (HTML, CSS, JS, Leaflet map, pins, popups, 404 page)
│   └── images/dishes/          placeholder dish photos (replace with real ones)
└── deploy/                     AWS scripts and IAM policy templates (see below)
```

## Run it locally

Without Docker (Node.js 22.13 or newer; SQLite is built into Node, nothing to compile):

```bash
cd server
npm install
npm start            # builds the database on first start
# open http://localhost:8080
```

With Docker:

```bash
docker compose up --build
# open http://localhost:8080
```

To run the tests: `cd server && npm test`.

## Adding your own spots

Drop a pin and choose **Add a spot here**. The form offers names of known spots and OpenStreetMap
businesses near the pin. Spots are saved on the server in their own database
(`server/data/user-locations.db`, or the `userdata` volume in Docker), separate from the team's picks.
A browser cookie identifies your device, so there is no sign-in, but clearing cookies loses access
to your spots. Choose whether each spot is shared; shared spots show their name and place to other
users, never who added them. The shared map holds 500 spots; after that, new spots can only be saved
privately. Use the **Show on map** checkboxes to show any mix of team picks, your
spots and other users' spots. To start over, stop the server and delete `server/data/user-locations.db`.

**Not ready for AWS:** on ECS the default store lives inside each container, so user-added spots
are lost on every deploy and can differ between the two tasks. The DynamoDB option
(`USER_STORE=dynamodb`) is untested and still needs its packages, table and task role. See
`handoffs/BiteRadius_UserLocations_Handoff.md`.

## Favourites, Surprise me and links

Star a spot from its card or popup, and tick **Favourites only** to list just those. Favourites are
kept in this browser. **Surprise me** opens a random spot from the current list. **Copy link to this
view** shares the pin, radius, cuisine and price filters; the link contains the pin's position.

## Deploy to AWS

You need: an AWS account with admin-level access for the one-time setup, AWS CLI v2, `jq`, Docker,
git, and a GitHub repository for this code. The scripts are bash: use macOS, Linux, WSL, Git Bash,
or AWS CloudShell (CloudShell has the AWS CLI and jq).

Merging to `main` runs the deploy workflow. It fails until steps 1 to 3 below are done.

1. **Edit `deploy/config.env`**: set `GITHUB_REPO` (owner/repo), `ALERT_EMAIL`, and check `AWS_REGION`.
2. **Log in to AWS** (`aws configure` or `aws sso login`), then run from the repo root:

```bash
chmod +x deploy/*.sh                 # only needed if the files lost their executable bit

deploy/04-setup-budget.sh            # cost alert first
deploy/01-setup-ecr.sh               # private ECR repo (scan on push, keep last 10 images)
deploy/02-setup-iam.sh               # task roles + GitHub OIDC role (wait ~1 min afterwards)
deploy/push-image.sh                 # first image: build locally and push to ECR
deploy/03-create-service.sh          # creates the Express Mode service; prints your HTTPS URL
```

3. **Add four GitHub repository secrets** (Settings > Secrets and variables > Actions). The scripts print the values:

| Secret | Value |
|---|---|
| `AWS_ROLE_ARN` | the `biteradius-github-deploy-role` ARN |
| `AWS_REGION` | for example `ca-central-1` |
| `ECR_REPOSITORY` | `biteradius` |
| `ECS_SERVICE_ARN` | the service ARN printed by step `03` |

4. **Push to `main`.** The workflow validates the SQL, builds the image, pushes `:<commit SHA>` and
   `:latest` to ECR, updates the service to the SHA image, and waits until the new version is the one
   answering (it fails if that does not happen). No AWS keys are stored in GitHub (OIDC).

## Day-to-day commands

| Task | Command |
|---|---|
| Show URL, service status, recent images | `deploy/status.sh` |
| Deploy from your laptop (same as CI) | `deploy/deploy.sh` |
| Change settings live (banner, walking speed) | `deploy/set-config.sh BANNER_TEXT="Hello class"` |
| Roll back to an older commit | `deploy/rollback.sh <sha>` (no argument lists recent tags) |
| Delete the service (stops the charges) | `deploy/teardown.sh` (add `--all` to remove ECR, roles, budget) |

## Timing for the live demo (important)

Express Mode deploys with a **canary rollout**: new tasks start, 5% of traffic moves to them, there is
a 3-minute bake, then 100% of traffic moves, then another 3-minute bake before the old tasks stop. A
rollback alarm watches for 4xx/5xx errors. Plan for **about 6 to 8 minutes** from push to fully live, and
during the first minutes a refresh may still show the old version.

- Start the deployment **before** you talk about it, and present architecture while it rolls out.
- The footer shows `Banner text | Version: <short SHA>`, so a code change shows a new version and a
  `set-config.sh` change shows new banner text.
- Rehearse the full cycle once, and keep a screen recording as a backup.

## Adding real restaurants

Edit `server/data/biteradius.sql` (the `INSERT` at the bottom), add dish photos under
`site/images/dishes/` using the filenames from the `dish_image` column, and open a pull request.
The pipeline rebuilds the database from the SQL on every push, and a broken SQL file fails the build
before anything ships. Coordinates must fall inside the service area (the database rejects pins outside it).
`visited` is data you change in the SQL file; the database is read-only at runtime.

## Cost and cleanup

You pay for Fargate, the Application Load Balancer, CloudWatch logs and data transfer. The load balancer
is usually the larger part. `config.env` caps the service at 2 tasks, and you can set `TASK_CPU=0.5` and
`TASK_MEMORY=1` to shrink the tasks. After grading run `deploy/teardown.sh --all`, then confirm in the
console that no load balancer remains (EC2 > Load Balancers).

## Troubleshooting

| Symptom | Likely cause and fix |
|---|---|
| `Unable to assume the service linked role` right after step 02 | IAM is still propagating. Wait a minute and retry (step 03 retries automatically) |
| GitHub Actions fails with `AccessDeniedException` on an `ecs:` call | The deploy role is missing an action. Add the action named in the error to `deploy/policies/github-deploy-policy.json`, then re-run `deploy/02-setup-iam.sh` |
| Task starts then stops with `exec format error` | The image was built for ARM (Apple Silicon). `push-image.sh` and CI build for `linux/amd64`; if you build by hand add `--platform linux/amd64` |
| `create-express-gateway-service` is rejected for CPU or memory | Clear `TASK_CPU` and `TASK_MEMORY` in `config.env` to use the defaults |
| Banner text disappears after an image deploy | The image-only update did not keep the environment variables. Run `deploy/set-config.sh BANNER_TEXT="..."` again, or change the CI deploy step to send the full environment too |
| Express Mode is unavailable in your account or region | Create a standard ECS Fargate service behind an Application Load Balancer instead (allowed by the outline) |
| Workflow fails at "Validate the database SQL" | There is an error in `server/data/biteradius.sql`. Run `cd server && npm run build-db` locally to see it |

## What was and was not tested

Tested in a sandbox: the server in both the repository layout and the Docker runtime layout, all
endpoints, database build and validation, the front end (pins, popups, footer, HTML escaping) in a
simulated browser with real Leaflet, every deploy script against a mocked `aws`/`docker`, bash lint
(shellcheck), and YAML/JSON syntax.

**Not tested** (no Docker or AWS account was available): `docker build`, and every real AWS call.
Express Mode is new, so run the steps once early, well before the demo, and fix anything AWS reports.
The IAM policy for the GitHub role is written from the documented actions; if the first pipeline run
reports a missing permission, see the troubleshooting table.

## Credits

Map data (c) OpenStreetMap contributors. Map library: Leaflet.
