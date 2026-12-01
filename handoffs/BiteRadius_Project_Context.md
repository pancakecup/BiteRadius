# BiteRadius: Current Project State (single-file context)
This file replaces the older `BiteRadius_Container_Handoff.md`, which is out of date. It holds the current source of the BiteRadius project (NEST 206, Project 6) so it can be used as project knowledge.

## Key decisions (current)
- **Hosting:** Docker image in a private Amazon ECR repo, run on **Amazon ECS Express Mode** (Fargate + HTTPS load balancer). AWS App Runner closed to new customers on April 30, 2026, so it is no longer used.
- **CI/CD:** GitHub Actions with OIDC (no stored AWS keys). Push to `main` builds the image, pushes `:<commit SHA>` and `:latest` to ECR, and updates the service to the SHA image.
- **Database:** SQLite built from `server/data/biteradius.sql` at image build time, using Node's built-in `node:sqlite` (Node 22.13+; no native modules). Read-only at runtime. Currently holds 5 TEST locations.
- **App:** Node/Express (`/healthz`, `/api/config`, `/api/locations`) serving a Leaflet map. Pins show the price level ($, $$, $$$); a check mark means visited. Popups show dish photo, cuisine, signature dish, rating and a Google Maps link.
- **Config demo:** `BANNER_TEXT`, `DETOUR_FACTOR`, `WALK_M_PER_MIN` are environment variables changed with `deploy/set-config.sh`.
- **Rollouts** use a canary: allow about 6 to 8 minutes from push to 100% traffic.
- **Tested** in a sandbox (server, front end in jsdom, scripts against a mocked `aws`). **Not tested:** `docker build` and real AWS calls.
- Dish images in `site/images/dishes/` are generated placeholders (binary files, not included here).

## File index
- `README.md`
- `Dockerfile`
- `docker-compose.yml`
- `.dockerignore`
- `.github/workflows/deploy.yml`
- `server/package.json`
- `server/server.js`
- `server/build-db.js`
- `server/check-node.js`
- `server/data/biteradius.sql`
- `site/index.html`
- `site/404.html`
- `site/css/styles.css`
- `site/js/boundary.js`
- `site/js/app.js`
- `deploy/config.env`
- `deploy/lib.sh`
- `deploy/01-setup-ecr.sh`
- `deploy/02-setup-iam.sh`
- `deploy/03-create-service.sh`
- `deploy/04-setup-budget.sh`
- `deploy/push-image.sh`
- `deploy/deploy.sh`
- `deploy/set-config.sh`
- `deploy/rollback.sh`
- `deploy/status.sh`
- `deploy/teardown.sh`
- `deploy/policies/github-deploy-policy.json`
- `deploy/policies/trust-github-oidc.json`


---

## `README.md`

~~~~markdown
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
├── .github/workflows/deploy.yml   push to main -> build, push to ECR, deploy
├── server/
│   ├── server.js               Express: /healthz, /api/config, /api/locations, static site
│   ├── build-db.js             builds the SQLite file from data/biteradius.sql (Node's built-in SQLite)
│   ├── data/biteradius.sql     schema + 5 TEST locations (edit this to add real spots)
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

## Deploy to AWS

You need: an AWS account with admin-level access for the one-time setup, AWS CLI v2, `jq`, Docker,
git, and a GitHub repository for this code. The scripts are bash: use macOS, Linux, WSL, Git Bash,
or AWS CloudShell (CloudShell has the AWS CLI and jq).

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
   `:latest` to ECR, and updates the service to the SHA image. No AWS keys are stored in GitHub (OIDC).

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
~~~~

---

## `Dockerfile`

~~~~
# syntax=docker/dockerfile:1

# ---- Stage 1: install production dependencies and build the SQLite database ----
FROM node:22-alpine AS build
WORKDIR /app
COPY server/package*.json ./
RUN npm ci --omit=dev
COPY server/build-db.js ./
COPY server/data/biteradius.sql ./data/biteradius.sql
RUN node build-db.js

# ---- Stage 2: small runtime image ----
FROM node:22-alpine
WORKDIR /app
ARG IMAGE_TAG=dev
ENV NODE_ENV=production PORT=8080 IMAGE_TAG=$IMAGE_TAG
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/data/biteradius.db ./data/biteradius.db
COPY server/server.js server/build-db.js ./
COPY site ./site
USER node
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
  CMD wget -qO- http://localhost:8080/healthz || exit 1
CMD ["node", "--disable-warning=ExperimentalWarning", "server.js"]
~~~~

---

## `docker-compose.yml`

~~~~yaml
# Local development: docker compose up --build   ->  http://localhost:8080
services:
  biteradius:
    build:
      context: .
      args:
        IMAGE_TAG: local
    ports:
      - "8080:8080"
    environment:
      WALK_M_PER_MIN: "80"
      DETOUR_FACTOR: "1.3"
      BANNER_TEXT: "Local dev build"
~~~~

---

## `.dockerignore`

~~~~
.git
.github
deploy
docs
node_modules
server/node_modules
server/data/*.db
server/data/*.db-journal
*.md
docker-compose.yml
.env
~~~~

---

## `.github/workflows/deploy.yml`

~~~~yaml
name: Build, push and deploy BiteRadius

on:
  push:
    branches: [main]
  workflow_dispatch:

permissions:
  id-token: write   # required for OIDC
  contents: read

concurrency:
  group: deploy
  cancel-in-progress: false

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - name: Check out code
        uses: actions/checkout@v4

      - name: Set up Node
        uses: actions/setup-node@v4
        with:
          node-version: 22
          cache: npm
          cache-dependency-path: server/package-lock.json

      - name: Validate the database SQL (build it and count locations)
        working-directory: server
        run: |
          npm ci
          node build-db.js

      - name: Configure AWS credentials (OIDC)
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
          aws-region: ${{ secrets.AWS_REGION }}

      - name: Log in to Amazon ECR
        id: ecr
        uses: aws-actions/amazon-ecr-login@v2

      - name: Build and push image (SHA and latest tags)
        env:
          REPO: ${{ steps.ecr.outputs.registry }}/${{ secrets.ECR_REPOSITORY }}
        run: |
          docker build --build-arg IMAGE_TAG=${{ github.sha }} \
            -t "$REPO:${{ github.sha }}" -t "$REPO:latest" .
          docker push "$REPO:${{ github.sha }}"
          docker push "$REPO:latest"

      - name: Deploy the commit SHA image to ECS Express Mode
        env:
          REPO: ${{ steps.ecr.outputs.registry }}/${{ secrets.ECR_REPOSITORY }}
        run: |
          aws ecs update-express-gateway-service \
            --service-arn "${{ secrets.ECS_SERVICE_ARN }}" \
            --primary-container "{\"image\": \"$REPO:${{ github.sha }}\"}"
          echo "Deployment started for ${{ github.sha }}. Express Mode uses a canary rollout (about 6 to 8 minutes)."
~~~~

---

## `server/package.json`

~~~~json
{
  "name": "biteradius",
  "version": "1.0.0",
  "private": true,
  "main": "server.js",
  "engines": { "node": ">=22.13" },
  "scripts": {
    "start": "node --disable-warning=ExperimentalWarning server.js",
    "build-db": "node build-db.js"
  },
  "dependencies": {
    "express": "^4.19.2"
  }
}
~~~~

---

## `server/server.js`

~~~~js
const express = require("express");
const fs = require("fs");
const path = require("path");
const { DatabaseSync } = require("node:sqlite");
const { buildDb } = require("./build-db");

const app = express();

// Works both in the Docker image (/app/server.js + /app/site) and in the repo (server/ + site/).
const SITE_DIR = [path.join(__dirname, "site"), path.join(__dirname, "..", "site")]
  .find(p => fs.existsSync(p));
if (!SITE_DIR) throw new Error("Could not find the site/ folder");

const SQL_PATH = path.join(__dirname, "data", "biteradius.sql");
const DB_PATH = process.env.DB_PATH || path.join(__dirname, "data", "biteradius.db");

// Local development: build the database from the .sql file if it doesn't exist yet.
// (In Docker the database is built at image build time.)
if (!fs.existsSync(DB_PATH) && fs.existsSync(SQL_PATH)) {
  console.log(`Building ${DB_PATH} from ${SQL_PATH}`);
  buildDb(SQL_PATH, DB_PATH);
}

// Read-only: the database is seed data shipped with the image.
const db = new DatabaseSync(DB_PATH, { readOnly: true });

const listLocations = db.prepare(`
  SELECT location_id, name, cuisine, latitude, longitude, address, neighbourhood,
         price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url
  FROM v_locations
  ORDER BY location_id
`);

const toSpot = r => ({
  id: r.location_id,
  name: r.name,
  cuisine: r.cuisine,
  lat: r.latitude,
  lng: r.longitude,
  address: r.address,
  neighbourhood: r.neighbourhood,
  priceLevel: r.price_level,
  visited: r.visited === 1,
  visitedOn: r.visited_on,
  signatureDish: r.signature_dish,
  dishImage: r.dish_image,
  rating: r.rating,
  mapsUrl: r.maps_url
});

// ---------- Config from environment variables ----------
// Changing these on the running service (see deploy/set-config.sh) is the "live config update".
function config() {
  const tag = process.env.IMAGE_TAG || "dev";
  return {
    walkMetersPerMin: Number(process.env.WALK_M_PER_MIN || 80),
    detourFactor: Number(process.env.DETOUR_FACTOR || 1.3),
    bannerText: process.env.BANNER_TEXT || "",
    // Show a short commit SHA instead of the full 40 characters
    version: /^[0-9a-f]{40}$/.test(tag) ? tag.slice(0, 7) : tag
  };
}

// ---------- Health check ----------
app.get("/healthz", (_req, res) => res.send("ok"));

// ---------- Config ----------
app.get("/api/config", (_req, res) => {
  res.set("Cache-Control", "no-store");
  res.json(config());
});

// ---------- All locations (small dataset, so one call is fine) ----------
app.get("/api/locations", (_req, res) => {
  try {
    const locations = listLocations.all().map(toSpot);
    res.set("Cache-Control", "no-cache");
    res.json({ count: locations.length, locations });
  } catch (err) {
    console.error("Database error:", err);
    res.status(500).json({ error: "Could not read locations" });
  }
});

// ---------- Static site ----------
app.use(express.static(SITE_DIR, {
  setHeaders(res, filePath) {
    if (/\.(html|json)$/.test(filePath)) res.set("Cache-Control", "no-cache");
    else res.set("Cache-Control", "public, max-age=3600");
  }
}));

// ---------- 404 ----------
app.use((_req, res) => {
  const page = path.join(SITE_DIR, "404.html");
  if (fs.existsSync(page)) res.status(404).sendFile(page);
  else res.status(404).send("Not found");
});

const port = process.env.PORT || 8080;
app.listen(port, () => console.log(`BiteRadius listening on ${port}`));
~~~~

---

## `server/build-db.js`

~~~~js
// Builds the SQLite database file from data/biteradius.sql using Node's built-in SQLite
// (node:sqlite, Node 22.13 or newer), so there is no native module to install or compile.
// Used by the Dockerfile (build stage), by CI (as a validity check), and by server.js
// when the .db file is missing (local development).
const fs = require("fs");
const path = require("path");
const { DatabaseSync } = require("node:sqlite");

function buildDb(
  sqlPath = path.join(__dirname, "data", "biteradius.sql"),
  dbPath = path.join(__dirname, "data", "biteradius.db")
) {
  const sql = fs.readFileSync(sqlPath, "utf8");
  for (const f of [dbPath, dbPath + "-journal"]) fs.rmSync(f, { force: true });

  const db = new DatabaseSync(dbPath);
  let ok = false;
  try {
    db.exec(sql);
    const n = db.prepare("SELECT COUNT(*) AS n FROM locations").get().n;
    ok = true;
    return n;
  } finally {
    db.close();
    if (!ok) fs.rmSync(dbPath, { force: true }); // never leave a half-built database behind
  }
}

module.exports = { buildDb };

if (require.main === module) {
  try {
    const n = buildDb();
    if (n === 0) throw new Error("The database has no locations");
    console.log(`Built database with ${n} locations`);
  } catch (err) {
    console.error("Database build failed:", err.message);
    process.exit(1);
  }
}
~~~~

---

## `server/check-node.js`

~~~~js
// Exits with an error message if this Node.js version has no built-in SQLite.
try {
  require("node:sqlite");
} catch {
  console.error(`Node.js ${process.versions.node} is too old. BiteRadius needs Node.js 22.13 or newer.`);
  console.error("Download the current LTS from https://nodejs.org");
  process.exit(1);
}
~~~~

---

## `server/data/biteradius.sql`

~~~~sql
-- BiteRadius TEST database (SQLite): schema + 5 sample locations
-- Run with: sqlite3 biteradius.db < biteradius.sql

PRAGMA foreign_keys = ON;

-- ---------- Lookup table: allowed cuisines ----------
CREATE TABLE IF NOT EXISTS cuisines (
    cuisine_id  INTEGER PRIMARY KEY AUTOINCREMENT,
    name        TEXT NOT NULL UNIQUE
);

INSERT OR IGNORE INTO cuisines (name) VALUES
    ('Japanese'), ('Chinese'), ('Korean'), ('Thai'), ('Vietnamese'),
    ('Indian'), ('Italian'), ('Mexican'), ('Middle Eastern'), ('Caribbean'),
    ('Greek'), ('Burgers'), ('Pizza'), ('Cafe/Bakery'), ('Vegetarian/Vegan'),
    ('Other');

-- ---------- Main table: one row per food spot ----------
CREATE TABLE IF NOT EXISTS locations (
    location_id     INTEGER PRIMARY KEY AUTOINCREMENT,

    name            TEXT    NOT NULL,
    cuisine_id      INTEGER NOT NULL REFERENCES cuisines(cuisine_id),

    -- Location (what the map uses). Bounds match the service area in boundary.js.
    latitude        REAL    NOT NULL CHECK (latitude  BETWEEN 43.6375 AND 43.6735),
    longitude       REAL    NOT NULL CHECK (longitude BETWEEN -79.4358 AND -79.3590),
    address         TEXT,
    neighbourhood   TEXT,

    -- General pricing, set manually: $, $$, or $$$
    price_level     TEXT    NOT NULL CHECK (price_level IN ('$', '$$', '$$$')),

    -- Visited tracking (0 = not yet, 1 = visited)
    visited         INTEGER NOT NULL DEFAULT 0 CHECK (visited IN (0, 1)),
    visited_on      TEXT,   -- ISO date, e.g. '2026-11-20' (optional)

    -- Signature dish + image of the dish (store a path or URL, not the file itself)
    signature_dish  TEXT,
    dish_image      TEXT,   -- e.g. 'images/dishes/tonkotsu-ramen.jpg'

    -- Optional extras
    rating          REAL    CHECK (rating IS NULL OR rating BETWEEN 0 AND 5),
    maps_url        TEXT,
    notes           TEXT,

    created_at      TEXT    NOT NULL DEFAULT (datetime('now')),

    -- A visit date only makes sense if the spot is marked visited
    CHECK (visited = 1 OR visited_on IS NULL),
    -- No accidental duplicates at the same spot
    UNIQUE (name, latitude, longitude)
);

CREATE INDEX IF NOT EXISTS idx_locations_cuisine ON locations(cuisine_id);
CREATE INDEX IF NOT EXISTS idx_locations_price   ON locations(price_level);
CREATE INDEX IF NOT EXISTS idx_locations_coords  ON locations(latitude, longitude);

-- ---------- Convenience view: cuisine shown by name ----------
CREATE VIEW IF NOT EXISTS v_locations AS
SELECT
    l.location_id, l.name, c.name AS cuisine,
    l.latitude, l.longitude, l.address, l.neighbourhood,
    l.price_level, l.visited, l.visited_on,
    l.signature_dish, l.dish_image, l.rating, l.maps_url, l.notes
FROM locations l
JOIN cuisines c ON c.cuisine_id = l.cuisine_id;

-- ---------- TEST DATA: 5 fictional spots (names are placeholders; coordinates are approximate neighbourhood locations inside the service area) ----------
INSERT OR IGNORE INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url)
VALUES
    ('Test Ramen House',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.6544, -79.4007, '1 Test St', 'Kensington Market',
     '$$', 1, '2026-11-20', 'Tonkotsu ramen', 'images/dishes/tonkotsu-ramen.jpg', 4.6,
     'https://www.google.com/maps/search/?api=1&query=Test+Ramen+House+Toronto'),

    ('Test Taqueria',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     43.6489, -79.3965, '2 Test Ave', 'Queen West',
     '$', 0, NULL, 'Al pastor tacos', 'images/dishes/al-pastor-tacos.jpg', 4.4,
     'https://www.google.com/maps/search/?api=1&query=Test+Taqueria+Toronto'),

    ('Test Trattoria',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Italian'),
     43.6650, -79.3920, '3 Test Rd', 'Yorkville',
     '$$$', 0, NULL, 'Cacio e pepe', 'images/dishes/cacio-e-pepe.jpg', 4.7,
     'https://www.google.com/maps/search/?api=1&query=Test+Trattoria+Toronto'),

    ('Test Pho Palace',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.6529, -79.3980, '4 Test Blvd', 'Chinatown',
     '$', 1, '2026-11-24', 'Beef pho', 'images/dishes/beef-pho.jpg', 4.5,
     'https://www.google.com/maps/search/?api=1&query=Test+Pho+Palace+Toronto'),

    ('Test Bakery',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.6490, -79.3700, '5 Test Lane', 'St. Lawrence',
     '$$', 0, NULL, 'Almond croissant', 'images/dishes/almond-croissant.jpg', 4.3,
     'https://www.google.com/maps/search/?api=1&query=Test+Bakery+Toronto');
~~~~

---

## `site/index.html`

~~~~html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="referrer" content="strict-origin-when-cross-origin">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>BiteRadius | Best food within walking distance in Toronto</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500&family=Poppins:wght@600;700&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css"
        integrity="sha256-p4NxAoJBhIIN+hmNHrzRCf9tD/miZyoHS5obTRR9BMY=" crossorigin="">
  <link rel="stylesheet" href="css/styles.css">
</head>
<body>
  <header class="header">
    <h1>BiteRadius</h1>
    <p>Drop a pin anywhere in Toronto and see the best places to eat nearby.</p>
  </header>

  <main class="layout">
    <section class="map-wrap" aria-label="Map of Toronto">
      <div id="map" role="application" aria-label="Interactive map. Click or tap to place a pin."></div>
    </section>

    <aside class="panel">
      <h2>Your pin</h2>
      <p id="status" class="status" role="status" aria-live="polite">Click the map to drop a pin.</p>
      <h2 class="area-title">Map area</h2>
      <p class="area-note">Dufferin St (west), Bloor St (north), Bayview Ave (east) and the waterfront (south).</p>
      <h2 class="area-title">Food spots</h2>
      <p id="spots-status" class="area-note" role="status" aria-live="polite">Loading spots&hellip;</p>
    </aside>
  </main>

  <footer class="footer">
    <p id="footer-text"></p>
  </footer>

  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"
          integrity="sha256-20nQCchB9co0qIjJZRGuk2/Z9VM+kNiyxNV1lvTlZBo=" crossorigin=""></script>
  <script src="js/boundary.js"></script>
  <script src="js/app.js"></script>
</body>
</html>
~~~~

---

## `site/404.html`

~~~~html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Page not found | BiteRadius</title>
  <link rel="stylesheet" href="/css/styles.css">
</head>
<body>
  <header class="header">
    <h1>BiteRadius</h1>
    <p>Hmm, that page isn&rsquo;t on the map.</p>
  </header>
  <main style="padding: 24px;">
    <h2>404: Page not found</h2>
    <p><a href="/">Back to the map</a></p>
  </main>
</body>
</html>
~~~~

---

## `site/css/styles.css`

~~~~css
:root {
  --cream: #FFFBEB;
  --charcoal: #111827;
  --tomato: #DC2626;
  --saffron: #F59E0B;
  --white: #FFFFFF;
  --muted: #6B7280;
  --font-body: Inter, system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
  --font-head: Poppins, system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
}

* { box-sizing: border-box; }

html, body { height: 100%; margin: 0; }

body {
  display: flex;
  flex-direction: column;
  background: var(--cream);
  color: var(--charcoal);
  font-family: var(--font-body);
  line-height: 1.5;
}

.header {
  background: var(--charcoal);
  color: var(--white);
  padding: 16px 24px;
}
.header h1 {
  margin: 0;
  font-family: var(--font-head);
  font-weight: 700;
  font-size: 1.5rem;
}
.header p { margin: 4px 0 0; color: #E5E7EB; font-size: 0.95rem; }

/* Desktop: map left (~60%), panel right (~40%) */
.layout {
  flex: 1;
  display: grid;
  grid-template-columns: 60fr 40fr;
  min-height: 0;
}

.map-wrap { position: relative; min-height: 0; }
#map { position: absolute; inset: 0; }

.panel { padding: 24px; overflow-y: auto; }
.panel h2 {
  margin: 0 0 8px;
  font-family: var(--font-head);
  font-weight: 600;
  font-size: 1.25rem;
}

.status {
  margin: 0;
  padding: 12px 16px;
  background: var(--white);
  border-radius: 12px;
  box-shadow: 0 1px 4px rgba(17, 24, 39, 0.12);
  color: var(--muted);
}
.status.is-set { color: var(--charcoal); }
.status.is-warn { color: var(--tomato); }
.area-title { margin-top: 24px !important; }
.area-note { margin: 0; color: var(--muted); font-size: 0.95rem; }

/* Pin marker */
.pin { background: none; border: 0; }
.pin-dot {
  display: block;
  width: 28px;
  height: 28px;
  background: var(--tomato);
  border: 3px solid var(--white);
  border-radius: 50% 50% 50% 0;
  transform: rotate(-45deg);
  box-shadow: 0 2px 6px rgba(0, 0, 0, 0.35);
}
.pin-dot.bounce { animation: bounce 0.5s ease-out; }

@keyframes bounce {
  0%   { transform: translateY(-24px) rotate(-45deg); }
  60%  { transform: translateY(4px) rotate(-45deg); }
  100% { transform: translateY(0) rotate(-45deg); }
}

:focus-visible { outline: 3px solid var(--saffron); outline-offset: 2px; }

/* Mobile: map on top, results below */
@media (max-width: 800px) {
  .layout { grid-template-columns: 1fr; grid-template-rows: 55vh auto; }
}

@media (prefers-reduced-motion: reduce) {
  .pin-dot.bounce { animation: none; }
}

/* Food spot pins and popups */
.spot { background: none; border: 0; }
.spot-pin {
  display: inline-block;
  min-width: 40px;
  padding: 3px 10px;
  border: 2px solid var(--white);
  border-radius: 999px;
  background: var(--charcoal);
  color: var(--saffron);
  font: 600 0.8rem/1.3 var(--font-head);
  text-align: center;
  white-space: nowrap;
  box-shadow: 0 2px 6px rgba(0, 0, 0, 0.35);
}
.spot-pin.is-visited { background: var(--saffron); color: var(--charcoal); }

.spot-popup { font-family: var(--font-body); }
.spot-img { display: block; width: 100%; max-height: 120px; object-fit: cover; border-radius: 8px; margin-bottom: 8px; }
.spot-name { margin: 0 0 4px; font: 600 1rem/1.3 var(--font-head); }
.spot-popup p { margin: 0 0 4px; }
.spot-meta { color: var(--muted); font-size: 0.9rem; }
.spot-dish { font-size: 0.95rem; }
.spot-visit { font-size: 0.9rem; font-weight: 500; }
.spot-link { color: var(--tomato); font-weight: 500; }

/* Footer (banner text + image version) */
.footer {
  padding: 8px 24px;
  background: var(--charcoal);
  color: #E5E7EB;
  font-size: 0.85rem;
}
.footer p { margin: 0; }
~~~~

---

## `site/js/boundary.js`

~~~~js
// Service area for BiteRadius (approximate; tune the points below if needed)
//   North edge: Bloor St (west to east)      West edge: Dufferin St
//   East edge:  Bayview Ave                   South edge: Toronto waterfront (assumed)
// Points are [lat, lng], listed clockwise starting at Dufferin & Bloor.
const BOUNDARY = [
  // North edge, following Bloor St
  [43.6600, -79.4358], // Dufferin
  [43.6665, -79.4112], // Bathurst
  [43.6672, -79.4037], // Spadina
  [43.6700, -79.3900], // Bay
  [43.6709, -79.3860], // Yonge
  [43.6722, -79.3765], // Sherbourne
  [43.6735, -79.3665], // Bayview
  // East edge, following Bayview Ave south
  [43.6575, -79.3610], // Queen St E
  [43.6500, -79.3590], // Front/Mill St
  [43.6375, -79.3590], // waterfront
  // South edge, along the waterfront
  [43.6375, -79.4240],
  // West edge, following Dufferin St north
  [43.6425, -79.4315], // Queen St W
];

// Ray-casting point-in-polygon test. Returns true if (lat, lng) is inside the area.
function insideArea(lat, lng, poly = BOUNDARY) {
  let inside = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const [yi, xi] = poly[i];
    const [yj, xj] = poly[j];
    const crosses = (yi > lat) !== (yj > lat) &&
      lng < ((xj - xi) * (lat - yi)) / (yj - yi) + xi;
    if (crosses) inside = !inside;
  }
  return inside;
}

if (typeof module !== "undefined") module.exports = { BOUNDARY, insideArea };
~~~~

---

## `site/js/app.js`

~~~~js
// ---------- F1: Leaflet map of Toronto (OpenStreetMap tiles) ----------
// Map is limited to the service area in boundary.js:
// Dufferin St (west), Bloor St (north), Bayview Ave (east).
const areaBounds = L.latLngBounds(BOUNDARY);

const map = L.map("map", { maxBoundsViscosity: 1.0 });
map.fitBounds(areaBounds);
map.setMinZoom(map.getZoom());          // cannot zoom out past the whole area
map.setMaxBounds(areaBounds.pad(0.05)); // cannot pan away from the area

// OpenStreetMap blocks tile requests that arrive without a Referer header (HTTP 403).
// Pages opened from disk (file://) never send one, so for that case only we fall back
// to CARTO's OSM-based tiles. When served over http(s), the real OSM tiles are used.
const OSM_ATTR = '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors';
const servedOverHttp = location.protocol === "http:" || location.protocol === "https:";

if (servedOverHttp) {
  L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
    maxZoom: 19,
    referrerPolicy: "strict-origin-when-cross-origin", // send our origin as the Referer
    attribution: OSM_ATTR
  }).addTo(map);
} else {
  L.tileLayer("https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png", {
    maxZoom: 19,
    subdomains: "abcd",
    attribution: OSM_ATTR + ' &copy; <a href="https://carto.com/attributions">CARTO</a>'
  }).addTo(map);
  console.info("Opened from file://: using CARTO tiles. Serve over http for OpenStreetMap tiles.");
}

// Dashed outline so users can see where the service area ends
L.polygon(BOUNDARY, {
  color: "#DC2626", weight: 2, dashArray: "6 6",
  fillColor: "#F59E0B", fillOpacity: 0.06, interactive: false
}).addTo(map);

// ---------- F2: click the map to set the center pin ----------
const statusEl = document.getElementById("status");
let pin = null;

function pinIcon() {
  return L.divIcon({
    className: "pin",
    html: '<span class="pin-dot bounce"></span>',
    iconSize: [28, 28],
    iconAnchor: [14, 28] // tip of the pin sits on the clicked point
  });
}

function showStatus(text, isSet) {
  statusEl.classList.toggle("is-set", isSet);
  statusEl.classList.toggle("is-warn", !isSet && text !== DEFAULT_STATUS);
  statusEl.textContent = text;
}
const DEFAULT_STATUS = "Click the map to drop a pin.";

function setPin(latlng) {
  if (!insideArea(latlng.lat, latlng.lng)) {
    showStatus("That spot is outside the area. Pick a spot between Dufferin St, " +
               "Bayview Ave and Bloor St.", false);
    return;
  }

  if (pin) {
    pin.setLatLng(latlng);
    // restart the bounce animation on the existing marker
    const dot = pin.getElement().querySelector(".pin-dot");
    dot.classList.remove("bounce");
    void dot.offsetWidth;
    dot.classList.add("bounce");
  } else {
    pin = L.marker(latlng, { icon: pinIcon(), keyboard: false }).addTo(map);
  }

  showStatus(`Pin set at ${latlng.lat.toFixed(5)}, ${latlng.lng.toFixed(5)}.`, true);

  // Later features (radius, ranking) can hook in here.
  document.dispatchEvent(new CustomEvent("pinchange", { detail: latlng }));
}

map.on("click", e => setPin(e.latlng));

// ---------- Food spots: read from the database (via /api/locations) and draw as pins ----------
const spotLayer = L.layerGroup().addTo(map);
const spotsStatusEl = document.getElementById("spots-status");

// Small helper: build an element with text (textContent, so data can never inject HTML)
function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined && text !== null) node.textContent = text;
  return node;
}

// Pill-shaped marker showing the price level. Visited spots get a check mark
// (not color alone) so the difference is clear to everyone.
function spotIcon(spot) {
  const mark = spot.visited ? "✓ " : "";
  const pin = el("span", "spot-pin" + (spot.visited ? " is-visited" : ""), mark + spot.priceLevel);
  const wrap = document.createElement("div");
  wrap.appendChild(pin);
  return L.divIcon({
    className: "spot",
    html: wrap.innerHTML,
    iconSize: [48, 26],
    iconAnchor: [24, 13],
    popupAnchor: [0, -14]
  });
}

// Popup content for one spot
function spotPopup(spot) {
  const box = el("div", "spot-popup");

  // Only allow images from our own images/ folder
  const img = spot.dishImage;
  if (img && /^images\/[\w\-./]+$/.test(img) && !img.includes("..")) {
    const pic = el("img", "spot-img");
    pic.alt = spot.signatureDish ? `Signature dish: ${spot.signatureDish}` : "";
    pic.loading = "lazy";
    pic.addEventListener("error", () => pic.remove()); // hide if the file is missing
    pic.src = img;
    box.appendChild(pic);
  }

  box.appendChild(el("h3", "spot-name", spot.name));
  box.appendChild(el("p", "spot-meta",
    [spot.cuisine, spot.priceLevel, spot.neighbourhood].filter(Boolean).join(" · ")));
  if (spot.signatureDish) {
    const dish = el("p", "spot-dish");
    dish.appendChild(el("strong", null, "Signature dish: "));
    dish.appendChild(document.createTextNode(spot.signatureDish));
    box.appendChild(dish);
  }
  if (spot.rating !== null && spot.rating !== undefined) {
    box.appendChild(el("p", "spot-meta", `★ ${spot.rating}`));
  }
  box.appendChild(el("p", "spot-visit",
    spot.visited ? `Visited${spot.visitedOn ? " on " + spot.visitedOn : ""}` : "Not visited yet"));

  // Only link out to https URLs
  if (typeof spot.mapsUrl === "string" && spot.mapsUrl.startsWith("https://")) {
    const a = el("a", "spot-link", "Open in Google Maps");
    a.href = spot.mapsUrl;
    a.target = "_blank";
    a.rel = "noopener noreferrer";
    box.appendChild(a);
  }
  return box;
}

function addSpotMarker(spot) {
  // Skip bad rows rather than breaking the whole map
  if (!Number.isFinite(spot.lat) || !Number.isFinite(spot.lng)) return;
  L.marker([spot.lat, spot.lng], {
    icon: spotIcon(spot),
    title: `${spot.name} (${spot.cuisine}, ${spot.priceLevel})`,
    alt: spot.name
  }).bindPopup(spotPopup(spot), { minWidth: 200, maxWidth: 260 }).addTo(spotLayer);
}

// Fetch all locations from the container's database and put them on the map
async function loadLocations() {
  try {
    const res = await fetch("/api/locations");
    if (!res.ok) throw new Error(`Server returned ${res.status}`);
    const { locations } = await res.json();

    spotLayer.clearLayers();
    locations.forEach(addSpotMarker);

    const visited = locations.filter(s => s.visited).length;
    spotsStatusEl.textContent =
      `${locations.length} spots on the map (${visited} visited). Click a pin for details.`;
  } catch (err) {
    console.error("Could not load locations:", err);
    spotsStatusEl.textContent = "Sorry, the food spots could not be loaded.";
  }
}

loadLocations();

// ---------- Config from the container's environment variables (/api/config) ----------
// Shows the banner text and the image version in the footer. If the endpoint is
// unreachable, the page simply keeps working without them.
async function loadConfig() {
  try {
    const res = await fetch("/api/config", { cache: "no-store" });
    if (!res.ok) throw new Error(`Server returned ${res.status}`);
    const cfg = await res.json();
    const parts = [];
    if (cfg.bannerText) parts.push(cfg.bannerText);
    parts.push(`Version: ${cfg.version}`);
    document.getElementById("footer-text").textContent = parts.join(" | ");
  } catch (err) {
    console.warn("Could not load config:", err);
  }
}

loadConfig();
~~~~

---

## `deploy/config.env`

~~~~bash
# BiteRadius deployment settings. Edit these, then run the scripts in order.

AWS_REGION="ca-central-1"            # must be a region where ECS Express Mode is available
APP_NAME="biteradius"                # used for the ECR repo, service name and IAM role names
GITHUB_REPO="your-github-user/biteradius"   # owner/repo, used to lock the OIDC role to this repo

# Cost alert (04-setup-budget.sh)
ALERT_EMAIL="you@example.com"
BUDGET_USD="10"

# Task sizing. Leave blank to use the Express Mode defaults (1 vCPU / 2 GB).
# Smaller values lower the cost, e.g. TASK_CPU=0.5 and TASK_MEMORY=1
# (if AWS rejects the values, clear them to use the defaults).
TASK_CPU=""
TASK_MEMORY=""
MIN_TASKS="1"
MAX_TASKS="2"                        # low cap keeps a runaway scale-out from costing money

# App settings (become container environment variables)
WALK_M_PER_MIN="80"
DETOUR_FACTOR="1.3"
BANNER_TEXT="Welcome to BiteRadius"
~~~~

---

## `deploy/lib.sh`

~~~~bash
#!/usr/bin/env bash
# Shared helpers, sourced by the other scripts. Not meant to be run directly.
# shellcheck disable=SC2034  # variables here are used by the scripts that source this file
set -euo pipefail

DEPLOY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$DEPLOY_DIR/.." && pwd)"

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
EXEC_ROLE_ARN="arn:aws:iam::$ACCOUNT_ID:role/$EXEC_ROLE_NAME"
INFRA_ROLE_ARN="arn:aws:iam::$ACCOUNT_ID:role/$INFRA_ROLE_NAME"
GH_ROLE_ARN="arn:aws:iam::$ACCOUNT_ID:role/$GH_ROLE_NAME"

SERVICE_ARN_FILE="$DEPLOY_DIR/.service-arn"
EXPECTED_SERVICE_ARN="arn:aws:ecs:$AWS_REGION:$ACCOUNT_ID:service/default/$APP_NAME"

# The service ARN comes from $ECS_SERVICE_ARN, or the file written by 03-create-service.sh,
# or (since the service name is fixed) the expected ARN.
service_arn() {
  if [[ -n "${ECS_SERVICE_ARN:-}" ]]; then echo "$ECS_SERVICE_ARN"
  elif [[ -s "$SERVICE_ARN_FILE" ]]; then cat "$SERVICE_ARN_FILE"
  else echo "$EXPECTED_SERVICE_ARN"
  fi
}

# Environment variables for the container, as a JSON array (values passed through jq, so quotes are safe)
env_json() {
  jq -cn \
    --arg walk "$WALK_M_PER_MIN" --arg detour "$DETOUR_FACTOR" --arg banner "$BANNER_TEXT" \
    '[{name:"WALK_M_PER_MIN",value:$walk},{name:"DETOUR_FACTOR",value:$detour},{name:"BANNER_TEXT",value:$banner}]'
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
      -e "s|__APP_NAME__|$APP_NAME|g" -e "s|__GITHUB_REPO__|$GITHUB_REPO|g" \
      -e "s|__EXEC_ROLE_ARN__|$EXEC_ROLE_ARN|g" -e "s|__INFRA_ROLE_ARN__|$INFRA_ROLE_ARN|g" "$1"
}

role_exists() { aws iam get-role --role-name "$1" >/dev/null 2>&1; }
~~~~

---

## `deploy/01-setup-ecr.sh`

~~~~bash
#!/usr/bin/env bash
# Creates the private ECR repository (scan on push, keep the last 10 images). Safe to re-run.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if aws ecr describe-repositories --repository-names "$APP_NAME" >/dev/null 2>&1; then
  log "ECR repository '$APP_NAME' already exists"
else
  log "Creating private ECR repository '$APP_NAME' in $AWS_REGION"
  aws ecr create-repository --repository-name "$APP_NAME" \
    --image-scanning-configuration scanOnPush=true --image-tag-mutability MUTABLE >/dev/null
fi

log "Applying lifecycle rule (keep last 10 images)"
aws ecr put-lifecycle-policy --repository-name "$APP_NAME" \
  --lifecycle-policy-text "file://$DEPLOY_DIR/policies/ecr-lifecycle.json" >/dev/null

echo "Repository URI: $REPO_URI"
~~~~

---

## `deploy/02-setup-iam.sh`

~~~~bash
#!/usr/bin/env bash
# Creates the two roles Express Mode needs, the GitHub OIDC provider, and the GitHub deploy role.
# Safe to re-run.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[[ "$GITHUB_REPO" != "your-github-user/biteradius" ]] || fail "Set GITHUB_REPO in deploy/config.env first"

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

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
~~~~

---

## `deploy/03-create-service.sh`

~~~~bash
#!/usr/bin/env bash
# Creates the ECS Express Mode service (Fargate + HTTPS load balancer + auto scaling).
# Requires an image already in ECR: run deploy/push-image.sh first.
# Usage: deploy/03-create-service.sh [image-tag]     (default: latest)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

TAG="${1:-latest}"
aws ecr describe-images --repository-name "$APP_NAME" --image-ids imageTag="$TAG" >/dev/null 2>&1 \
  || fail "No image tagged '$TAG' in ECR. Run deploy/push-image.sh first."

PRIMARY="$(jq -cn --arg image "$REPO_URI:$TAG" --argjson env "$(env_json)" \
  '{image:$image, containerPort:8080, environment:$env}')"
SCALING="$(jq -cn --argjson min "$MIN_TASKS" --argjson max "$MAX_TASKS" '{minTaskCount:$min, maxTaskCount:$max}')"

EXTRA=()
[[ -n "${TASK_CPU:-}" ]]    && EXTRA+=(--cpu "$TASK_CPU")
[[ -n "${TASK_MEMORY:-}" ]] && EXTRA+=(--memory "$TASK_MEMORY")

log "Creating Express Mode service '$APP_NAME'"
OUT=""
for attempt in 1 2 3 4; do
  if OUT="$(aws ecs create-express-gateway-service \
        --service-name "$APP_NAME" \
        --execution-role-arn "$EXEC_ROLE_ARN" \
        --infrastructure-role-arn "$INFRA_ROLE_ARN" \
        --primary-container "$PRIMARY" \
        --health-check-path /healthz \
        --scaling-target "$SCALING" \
        "${EXTRA[@]}" --output json 2>&1)"; then
    break
  fi
  if echo "$OUT" | grep -qi "assume"; then
    echo "IAM roles are still propagating; retrying in 20s (attempt $attempt of 4)..."
    sleep 20
  else
    echo "$OUT" >&2; fail "Service creation failed"
  fi
  [[ $attempt -lt 4 ]] || { echo "$OUT" >&2; fail "Service creation failed"; }
done

ARN="$(echo "$OUT" | jq -r '.service.serviceArn')"
[[ -n "$ARN" && "$ARN" != "null" ]] || { echo "$OUT"; fail "Could not read the service ARN from the response"; }
echo "$ARN" > "$SERVICE_ARN_FILE"
echo "Service ARN: $ARN"

log "Waiting for the service to become stable (a few minutes)"
aws ecs wait services-stable --cluster default --services "$APP_NAME" || \
  echo "Still not stable after the waiter timeout; check: deploy/status.sh"

echo
echo "Service URL: $(service_url_text "$ARN")"
echo "GitHub secret ECS_SERVICE_ARN = $ARN"
~~~~

---

## `deploy/04-setup-budget.sh`

~~~~bash
#!/usr/bin/env bash
# Creates a monthly AWS Budget with an email alert at 80% of the limit. Safe to re-run.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[[ "$ALERT_EMAIL" != "you@example.com" ]] || fail "Set ALERT_EMAIL in deploy/config.env first"
NAME="$APP_NAME-monthly"

if aws budgets describe-budget --region us-east-1 --account-id "$ACCOUNT_ID" --budget-name "$NAME" >/dev/null 2>&1; then
  log "Budget '$NAME' already exists"; exit 0
fi

BUDGET="$(jq -cn --arg name "$NAME" --arg amt "$BUDGET_USD" \
  '{BudgetName:$name, BudgetLimit:{Amount:$amt, Unit:"USD"}, TimeUnit:"MONTHLY", BudgetType:"COST"}')"
NOTIFY="$(jq -cn --arg email "$ALERT_EMAIL" '[{
  Notification:{NotificationType:"ACTUAL", ComparisonOperator:"GREATER_THAN", Threshold:80, ThresholdType:"PERCENTAGE"},
  Subscribers:[{SubscriptionType:"EMAIL", Address:$email}]}]')"

log "Creating budget '$NAME' ($BUDGET_USD USD/month, alert to $ALERT_EMAIL at 80%)"
aws budgets create-budget --region us-east-1 --account-id "$ACCOUNT_ID" \
  --budget "$BUDGET" --notifications-with-subscribers "$NOTIFY"
~~~~

---

## `deploy/push-image.sh`

~~~~bash
#!/usr/bin/env bash
# Builds the image locally and pushes it to ECR as :<tag> and :latest.
# Usage: deploy/push-image.sh [tag]     (default tag: current git commit SHA, else a timestamp)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need docker

TAG="${1:-$(git -C "$ROOT_DIR" rev-parse HEAD 2>/dev/null || date +%Y%m%d%H%M%S)}"

log "Logging in to ECR"
aws ecr get-login-password | docker login --username AWS --password-stdin "$REGISTRY"

log "Building $REPO_URI:$TAG (linux/amd64, which is what Express Mode runs by default)"
docker build --platform linux/amd64 --build-arg IMAGE_TAG="$TAG" \
  -t "$REPO_URI:$TAG" -t "$REPO_URI:latest" "$ROOT_DIR"

log "Pushing"
docker push "$REPO_URI:$TAG"
docker push "$REPO_URI:latest"

echo "$TAG" > "$DEPLOY_DIR/.last-tag"
echo "Pushed $REPO_URI:$TAG"
~~~~

---

## `deploy/deploy.sh`

~~~~bash
#!/usr/bin/env bash
# Manual deploy (same thing the GitHub Actions workflow does): build, push, point the service at the new image.
# Usage: deploy/deploy.sh [tag]
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

TAG="${1:-$(git -C "$ROOT_DIR" rev-parse HEAD 2>/dev/null || date +%Y%m%d%H%M%S)}"
bash "$DEPLOY_DIR/push-image.sh" "$TAG"

log "Updating the service to $TAG"
aws ecs update-express-gateway-service --service-arn "$(service_arn)" \
  --primary-container "$(jq -cn --arg image "$REPO_URI:$TAG" '{image:$image}')" >/dev/null

echo "Deployment started. Express Mode uses a canary rollout: expect about 6 to 8 minutes until 100% of traffic is on the new version."
echo "Watch it with: deploy/status.sh"
~~~~

---

## `deploy/set-config.sh`

~~~~bash
#!/usr/bin/env bash
# Changes container environment variables on the running service (the live "config update" demo).
# Usage: deploy/set-config.sh BANNER_TEXT="Hello class" [DETOUR_FACTOR=1.5] [WALK_M_PER_MIN=90]
# Variables you do not pass keep the values from deploy/config.env, and the complete set is sent.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[[ $# -gt 0 ]] || fail 'Usage: set-config.sh BANNER_TEXT="Hello" [DETOUR_FACTOR=1.5] [WALK_M_PER_MIN=90]'
for kv in "$@"; do
  key="${kv%%=*}"; val="${kv#*=}"
  case "$key" in
    BANNER_TEXT|DETOUR_FACTOR|WALK_M_PER_MIN) printf -v "$key" '%s' "$val" ;;
    *) fail "Unknown setting '$key' (allowed: BANNER_TEXT, DETOUR_FACTOR, WALK_M_PER_MIN)" ;;
  esac
done

ARN="$(service_arn)"
# Keep the image the service is running now; fall back to :latest if it can't be read.
CURRENT_IMAGE="$(aws ecs describe-express-gateway-service --service-arn "$ARN" --output json \
  | jq -r '[.. | objects | .image? // empty | strings | select(test("amazonaws\\.com"))] | .[0] // empty')"
CURRENT_IMAGE="${CURRENT_IMAGE:-$REPO_URI:latest}"

log "Updating config (image stays $CURRENT_IMAGE)"
aws ecs update-express-gateway-service --service-arn "$ARN" \
  --primary-container "$(jq -cn --arg image "$CURRENT_IMAGE" --argjson env "$(env_json)" '{image:$image, environment:$env}')" >/dev/null

echo "Update started. Expect about 6 to 8 minutes for the canary rollout to reach 100% of traffic."
~~~~

---

## `deploy/rollback.sh`

~~~~bash
#!/usr/bin/env bash
# Rolls back by pointing the service at an older image tag (a commit SHA).
# Usage: deploy/rollback.sh <tag>      (run without arguments to list recent tags)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if [[ $# -eq 0 ]]; then
  echo "Recent images (oldest first):"
  aws ecr describe-images --repository-name "$APP_NAME" \
    --query 'sort_by(imageDetails,&imagePushedAt)[-10:].{pushed:imagePushedAt,tags:imageTags}' --output table
  fail "Pass a tag to roll back to, e.g. deploy/rollback.sh 3f2a9c1..."
fi

TAG="$1"
aws ecr describe-images --repository-name "$APP_NAME" --image-ids imageTag="$TAG" >/dev/null 2>&1 \
  || fail "No image tagged '$TAG' in ECR"

log "Rolling back to $TAG"
aws ecs update-express-gateway-service --service-arn "$(service_arn)" \
  --primary-container "$(jq -cn --arg image "$REPO_URI:$TAG" '{image:$image}')" >/dev/null
echo "Rollback started (canary rollout, about 6 to 8 minutes)."
~~~~

---

## `deploy/status.sh`

~~~~bash
#!/usr/bin/env bash
# Shows the public URL, service details and recent ECR images.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

ARN="$(service_arn)"
echo "Service ARN: $ARN"
echo "Public URL:  $(service_url_text "$ARN")"

log "Service details"
aws ecs describe-express-gateway-service --service-arn "$ARN" --output json | jq .

log "Recent images in ECR"
aws ecr describe-images --repository-name "$APP_NAME" \
  --query 'sort_by(imageDetails,&imagePushedAt)[-5:].{pushed:imagePushedAt,tags:imageTags,scan:imageScanStatus.status}' --output table
~~~~

---

## `deploy/teardown.sh`

~~~~bash
#!/usr/bin/env bash
# Deletes the Express Mode service (and with it the load balancer, which is what costs money).
# Usage: deploy/teardown.sh          -> delete the service only
#        deploy/teardown.sh --all    -> also delete the ECR repo, the roles created by these scripts, and the budget
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

ALL=false; [[ "${1:-}" == "--all" ]] && ALL=true
ARN="$(service_arn)"

echo "This will delete the service: $ARN"
$ALL && echo "and ALSO the ECR repository '$APP_NAME' (all images), the IAM roles $EXEC_ROLE_NAME, $INFRA_ROLE_NAME, $GH_ROLE_NAME, and the budget."
read -r -p "Type 'delete' to continue: " ANSWER
[[ "$ANSWER" == "delete" ]] || fail "Cancelled"

log "Deleting the Express Mode service"
aws ecs delete-express-gateway-service --service-arn "$ARN" >/dev/null || echo "(service not found or already deleted)"
rm -f "$SERVICE_ARN_FILE"

if $ALL; then
  log "Deleting the ECR repository"
  aws ecr delete-repository --repository-name "$APP_NAME" --force >/dev/null 2>&1 || echo "(repository not found)"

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
~~~~

---

## `deploy/policies/github-deploy-policy.json`

~~~~json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "EcrLogin",
      "Effect": "Allow",
      "Action": "ecr:GetAuthorizationToken",
      "Resource": "*"
    },
    {
      "Sid": "EcrPushToOurRepoOnly",
      "Effect": "Allow",
      "Action": [
        "ecr:BatchCheckLayerAvailability",
        "ecr:BatchGetImage",
        "ecr:GetDownloadUrlForLayer",
        "ecr:InitiateLayerUpload",
        "ecr:UploadLayerPart",
        "ecr:CompleteLayerUpload",
        "ecr:PutImage"
      ],
      "Resource": "arn:aws:ecr:__REGION__:__ACCOUNT_ID__:repository/__APP_NAME__"
    },
    {
      "Sid": "UpdateOurExpressServiceOnly",
      "Effect": "Allow",
      "Action": [
        "ecs:UpdateExpressGatewayService",
        "ecs:DescribeExpressGatewayService",
        "ecs:DescribeServices",
        "ecs:UpdateService"
      ],
      "Resource": "arn:aws:ecs:__REGION__:__ACCOUNT_ID__:service/default/__APP_NAME__"
    },
    {
      "Sid": "TaskDefinitionsForNewImageRevisions",
      "Effect": "Allow",
      "Action": [
        "ecs:RegisterTaskDefinition",
        "ecs:DescribeTaskDefinition"
      ],
      "Resource": "*"
    },
    {
      "Sid": "PassOnlyTheTwoServiceRoles",
      "Effect": "Allow",
      "Action": "iam:PassRole",
      "Resource": ["__EXEC_ROLE_ARN__", "__INFRA_ROLE_ARN__"],
      "Condition": {
        "StringEquals": { "iam:PassedToService": ["ecs.amazonaws.com", "ecs-tasks.amazonaws.com"] }
      }
    }
  ]
}
~~~~

---

## `deploy/policies/trust-github-oidc.json`

~~~~json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "Federated": "arn:aws:iam::__ACCOUNT_ID__:oidc-provider/token.actions.githubusercontent.com" },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": { "token.actions.githubusercontent.com:aud": "sts.amazonaws.com" },
      "StringLike":   { "token.actions.githubusercontent.com:sub": "repo:__GITHUB_REPO__:ref:refs/heads/main" }
    }
  }]
}
~~~~
