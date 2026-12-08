# BiteRadius

A map of food spots in central Toronto. Drop a pin, pick a walking radius, and see what is nearby.

The service area runs from Dufferin St (west) to Bayview Ave (east), and from the waterfront to Bloor St (north).

- **Front end:** plain HTML, CSS and JavaScript with a Leaflet map. No build step.
- **Server:** Express with SQLite (built into Node), plus a small JSON API.
- **Hosting:** a Docker image in a private Amazon ECR repository, run on **Amazon ECS Express Mode**
  (Fargate + HTTPS load balancer + auto scaling) and deployed from GitHub Actions.

> **Why not App Runner?** AWS closed App Runner to new customers on April 30, 2026 and recommends
> ECS Express Mode instead. Express Mode is ECS on Fargate, which the NEST 206 Project 6 outline allows.
> Confirm this with your instructor.

## Contents

- [Features](#features)
- [Run it locally](#run-it-locally)
- [Project layout](#project-layout)
- [API](#api)
- [Settings](#settings)
- [User spots](#user-spots)
- [Approving shared spots](#approving-shared-spots)
- [Adding team picks](#adding-team-picks)
- [Deploy to AWS](#deploy-to-aws)
- [Day-to-day commands](#day-to-day-commands)
- [Timing for the live demo](#timing-for-the-live-demo)
- [Cost and cleanup](#cost-and-cleanup)
- [Troubleshooting](#troubleshooting)
- [Testing](#testing)

## Features

| Feature | What it does |
|---|---|
| Pin | Click or tap the map, or choose **Use my location**. **Clear pin** removes it |
| Radius | By walking time (5 to 30 minutes, default 10) or distance (250 m to 2 km) |
| Results | Every spot in the radius, closest first, numbered to match the map pins. A count button under the pin status jumps to the list |
| Empty radius | Offers to clear filters, show hidden layers or widen the radius, or lists the closest spots outside it |
| Filters | Cuisine, price (`$`, `$$`, `$$$`) and **Favourites only** |
| Map layers | **Show on map** switches team picks, your spots and other users' spots (off by default) |
| Favourites | Star a spot from its card or popup. Kept in this browser |
| Surprise me | Opens a random spot from the current list |
| Copy link | Shares the pin, radius, cuisine and price filters. The link contains the pin's position |
| Add a spot | Save your own spot at the pin, private or shared |

Walking distance is an estimate: straight-line distance times a detour factor (1.3), at 80 m per minute.

The pin's position is sent to OpenStreetMap services to look up addresses and businesses.

## Run it locally

You need Node.js **22.13 or newer**. SQLite is built into Node, so there is nothing to compile.

The quickest way is the launcher, which installs dependencies on the first run:

```bash
./start.sh           # macOS, Linux, Git Bash
start.bat            # Windows
```

Or run it by hand:

```bash
cd server
npm install
npm start            # builds the database on first start
```

Or use Docker (`start-docker.sh` / `start-docker.bat` do the same):

```bash
docker compose up --build
```

Then open <http://localhost:8080>.

| Task | Command (from `server/`) |
|---|---|
| Run the tests | `npm test` |
| Rebuild the database after editing the SQL | `npm run build-db` |

## Project layout

```
BiteRadius/
├── Dockerfile                  multi-stage, non-root, HEALTHCHECK, builds the database
├── docker-compose.yml          local container run, with a volume for user spots
├── start.*, start-docker.*     local launchers
├── .github/workflows/          ci.yml (pull requests to main), deploy.yml (push to main)
├── server/
│   ├── server.js               Express: API and static site
│   ├── user-store.js           storage for user spots (SQLite or DynamoDB)
│   ├── build-db.js             builds the SQLite file from the SQL below
│   ├── check-node.js           Node version check used by the launchers
│   ├── data/biteradius.sql     source of truth: schema and team picks
│   └── test/                   tests (Node's built-in runner)
├── site/
│   ├── index.html, 404.html, css/
│   ├── js/                     plain scripts, loaded in order by index.html
│   └── images/dishes/          dish photos (current ones are placeholders)
├── deploy/                     AWS scripts, settings and IAM policy templates
├── admin_data/                 tool that turns a list of place names into SQL
├── docs/, handoffs/            design notes and agent instructions
└── CLAUDE.md                   guidance for Claude Code, including architecture notes
```

## API

| Route | Purpose |
|---|---|
| `GET /healthz` | Health check |
| `GET /api/config` | Walking speed, detour factor, banner text, version |
| `GET /api/locations` | All team picks |
| `GET /api/user-locations?include=mine,others` | Your spots and other users' approved shared spots |
| `POST /api/user-locations` | Save a spot (JSON, same origin) |
| `DELETE /api/user-locations/:id` | Delete one of your own spots |
| `GET /api/name-suggestions?lat=&lng=` | Known spots within 75 m of a pin |

Team picks are read-only at runtime. User spots go in a separate, writable database.

## Settings

Environment variables read by the server:

| Variable | Default | Meaning |
|---|---|---|
| `PORT` | `8080` | Port to listen on |
| `BANNER_TEXT` | empty | Footer text |
| `WALK_M_PER_MIN` | `80` | Walking speed |
| `DETOUR_FACTOR` | `1.3` | Walking distance divided by straight-line distance |
| `IMAGE_TAG` | `dev` | Version shown in the footer (a full commit SHA is shortened to 7 characters) |
| `DB_PATH` | `server/data/biteradius.db` | Team picks database |
| `USER_STORE` | `sqlite` | `sqlite` or `dynamodb` |
| `USER_DB_PATH` | `server/data/user-locations.db` | User spots database (SQLite) |
| `USER_TABLE` | none | User spots table (DynamoDB) |
| `TRUST_PROXY` | unset | Set to `1` behind a load balancer |

On AWS these come from `deploy/config.env` and the deploy scripts.

## User spots

Drop a pin and choose **Add a spot here**. The form suggests names of known spots and OpenStreetMap
businesses near the pin.

- A browser cookie identifies your device, so there is no sign-in. Clearing cookies loses access to your spots.
- Spots are private unless you choose to share them.
- A shared spot is visible only to you until a team member approves it. Other users then see its
  details, never who added it.
- Limits: 50 spots per device. When 100 shared spots are waiting for approval, new spots can only be saved privately.

**Where they are stored**

| Environment | Storage | To start over |
|---|---|---|
| Node | `server/data/user-locations.db` | Stop the server and delete the file |
| Docker | the `userdata` volume | `docker compose down -v` |
| AWS | DynamoDB table `biteradius-user-locations`, which survives deploys and is shared by all tasks | `deploy/teardown.sh --all --delete-user-spots` deletes it |

The DynamoDB setup has only been tested with stand-ins, not on real AWS.

## Approving shared spots

Check the queue daily and just before a demo. Accept a spot if it looks like a real food business at
that pin and none of its text (name, dish, address, neighbourhood) is offensive, promotional or
personal. Accuracy of price, cuisine or dish is not checked.

### The admin page (main method)

Open `/admin` (for example `https://<service-url>/admin`) and log in with any user name and the admin
password. The page is off (404) unless the server has `ADMIN_PASSWORD` set.

- **Service health:** the server, the team picks database, the user spots store, and on AWS the ECS
  service's running vs desired tasks. **Refresh** checks again (the ECS answer can be up to 30 s old).
- **Waiting for review:** **Accept** moves a spot to *Ready to push*. **Reject** deletes it, for its
  owner too. A yellow note means the spot repeats a team pick (other users would not see it anyway).
- **Ready to push:** **Upload** makes every spot here visible to all users at once. **Clear queue**
  moves them all back to review; **Move back** does it for one.

Setting the password:

- **Locally:** `ADMIN_PASSWORD=pick-one npm start` (or set it in your shell before
  `docker compose up`). Local runs are plain http, so do not reuse a real password.
- **On AWS:** put the password on the first line of `deploy/.admin-password` (gitignored), or export
  `ADMIN_PASSWORD`, then run `deploy/set-config.sh` or `deploy/deploy.sh`. Also add it as the
  `ADMIN_PASSWORD` secret in GitHub (Settings > Secrets and variables > Actions): every deploy from
  `main` resends all settings, and without the secret it turns the admin page off.
  It is stored as a plain environment variable, so anyone with ECS read access in the account can read it.
- **Once per AWS account:** run `deploy/05-setup-dynamodb.sh` again so the task role may call
  `ecs:DescribeServices` (the ECS health row fails with "not authorized" until then).

### Fallback: by hand

Taking a live spot down is not on the admin page. Do it in the database: set `approved` to false
(it goes back to *Waiting for review*) or delete the row.

**PostgreSQL (current setup):** connect to the database and use the `user_locations` table:

```sql
SELECT location_id, name, signature_dish, address, neighbourhood, staged FROM user_locations
  WHERE visibility = 'public' AND approved = FALSE;        -- waiting and ready to push
UPDATE user_locations SET approved = TRUE, staged = FALSE WHERE location_id = '...';  -- approve
UPDATE user_locations SET approved = FALSE WHERE location_id = '...';                 -- take down
DELETE FROM user_locations WHERE location_id = '...';                                 -- reject
```

**DynamoDB** (if `USER_STORE=dynamodb`; console > Explore items > `biteradius-user-locations`):

- Find waiting spots: Scan with filters `visibility` equal to `public` and `approved` "Not exists".
- Approve: edit the item, add a **Boolean** attribute `approved` set to true.
- Reject: delete the item. It disappears for its owner too.
- Hide an approved spot again: set `approved` to false, or delete the item. A spot set to false counts
  as waiting but the "Not exists" filter will not list it, so deleting is usually better.

**Local SQLite store** (older setup), in Git Bash, macOS or Linux, from `server/` (the server must have started at least once):

```bash
# list waiting spots
node -e "const {DatabaseSync}=require('node:sqlite');console.log(new DatabaseSync(process.env.USER_DB_PATH||'data/user-locations.db').prepare(\"SELECT location_id,name,signature_dish,address,neighbourhood,latitude,longitude FROM user_locations WHERE visibility='public' AND approved=0\").all())"
# approve one (to reject, use: DELETE FROM user_locations WHERE location_id=?)
node -e "const {DatabaseSync}=require('node:sqlite');console.log(new DatabaseSync(process.env.USER_DB_PATH||'data/user-locations.db').prepare('UPDATE user_locations SET approved=1 WHERE location_id=?').run(process.argv[1]))" LOCATION_ID
```

In Docker, put `docker compose exec biteradius` in front of each command.

To show it live: save a shared spot, approve it, then tick **Other users' spots** again in a second
browser.

## Adding team picks

`server/data/biteradius.sql` holds all team picks. Edit it, never the `.db` file, and open a pull
request. A broken SQL file fails the build before anything ships.

> **Current data:** 68 imported places plus 6 fictional test entries (names starting with "Test"),
> which should be removed before a public launch. Imported places have a placeholder price of `$$`,
> and cuisine `Other` means unknown. Check both by hand.

**One spot at a time**

- Add an `INSERT` to the SQL file. Coordinates must fall inside the service area (the database rejects others).
- To promote a user spot, use **Copy SQL** on it and paste the result into the SQL file. The button
  shows only in admin mode: open the site once with `?admin=1` (the browser remembers it; `?admin=0`
  turns it off).
- Put dish photos under `site/images/dishes/` and set `dish_image` to the matching path. A spot
  without a photo shows a cuisine icon.
- `visited` is also set in the SQL file.

**Many spots from a list**

`admin_data/geocode.js` takes a CSV with `Title` and `URL` columns (optionally `Note` and `Comment`)
and looks up each name on OpenStreetMap, at about one request per second. From the repository root:

```bash
node admin_data/geocode.js admin_data/numba2.csv        # add a number to limit the rows
```

It overwrites two files in `admin_data/`:

- `spots.sql`: places with one clear match inside the map. Check them, then copy them into `biteradius.sql`.
- `review.csv`: places to check by hand (not found, several branches, duplicates, no name).

Places outside the map are only counted. Results are cached in `geocode-cache.json`.

## Deploy to AWS

> **Merging to `main` deploys.** The deploy workflow fails until steps 1 to 3 below are done.

You need: an AWS account with admin-level access for the one-time setup, AWS CLI v2, `jq`, Docker,
git, and a GitHub repository for this code. The scripts are bash: use macOS, Linux, WSL, Git Bash,
or AWS CloudShell (CloudShell has the AWS CLI and jq).

**Service created before DynamoDB was added?** Before merging or deploying, re-run
`deploy/02-setup-iam.sh` (lets GitHub pass the new role) and run `deploy/05-setup-dynamodb.sh`.

1. **Edit `deploy/config.env`**: set `GITHUB_REPO` (owner/repo), `ALERT_EMAIL`, and check `AWS_REGION`.
2. **Log in to AWS** (`aws configure` or `aws sso login`), then run from the repo root, in this order:

```bash
chmod +x deploy/*.sh                 # only needed if the files lost their executable bit

deploy/04-setup-budget.sh            # cost alert first
deploy/01-setup-ecr.sh               # private ECR repo (scan on push, keep last 10 images)
deploy/02-setup-iam.sh               # task roles + GitHub OIDC role (wait ~1 min afterwards)
deploy/05-setup-dynamodb.sh          # table for user-added spots + the app's task role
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
   `:latest` to ECR, updates the service to the SHA image with the settings in `deploy/config.env`, and
   waits until the new version is the one answering (it fails if that does not happen). No AWS keys are
   stored in GitHub (OIDC).

Pull requests to `main` run a separate check: build the database, run the tests, build the image and
call the container's health check.

## Day-to-day commands

| Task | Command |
|---|---|
| Show URL, service status, recent images | `deploy/status.sh` |
| Deploy from your laptop | `deploy/deploy.sh` |
| Change settings live (banner, walking speed, detour factor) | `deploy/set-config.sh BANNER_TEXT="Hello class"` |
| Roll back to an older commit | `deploy/rollback.sh <sha>` (no argument lists recent tags) |
| Redundancy demo: stop one task, watch the site stay up | `deploy/chaos.sh` |
| Delete the service (stops the charges) | `deploy/teardown.sh` (add `--all` to remove ECR, roles, budget; saved user spots are kept unless you also pass `--delete-user-spots`) |

Every deploy, rollback and `set-config.sh` sends the complete settings from your copy of
`deploy/config.env`. A change made with `set-config.sh` lasts until the next one, so edit `config.env`
(and commit it) to keep it. Images built before DynamoDB was added cannot run with these settings, so
do not roll back to them.

## Redundancy

| Failure | What covers it |
|---|---|
| A task crashes | Two tasks run (`MIN_TASKS=2`); ECS replaces the lost one |
| An availability zone goes down | The load balancer and DynamoDB span zones; ECS spreads tasks across them. Check the zones with `deploy/chaos.sh` |
| A bad deploy | Canary rollout with automatic rollback, the deploy workflow's checks, `deploy/rollback.sh` |
| Spots deleted or damaged | DynamoDB point-in-time recovery and deletion protection |
| A whole region goes down | Not covered |

**Service created before this?** Re-run `deploy/05-setup-dynamodb.sh` and `deploy/04-setup-budget.sh`.
The next deploy applies the new task count and size.

**Restoring user spots.** Recovery always creates a *new* table, and the app keeps using the old name.
In the DynamoDB console:

1. Open `biteradius-user-locations` > Backups > **Restore**, pick a time before the damage, and name
   the new table `biteradius-user-locations-restored`.
2. When it is ready, copy the missing items back into `biteradius-user-locations` (for a few items,
   Explore items > Create item). The app reads them straight away.

Rows saved after the chosen time are only in the original table, so do not delete it.

**Live demo.** Run `deploy/chaos.sh`. It lists each task and its zone, stops one, requests the site
every second (`.` answered, `X` failed) until a replacement runs, then prints the totals. A few
requests may fail at the moment of the stop, so rehearse before promising none.

## Timing for the live demo

Express Mode deploys with a **canary rollout**: new tasks start, 5% of traffic moves to them, there is
a 3-minute bake, then 100% of traffic moves, then another 3-minute bake before the old tasks stop. A
rollback alarm watches for 4xx/5xx errors. Plan for **about 6 to 8 minutes** from push to fully live, and
during the first minutes a refresh may still show the old version.

- Start the deployment **before** you talk about it, and present architecture while it rolls out.
- The footer shows `Banner text | Version: <short SHA>`, so a code change shows a new version and a
  `set-config.sh` change shows new banner text.
- Rehearse the full cycle once, and keep a screen recording as a backup.

## Cost and cleanup

You pay for Fargate, the Application Load Balancer, DynamoDB requests, CloudWatch logs and data
transfer, and public IPv4 addresses. `config.env` runs 2 tasks (up to 3) at 0.25 vCPU / 0.5 GB, which
is roughly $50 to $55 USD a month, or about $13 a week (an estimate, not a price quote). The monthly
budget alert is set to $50, so run the service only around the demo and grading. After grading run
`deploy/teardown.sh --all --delete-user-spots`, then confirm in the console that no load balancer remains
(EC2 > Load Balancers).

## Troubleshooting

| Symptom | Likely cause and fix |
|---|---|
| `Unable to assume the service linked role` right after step 02 | IAM is still propagating. Wait a minute and retry (step 03 retries automatically) |
| GitHub Actions fails with `AccessDeniedException` on an `ecs:` call | The deploy role is missing an action. Add the action named in the error to `deploy/policies/github-deploy-policy.json`, then re-run `deploy/02-setup-iam.sh` |
| Task starts then stops with `exec format error` | The image was built for ARM (Apple Silicon). `push-image.sh` and CI build for `linux/amd64`; if you build by hand add `--platform linux/amd64` |
| `create-express-gateway-service` is rejected for CPU or memory | Clear `TASK_CPU` and `TASK_MEMORY` in `config.env` to use the defaults |
| Banner text changes back after a deploy | Deploys send `deploy/config.env`. Put the new `BANNER_TEXT` there and commit it |
| Saving a spot shows "Server error" on AWS | Check the task logs. Run `deploy/05-setup-dynamodb.sh`, then deploy again so the task has the role |
| Express Mode is unavailable in your account or region | Create a standard ECS Fargate service behind an Application Load Balancer instead (allowed by the outline) |
| The deploy workflow fails at "Validate the database SQL" | There is an error in `server/data/biteradius.sql`. Run `cd server && npm run build-db` locally to see it |

## Testing

`cd server && npm test` covers the API (against a real server on temporary databases), the user-spot
store (DynamoDB through a stand-in client) and the empty-radius logic. There is no linter.

Earlier sandbox testing also covered the server in the Docker runtime layout, the front end in a
simulated browser, the deploy scripts against mocked `aws`/`docker` commands, shellcheck and YAML/JSON
syntax. Those checks predate some later changes.

**Not confirmed:** real AWS calls, including DynamoDB. Run the setup well before the demo and fix
anything AWS reports. If the first pipeline run reports a missing permission, see the troubleshooting table.

## Credits

Map and location data (c) OpenStreetMap contributors (ODbL). Map library: Leaflet.
