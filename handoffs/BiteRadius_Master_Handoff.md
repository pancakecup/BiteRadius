# BiteRadius: Master Handoff

Course: Humber Polytechnic NEST 206 Cloud Infrastructure, Project 6 (Containerized Web Application Service)
Last consolidated: November 30, 2026
Last checked against the code: November 30, 2026, in the local-only folder `biteradius-local` (sections 3, 6, 7, 10, 11 and 13 updated to match)

This file consolidates and replaces `BiteRadius_Project_Context.md`, `BiteRadius_Function_Handoff.md` and `BiteRadius_Progress_Handoff.md` as the starting point for a new conversation. Those files still hold the full source code (see section 11 for which file is authoritative for what).

---

## 1. What BiteRadius is

A Toronto food finder. A Leaflet map (OpenStreetMap tiles) shows food spots stored in a SQL database. The user drops a pin on the map; the end goal is to pick a walking time or distance radius and see every spot within it, closest first.

Service area (hard boundary, enforced in the UI and the database): Dufferin St (west), Bloor St (north), Bayview Ave (east), the waterfront (south).

The project is packaged as a Docker container, stored in a private Amazon ECR repository, and run on Amazon ECS Express Mode (Fargate), deployed by GitHub Actions. This satisfies the NEST 206 Project 6 requirements (Docker image, private ECR, managed container service, live config update demo).

---

## 2. Key decisions

| Area | Decision |
|---|---|
| Hosting | Docker image in private ECR, run on **ECS Express Mode** (Fargate + HTTPS Application Load Balancer + auto scaling). AWS App Runner closed to new customers on April 30, 2026, so it is not used. Confirm with the instructor that Express Mode is acceptable (the outline allows ECS Fargate). |
| CI/CD | GitHub Actions with OIDC (no stored AWS keys). Push to `main` validates the SQL, builds the image, pushes `:<commit SHA>` and `:latest` to ECR, then updates the service to the SHA image. |
| Database | SQLite built from `server/data/biteradius.sql` at image build time, using Node's built-in `node:sqlite` (Node 22.13+, no native modules). Opened read-only at runtime. Currently 5 fictional TEST locations. |
| Back end | Node 22 + Express |
| Front end | Plain HTML/CSS/JS, Leaflet 1.9.4 (from unpkg with SRI hashes), Google Fonts (Inter, Poppins) |
| Live config demo | `BANNER_TEXT`, `DETOUR_FACTOR`, `WALK_M_PER_MIN` are container environment variables changed with `deploy/set-config.sh` |
| Rollouts | Canary: allow about 6 to 8 minutes from push to 100% traffic |
| Image tags | Immutable commit SHAs, plus a moving `latest` |

---

## 3. Project structure (repository)

```
biteradius/
├── Dockerfile                      multi-stage, non-root, HEALTHCHECK, builds the database
├── docker-compose.yml              local run: docker compose up --build
├── .dockerignore
├── README.md
├── .github/workflows/deploy.yml    push to main -> build, push to ECR, deploy
├── server/
│   ├── server.js                   Express: /healthz, /api/config, /api/locations, static site, 404
│   ├── build-db.js                 builds the SQLite file from the .sql (used by Docker, CI, local dev)
│   ├── check-node.js               exits with a message if Node has no node:sqlite
│   ├── package.json (+ package-lock.json)
│   └── data/biteradius.sql         schema + 5 TEST locations (edit to add real spots)
├── site/
│   ├── index.html                  page shell (header, map, side panel, footer)
│   ├── 404.html
│   ├── css/styles.css
│   ├── js/boundary.js              service-area polygon + point-in-polygon test (insideArea)
│   ├── js/app.js                   all front-end logic
│   └── images/dishes/              generated placeholder dish photos (binary, replace with real ones)
└── deploy/
    ├── config.env                  all deployment settings (edit first)
    ├── lib.sh                      shared helpers sourced by the other scripts
    ├── 01-setup-ecr.sh             private ECR repo (scan on push, keep last 10 images)
    ├── 02-setup-iam.sh             task execution role, Express infra role, GitHub OIDC provider + deploy role
    ├── 03-create-service.sh        creates the Express Mode service, prints the HTTPS URL
    ├── 04-setup-budget.sh          monthly AWS Budget with email alert at 80%
    ├── push-image.sh               build locally (linux/amd64) and push to ECR
    ├── deploy.sh                   manual deploy (same as CI)
    ├── set-config.sh               change environment variables live
    ├── rollback.sh                 point the service at an older SHA
    ├── status.sh                   show URL, service details, recent images
    ├── teardown.sh                 delete the service (add --all for ECR, roles, budget)
    └── policies/
        ├── github-deploy-policy.json   least-privilege policy for the GitHub role
        ├── trust-github-oidc.json      trust locked to repo:<GITHUB_REPO>:ref:refs/heads/main
        ├── trust-ecs-tasks.json        (referenced by 02-setup-iam.sh)
        ├── trust-ecs-infra.json        (referenced by 02-setup-iam.sh)
        └── ecr-lifecycle.json          (referenced by 01-setup-ecr.sh)
```

**Check this:** the last three policy files are referenced by the scripts but were not in the file index or included in the project files provided. Confirm they exist in the repo before running steps 01 and 02. If missing, they need to be recreated (ECS tasks trust, ECS infrastructure trust, and a lifecycle rule that keeps the last 10 images).

**Local-only copy:** the `biteradius-local` folder has everything above except `deploy/`, `.github/` and `docs/`, which live only in the full `biteradius.zip` package. It adds `start.sh`/`start.bat` and `start-docker.sh`/`start-docker.bat` launchers. Do the policy-file check and every AWS step in the full package.

---

## 4. Architecture

### 4.1 Local

```
Browser  ->  http://localhost:8080
              |
              +-- Node/Express (server/server.js)
                    |-- serves site/ (static)
                    |-- /healthz, /api/config, /api/locations
                    +-- SQLite file (built from biteradius.sql on first start, read-only)

Two ways to run:
  A) cd server && npm install && npm start       (Node 22.13+)
  B) docker compose up --build
```

### 4.2 Deployed in AWS

```
Developer laptop
  |  git push main
  v
GitHub repository
  |  GitHub Actions workflow (deploy.yml)
  |    1. npm ci + node build-db.js        (validates the SQL; a broken file fails the build)
  |    2. OIDC -> assume biteradius-github-deploy-role (no stored keys)
  |    3. docker build  (--build-arg IMAGE_TAG=<sha>)
  |    4. docker push :<sha> and :latest
  |    5. aws ecs update-express-gateway-service --primary-container image=<sha>
  v
Amazon ECR (private repo "biteradius", scan on push, keep last 10 images)
  |  image pulled via task execution role
  v
Amazon ECS Express Mode (cluster "default", service "biteradius")
  |-- Fargate tasks (min 1, max 2), container port 8080, health check /healthz
  |-- HTTPS Application Load Balancer (created and managed by Express Mode)
  |-- Auto scaling, CloudWatch logs, canary rollout with rollback alarm
  v
Users  ->  https://<generated-host>.ecs.<region>.on.aws/

Also: AWS Budget (monthly USD cap, email alert at 80%)
Region: ca-central-1 (must support Express Mode)
```

IAM roles created by `02-setup-iam.sh`:
- `biteradius-task-execution-role` (AmazonECSTaskExecutionRolePolicy: pull from ECR, write logs)
- `biteradius-express-infra-role` (AmazonECSInfrastructureRoleforExpressGatewayServices: lets Express Mode build the load balancer, etc.)
- `biteradius-github-deploy-role` (OIDC only, trusted by this repo's `main` branch; can push to this ECR repo, update this one service, register task definitions, and pass only the two service roles)
- Plus the account-level GitHub OIDC identity provider

### 4.3 Dockerfile summary

- Stage 1 (`node:22-alpine`): `npm ci --omit=dev`, copy `build-db.js` and the SQL, run `node build-db.js` to produce `data/biteradius.db`.
- Stage 2 (`node:22-alpine`): copy `node_modules`, the built `.db`, `server.js`, `build-db.js` and `site/`. Sets `NODE_ENV=production`, `PORT=8080`, `IMAGE_TAG` (build arg). Runs as non-root `node`. `HEALTHCHECK` calls `/healthz`. Starts with `node --disable-warning=ExperimentalWarning server.js`.

---

## 5. Web service API (back end)

| Endpoint | Purpose | Notes |
|---|---|---|
| `GET /healthz` | Returns `ok` | Used by the Docker HEALTHCHECK and the load balancer |
| `GET /api/config` | `{ walkMetersPerMin, detourFactor, bannerText, version }` from environment variables | `Cache-Control: no-store`. `version` is the first 7 characters when `IMAGE_TAG` is a 40-character SHA |
| `GET /api/locations` | `{ count, locations: [...] }` read from view `v_locations` | Each spot: id, name, cuisine, lat, lng, address, neighbourhood, priceLevel, visited, visitedOn, signatureDish, dishImage, rating, mapsUrl. `Cache-Control: no-cache` |
| static files | Serves `site/` | HTML, JSON, JS and CSS use `no-cache` (after the cache change in section 7); other assets `max-age=3600` |
| 404 | Serves `site/404.html` | |

Environment variables (container): `PORT` (8080), `IMAGE_TAG`, `WALK_M_PER_MIN` (80), `DETOUR_FACTOR` (1.3), `BANNER_TEXT`, `DB_PATH` (optional override).

### Database

Tables: `cuisines` (lookup, 16 allowed values) and `locations` (one row per food spot). View `v_locations` joins cuisine names. Constraints: coordinates must fall inside the service-area bounding box (lat 43.6375 to 43.6735, lng -79.4358 to -79.3590); `price_level` is `$`, `$$` or `$$$`; `visited` is 0 or 1; `visited_on` only allowed if visited; rating 0 to 5 or null; unique on (name, latitude, longitude). The database is read-only at runtime, so `visited` is changed by editing the SQL file and redeploying.

---

## 6. Website functions and status

Requirement IDs come from the original function handoff. Status key: **Done** (built and previously confirmed), **Built, unconfirmed** (code delivered, not yet confirmed in a browser), **Not started**.

### 6.1 Finished functions

| ID | Function | Status |
|---|---|---|
| F1 | Leaflet map of Toronto with OpenStreetMap tiles; restricted to the service area (cannot pan or zoom out past it); dashed outline of the area; OSM attribution visible. Opened from `file://` it falls back to CARTO tiles because OSM blocks requests without a Referer | Done |
| F2 | Click the map to set the centre pin (bounce animation, tip of the pin sits on the click). Clicks outside the area show a warning and place nothing | Done |
| F2+ | Reverse geocoding (Nominatim): status changes from `Pin set at <lat>, <lng>.` to `Pin set near <number> <road>, <neighbourhood>.`. Stale responses dropped via `geocodeSeq`. Falls back to coordinates if the lookup fails | Done (user confirmed) |
| F12 | Container serves the site on port 8080 | Done (not yet tested with real `docker build`) |
| F13 | `GET /healthz` returns `ok` | Done |
| F14 | `GET /api/config` from environment variables; front end uses it | Done. The front end uses `bannerText` and `version` for the footer, and `walkMetersPerMin` and `detourFactor` for F3/F4 |
| F15 | Footer shows `Banner text \| Version: <short SHA>` | Done |
| - | Food spot markers from `/api/locations`: pill pins showing price level ($, $$, $$$); visited spots show a check mark and a different colour (not colour alone) | Done |
| - | Click popup on a spot: dish photo, name, cuisine, price, neighbourhood, signature dish, visited status/date, "Open in Google Maps" link (https only) | Done |
| - | Security hygiene: all database text is inserted with `textContent`; images limited to the `images/` folder and `..` rejected; only https map links. OpenStreetMap and user-mark text also goes through `textContent`; OSM website links are limited to http(s) by `safeUrl` | Done |
| - | No-cache for HTML/JSON/JS/CSS: `server.js` `setHeaders` regex is `/\.(html\|json\|js\|css)$/`; other static files get `max-age=3600` | Done (checked with a local server on November 30, 2026) |
| - | Side panel status text: "N spots on the map (M visited)" | Done |
| - | 404 page | Done |
| - | Accessibility basics: visible focus, `aria-live` status regions, alt text, reduced-motion media query | Done |

### 6.2 Built but unconfirmed (code delivered, awaiting a test)

| Feature | What it does | What to confirm |
|---|---|---|
| "Closest business" line under the pin address | After a pin click, POSTs an Overpass query for named features (amenity, shop, office, craft, tourism) within 60 m and shows `Closest business: <name> (<kind>), about <n> m away.` Tries three public servers in turn with an 8 second timeout each | It previously failed with "Could not look up nearby businesses" in Kensington Market, before the multi-server fallback was added. Open the browser Console and read the `Overpass attempt failed: <endpoint> returned <status>` lines to see whether it is rate limiting (429), a busy server (504), a bad query or a block. The fictional test restaurants are not in OSM, so they will never show here |
| Hover card on food-spot markers | Leaflet tooltip styled like a Google Maps place card: photo, name, cuisine and price, address, signature dish, visit status. Closes when the popup opens. Native `title` removed to avoid a second tooltip | Check it renders (hard refresh after adding the CSS) and check cards near the map edges. Not usable on touch devices (tap opens the popup instead) |
| Business card at the pin | The same Overpass request that feeds the "Closest business" line also opens a popup where the user clicked. It shows the closest named business: name, category and cuisine, address, opening hours, phone, website link, "View on OpenStreetMap" link, up to 3 other names under "Also nearby", and an OSM credit. It shows a spinner while loading, a warning if every server failed, and "No named business found within 60 m" if nothing was found. A late answer only updates the popup if it is still open. Results are cached on a grid of about 11 m (up to 200 entries) | Opens on a click, fills in, and does not reopen itself after the user closes it or opens a food-spot popup |
| F3 Radius selector | "Search radius" in the side panel: Walking time (5/10/15/20/30 min, default 10) or Distance (250 m to 2 km walk, default 1 km). Both modes compare against the walking estimate, so the dashed red circle around the pin is drawn at walking limit / detour factor. `walkMetersPerMin` and `detourFactor` are now kept from `/api/config` (defaults 80 and 1.3). Updates on `pinchange`, on a radius change, and when spots or config load | Circle appears and resizes; switching modes resets to that mode's default; clicks inside the circle still move the pin |
| F4 Distance to every spot | `refreshRadius` gives every spot `dist = { straightM, walkM, walkMin }` (walkM = haversine x detour). The hover card and popup show "About N min walk (X m) from your pin" (content is now built each time it opens). The panel line `#radius-status` shows "N of M spots within a 10 min walk. Closest: ..." or, when none, the nearest spot outside the radius. `spotsInRadius()` returns in-range spots closest first, ready for F5 | Distances look sensible against Google Maps walking times; text updates after moving the pin |
| Results list (replaces F5) | Under "Food spots" in the side panel, every spot inside the radius gets its own card, closest first (not a top N). Before a pin is dropped, all spots are listed A to Z without distances. A card shows: a tag (who added it), walking time and distance, name, cuisine, price tier with a word ($ Budget, $$ Moderate, $$$ Upscale), address and neighbourhood, signature dish, dish photo, visit status, notes, a "Show on map" button (opens the spot's popup) and a Google Maps link. With nothing in range it shows "No spots in this radius. Try a bigger one." (covers F11). **Tags:** `Curated` (BiteRadius team), `Community` (submitted by users), `Your spot` (this browser's marks). This needed a new `source` column (`'curated'` default or `'community'`, with a `CHECK`) in `biteradius.sql`, added to `v_locations`; `/api/locations` now also returns `source` and `notes`. Community spots have red map pins. Copy SQL now writes `source = 'community'`. One fictional community row was added (Test Dumpling Bar). Checked with headless Edge on November 30, 2026: the cards, the counts at 5 min, 10 min and 2 km, and "Show on map" all worked | Rebuild the database (`npm run build-db` with the server stopped), then check the list on a phone-width screen and add a mark to see the `Your spot` card |
| F7 Map pins follow the results | `updateMapPins` runs from `refreshRadius`. With a pin set, each spot inside the radius shows its list number on its map pin (`1 · $$`, `2 · ✓ $`, `3 · Mine · $$`), and the result card shows the same number in a badge. Your own marks are numbered in the same sequence. Spots outside the radius but within the **next larger radius option** (for example 15 min when 10 min is selected) are translucent and unnumbered. All other pins are hidden. With the largest option selected, nothing is translucent. Before a pin is dropped, every pin shows unnumbered, as before. Numbered pins sit above translucent ones, with #1 on top. Pills are centred by CSS because their width varies. The panel line now says "N food spots (M visited)" instead of "N spots on the map", since not every spot is always on the map. Checked with headless Edge on November 30, 2026 at 10 min, 5 min and 30 min | On a real screen: numbers match the list, translucent pins still open their hover card and popup, and the hover card does not overlap wider numbered pills |
| User marks (fallback when OSM is wrong or empty) | Every lookup card has a "Mark a business here" button (or "Not right? Mark a business here"). The form asks for name, cuisine (same 16 as the database), price level and an optional signature dish; Escape closes it. Marks are saved in the browser's `localStorage` (`biteradius.userMarks.v1`, up to 200, checked against the service area when loaded), drawn as dashed "Mine · $$" pins, and given the street and neighbourhood from reverse geocoding when available. A click within 25 m of a mark shows the mark instead of calling Overpass. Each mark's card has **Copy SQL** (an `INSERT` for `biteradius.sql`; if the clipboard is blocked it shows the SQL in a text box) and **Remove** | Save, refresh (mark stays), Copy SQL, paste the SQL into `biteradius.sql` and rebuild the database, Remove. Marks exist only in that one browser and are never sent to the server |

### 6.3 Functions still to design and build

| ID | Function | Priority | Notes |
|---|---|---|---|
| ~~F5~~ | ~~Show the top N (5 or 10) by rating within the radius~~ | Dropped | Replaced by the results list in 6.2 (all spots in the radius, closest first) |
| ~~F6~~ | ~~Result cards: name, rating, distance, walking time, cuisine, price per person, signature dish~~ | Covered | Covered by the results list in 6.2. Decided November 30, 2026: the price tier ($, $$, $$$) is accepted as "price per person", so no new column. Rating was taken out of scope and moved to F19 |
| ~~F7~~ | ~~Map markers show only the results, numbered by rank~~ | Built | Moved to 6.2 as "F7 Map pins follow the results" |
| F8 | Hover/click a card highlights its marker, and vice versa | Should | |
| ~~F9~~ | ~~Filter by cuisine and price tier~~ | Built | "Filters" in the side panel: one cuisine or all, any mix of price tiers. Applies to the results list, map pins and radius line; not remembered between visits; saving a spot the filters would hide clears them. Checked in headless Chrome |
| ~~F10~~ | ~~"Use my location" button with graceful fallback if denied~~ | Built | Under "Your pin". Outside the area, denied, failed or unavailable shows a warning and map clicks still work. Needs https or localhost. Checked in headless Chrome with simulated positions; not yet on a real device |
| F11 | Empty state ("No spots in this radius, try a bigger one") | Must | |
| F16 | `GET /api/search` returns ranked results; client-side ranking stays as fallback | Could | |
| F17 | Draggable pin and resizable circle with live re-ranking | Could | Debounce geocoding about 500 ms after the drag stops (Nominatim allows about 1 request per second) |
| F18 | "Surprise Me" random pick | Could | |
| F19 | Show ratings on result cards, the hover card and the popup | Could (if time permits) | Removed from the UI on November 30, 2026. The `rating` column, the `CHECK` (0 to 5 or null) and the `rating` field in `/api/locations` were kept, so this needs front-end work only. The old hover card showed the number plus a five-star string (`starString`, deleted). Copy SQL still writes `rating` as `NULL` |

Content still needed: real restaurants and real dish photos. The 5 current rows are fictional test data (Test Ramen House, Test Taqueria, Test Trattoria, Test Pho Palace, Test Bakery) with generated placeholder images. To add real data: edit the `INSERT` at the bottom of `biteradius.sql`, add photos under `site/images/dishes/` using the filenames in the `dish_image` column, and open a pull request.

A third way to add data now exists: mark the business on the map, press **Copy SQL**, paste the `INSERT` into `biteradius.sql`, then add `dish_image`, `rating` and `visited` by hand.

Open decision: keep the Overpass "closest business" feature, or replace it with "closest spot from our own database" (no third party, more reliable, and it overlaps with F4 to F6). User marks were built as the fallback for when Overpass is wrong, empty or down. They work without Overpass, so dropping Overpass would leave marks usable, but the "Mark a business here" button currently appears only inside the Overpass lookup card and would need a new place in the UI.

### 6.4 Non-functional requirements

- Works on current Chrome, Safari, Firefox and Edge, desktop and phone.
- First load under about 2 seconds on a normal connection (no large images).
- Keyboard-usable controls, visible focus, text contrast at least 4.5:1, labels and alt text.
- No API keys or secrets in the repository or the image.
- OpenStreetMap attribution always visible.
- Container runs as a non-root user.
- Image tags are immutable commit SHAs plus a moving `latest`.

---

## 7. Changes that must be in the repo

Checked on November 30, 2026 in `biteradius-local`: all four are applied. Copy the same files into the full `biteradius.zip` repo if it has not had them yet.

| File | Required change | Status |
|---|---|---|
| `site/js/app.js` | Replace with the complete current version in `BiteRadius_Progress_Handoff.md` section 7 | Applied. The local `app.js` (836 lines) also has the business card and user marks (section 6.2), so treat the local copy as the newest |
| `site/index.html` | Add `<p id="nearby" class="area-note" role="status" aria-live="polite"></p>` after the `#status` paragraph | Applied |
| `site/css/styles.css` | Add `#nearby { margin-top: 8px; }` and the hover-card block (`.leaflet-tooltip.spot-tooltip`, `.spot-card-*`) from the progress handoff section 2.5 | Applied. Also has the `.lookup-*` and `.mark-*` styles. A duplicated `.lookup-*` block was removed and `#nearby` was moved beside `.area-note` |
| `server/server.js` | In `express.static` `setHeaders`, change the regex to `/\.(html\|json\|js\|css)$/` | Applied |

---

## 8. Deployment: step by step

Prerequisites: AWS account with admin-level access for one-time setup, AWS CLI v2, `jq`, Docker, git, a GitHub repo. Scripts are bash (macOS, Linux, WSL, Git Bash or AWS CloudShell).

1. Edit `deploy/config.env`: `GITHUB_REPO` (owner/repo), `ALERT_EMAIL`, check `AWS_REGION` (`ca-central-1`). Optional: `TASK_CPU=0.5`, `TASK_MEMORY=1` to cut cost.
2. Log in to AWS, then from the repo root:
   ```bash
   chmod +x deploy/*.sh
   deploy/04-setup-budget.sh     # cost alert first
   deploy/01-setup-ecr.sh        # private ECR repo
   deploy/02-setup-iam.sh        # roles + GitHub OIDC (wait about 1 minute)
   deploy/push-image.sh          # first image, built locally
   deploy/03-create-service.sh   # creates the service, prints the HTTPS URL
   ```
3. Add four GitHub repository secrets: `AWS_ROLE_ARN`, `AWS_REGION`, `ECR_REPOSITORY` (`biteradius`), `ECS_SERVICE_ARN` (printed by step 03).
4. Push to `main`. The pipeline builds, pushes and deploys.

Day-to-day commands: `deploy/status.sh`, `deploy/deploy.sh`, `deploy/set-config.sh BANNER_TEXT="Hello class"`, `deploy/rollback.sh <sha>` (no argument lists recent tags), `deploy/teardown.sh [--all]`.

Cost and cleanup: you pay for Fargate, the Application Load Balancer (usually the largest part), CloudWatch logs and data transfer. `MAX_TASKS=2` caps scale-out. After grading run `deploy/teardown.sh --all`, then confirm in the console that no load balancer remains (EC2 > Load Balancers).

---

## 9. Live demo plan

Express Mode canary rollout: new tasks start, 5% of traffic moves, 3-minute bake, 100% of traffic moves, another 3-minute bake, then old tasks stop. A rollback alarm watches for 4xx/5xx. Plan for 6 to 8 minutes from push to fully live; during the first minutes a refresh may still show the old version.

- Start the deployment before talking about it and present the architecture while it rolls out.
- Code change: the footer version (short SHA) changes. Config change: run `set-config.sh` and the banner text changes.
- Rehearse the full cycle once and keep a screen recording as a backup.

---

## 10. Known risks and troubleshooting

| Symptom | Likely cause and fix |
|---|---|
| `Unable to assume the service linked role` right after step 02 | IAM still propagating. Wait a minute (step 03 retries automatically) |
| GitHub Actions `AccessDeniedException` on an `ecs:` call | Add the named action to `deploy/policies/github-deploy-policy.json`, re-run `02-setup-iam.sh` |
| Task starts then stops with `exec format error` | Image built for ARM (Apple Silicon). Build with `--platform linux/amd64` (`push-image.sh` and CI already do) |
| `create-express-gateway-service` rejects CPU or memory | Clear `TASK_CPU` and `TASK_MEMORY` in `config.env` |
| Banner text disappears after a CI deploy | The CI step updates only the image, not the environment variables. Re-run `set-config.sh BANNER_TEXT="..."`, or change the CI deploy step to send the full environment too |
| Express Mode unavailable in the account or region | Use a standard ECS Fargate service behind an ALB (allowed by the outline) |
| Workflow fails at "Validate the database SQL" | Error in `biteradius.sql`. Run `cd server && npm run build-db` locally |
| Blank map tiles when opened from disk | OSM blocks requests with no Referer. App falls back to CARTO on `file://`; serve over http for OSM tiles |

Other notes:
- **Not yet tested:** `docker build` and every real AWS call. Express Mode is new, so run the whole deploy cycle early, well before the demo. The GitHub IAM policy was written from documented actions and may need extra permissions on the first run.
- Tested in a sandbox earlier (before the latest front-end work): server, endpoints, DB build and validation, front end in jsdom, deploy scripts against a mocked `aws`/`docker`, shellcheck, YAML/JSON syntax. The newest front-end features (reverse geocoding, Overpass, hover card) were written by reading code only and never run in a sandbox.
- Privacy note for the report: each pin click sends the clicked coordinates to two third-party services (Nominatim and Overpass). No keys or user identifiers are sent. Overpass is skipped when the click is within 25 m of a user mark or the result is already cached. User marks stay in the browser's `localStorage` and are never sent anywhere.
- User marks are per browser: clearing site data, a private window or another device will not show them. Copy SQL is the only way to make one permanent.
- Nominatim's public policy allows about 1 request per second, fine for a class demo.
- `site/404.html` uses an absolute `/css/styles.css` path, which is fine because the app is served from the root.
- `docs/function handoff` still says "`latest` tag for App Runner auto-deploy"; that is outdated, since App Runner is no longer used. `latest` is just a convenience tag.
- The course outline lists presentation weeks of August 6 and August 13, 2026. Confirm the current schedule with the instructor.

---

## 11. Which file is authoritative for what

| Content | Where it lives |
|---|---|
| Overall decisions, file index, full source of everything except the latest front end | `BiteRadius_Project_Context.md` |
| Requirement IDs F1 to F18 and non-functional requirements (F19 was added in section 6 of this file only) | `BiteRadius_Function_Handoff.md` (also summarised in section 6 here) |
| Current complete `site/js/app.js`, and the CSS/HTML/server changes in section 7 | `BiteRadius_Progress_Handoff.md` |
| Course rules, grading, deliverables | `NEST206_Cloud_Infrastructure_Sample_Projects_S26.pdf` |

Where the Progress Handoff and Project Context disagree (`app.js`, the `server.js` static header regex), the Progress Handoff is newer. The code in `biteradius-local` is newer than both for the front end (business card and user marks).

The three supporting handoffs and the course PDF are not in `biteradius-local/handoffs/`. Only this master handoff is there.

---

## 12. NEST 206 deliverables and grading

Group of up to 3 students, same section (0NA or 0NB). Project 6 requirements: simple app in a Docker container, private ECR repository, deployed on App Runner or ECS Fargate, live demo showing it running in the cloud and how quickly a configuration update goes live.

Deliverables:
1. **Project report:** architecture diagram, step-by-step configuration log of the AWS services, verified testing screenshots, a dedicated DevOps and Team Collaboration section (workflow, assets, task tracking), and a contribution matrix per team member.
2. **Presentation:** 12 minutes including questions, everyone presents their own contribution, live demo on your own laptop. Treat it like a job interview.

Marking: individual presentation and practical skills 30%; documented organisation and group work (DevOps and collaboration, tool use, task tracking) 20%; project difficulty 15%; what makes it stand out 15%; project report 20%. First week presenters are marked out of 100, second week out of 90.

Stand-out ideas already in the project: OIDC keyless CI/CD, SHA-tagged immutable images with one-command rollback, canary rollout, live config change without rebuilding, least-privilege IAM, non-root container, image scanning, budget alert, and teardown script. Adding the ranking features (F3 to F7) strengthens the app side.

---

## 13. Suggested next steps (in order)

1. The four changes in section 7 are applied locally. Hard refresh and confirm the items in section 6.2 work in a browser: closest-business line, business card at the pin, hover card, and user marks (save, refresh, Copy SQL, Remove). If Overpass still fails, send the Console `Overpass attempt failed` lines, or switch to "closest spot from our own database".
2. Confirm the three policy files named in section 3 exist in the full `biteradius.zip` repo (they are not in the local-only folder by design), and copy the current `site/` and `server/` files into it.
3. Run the full AWS deploy cycle once (section 8), including a push to `main`, a `set-config.sh` change and a rollback. Fix anything AWS reports.
4. Build F3 to F7 (radius, distances, top N, result cards, numbered markers) and F11 (empty state), then F8 to F10.
5. Replace the test data with real restaurants and real dish photos; decide on "price per person" versus price tier.
6. Start the project report: collect architecture diagram, configuration log, and screenshots while deploying; set up the task board and contribution matrix now.
7. Rehearse the 12-minute demo and record a backup video.
