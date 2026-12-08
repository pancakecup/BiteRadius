# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

BiteRadius: a map of central Toronto food spots. An Express server (`server/`) serves a static, no-build frontend (`site/`) plus a small read-only JSON API backed by SQLite. AWS deployment (ECR + ECS Express Mode) is in this repo too: scripts and IAM policies in `deploy/`, GitHub Actions in `.github/workflows/`. **Merging to `main` deploys** (`deploy.yml`); pull requests to `main` run `ci.yml` (database build, tests, image build, container health check).

## Commands

Requires Node.js **22.13+** (uses the built-in `node:sqlite`, so there are no native modules). All npm commands run from `server/`.

- Run: `./start.sh` (Git Bash/macOS/Linux) or `start.bat` (Windows). Installs deps on first run, then starts on http://localhost:8080.
- Run directly: `cd server && npm start`
- Rebuild the database: `cd server && npm run build-db` (or delete `server/data/biteradius.db` and restart; the server rebuilds it if missing)
- Docker: `docker compose up --build` (same image as production; DB is built at image build time)
- Env vars: `PORT`, `BANNER_TEXT`, `WALK_M_PER_MIN`, `DETOUR_FACTOR`, `IMAGE_TAG`, `DB_PATH`, plus for user spots `USER_STORE` (`sqlite` default, or `dynamodb`), `USER_DB_PATH`, `USER_TABLE`, `TRUST_PROXY` (set to `1` behind a load balancer), `ADMIN_PASSWORD` (turns on the admin page), `ECS_SERVICE_ARN` (admin health check)
- **Out of date (December 2026):** `server.js` now reads the team picks from PostgreSQL (`DATABASE_URL`, required; `USER_STORE` defaults to `postgres` and shares that pool), `build-db.js` was deleted, and the SQLite user store is commented out. The SQLite wording in this file predates that; `api.test.js` and `same-place.test.js` fail until they are moved to Postgres. `test/admin.test.js` runs on pg-mem (an in-memory Postgres).

- Tests: `cd server && npm test` (Node's built-in runner, `server/test/`; starts a real server on temporary databases)

There is no linter or frontend build step.

## Architecture

**Data flow:** `server/data/biteradius.sql` is the source of truth (schema + seed rows). `build-db.js` executes it into `biteradius.db`, which `server.js` opens **read-only**. The `.db` file is a build artifact: edit the `.sql`, never the `.db`. The server reads through the `v_locations` view (joins cuisine names) and maps snake_case columns to camelCase in `toSpot`.

**API** (`server/server.js`): `GET /healthz`, `GET /api/config` (env-driven config; a 40-char SHA `IMAGE_TAG` is shortened to 7), `GET /api/locations` (all rows, no filtering), and the user-spot routes below. Everything else is static files from `site/`, then `404.html` (JSON 404 for `/api/*`).

**User-curated spots** (design: `handoffs/BiteRadius_UserLocations_Handoff.md`): stored in a *separate, writable* database behind `server/user-store.js`, which has two adapters with the same async interface: SQLite (`server/data/user-locations.db`, default) and DynamoDB (`USER_STORE=dynamodb`; only tested with a stand-in client, never against DynamoDB). Every row keys off one `ownerId` string. Identity is an anonymous `br_device` HttpOnly cookie, created on the first save; only `"d_" + sha256(token)` is stored. Routes: `GET /api/user-locations?include=mine,others`, `POST /api/user-locations` (JSON only, same-origin, rate-limited, max 50 per owner, max 100 shared spots waiting for approval, private unless `visibility` is `public`, coordinates must pass `insideArea`), `DELETE /api/user-locations/:id` (own rows only), `GET /api/name-suggestions?lat=&lng=` (spots within 75 m from mine, creator, others, in that order). `ownerId` is never sent to the browser. "Same place" rule (`server/same-place.js`): the same Google place ID in `maps_url`, or within 30 m with a shared name word. `test/same-place.test.js` fails CI when `biteradius.sql` has the same place twice (exceptions: a `-- not-a-duplicate: Name A | Name B` line in the .sql), and both user-spot read routes drop an `others` spot that matches a curated one (the owner still sees it in `mine`). A shared spot reaches other users only once `approved` is set, normally from the admin page (below). In Docker the user DB lives in `/app/userdata` (a compose volume); on ECS it must be DynamoDB because Fargate disks are ephemeral (`deploy/05-setup-dynamodb.sh` creates the table and task role; `env_json` in `deploy/lib.sh` holds the container settings, and `update_service` sends all of them plus the task role on every update). `SITE_DIR` resolves to either `server/site` (Docker layout, where files are flattened into `/app`) or `../site` (repo layout), so keep both layouts working when moving files.

**Frontend** (`site/`): plain scripts loaded in order via `<script>` tags, sharing globals (no modules, no bundler). Leaflet 1.9.4 comes from unpkg with SRI hashes.
- `js/boundary.js` defines the service-area polygon `BOUNDARY` and `insideArea()`. It also exports via `module.exports` for Node use.
- The other scripts are split by job and loaded in this order (see `index.html`):
  - `util.js`: shared helpers (`el`, `distanceM`, `safeUrl`, `api`, `copyText`, `onPress`).
  - `map.js`: map setup (restricted to the boundary; uses CARTO tiles when opened via `file://` because OSM rejects requests without a Referer), the three layer groups (`GROUPS`: creator / mine / others), click-to-pin, reverse geocoding (Nominatim), "Use my location".
  - `lookup.js`: the pin lookup card (server name suggestions plus Overpass with endpoint fallback, timeout, cache, and `seq` counters that discard stale responses).
  - `my-spots.js`: user spots (loading, markers, cards, add form, delete).
  - `empty-radius.js`: what the results area shows when nothing is in the radius (`emptyRadiusPlan` is pure and tested in Node).
  - `results.js`: favourites, cuisine and price filters (`matchesFilters`, applied in `refreshRadius` to both the list and the pins), radius, results list, "Surprise me", shared links.
  - `team-spots.js`: creator spots from `/api/locations`.
  - `main.js`: the "Show on map" checkboxes (choices in `localStorage` `biteradius.layers.v1`; the results list follows them), start-up calls, `/api/config`. Keep it last: calls that run at load time belong here.
- **User spots:** saved through `/api/user-locations`. Marks from the older localStorage-only version (`biteradius.userMarks.v1`) are migrated once as private spots by `migrateLegacyMarks`. "Copy SQL" (`markToSql`) on one of your spots still generates an `INSERT` for `biteradius.sql`, which is how a spot joins the creator's picks. It shows only in admin mode (`ADMIN_MODE`: open the site with `?admin=1`, remembered in `localStorage` `biteradius.admin.v1`; `?admin=0` turns it off). This hides UI only; it is not access control.

**Invariants that are duplicated, so change them together:**
- Service-area bounds: the `latitude`/`longitude` `CHECK` constraints in `biteradius.sql` match the extremes of `BOUNDARY` in `boundary.js`.
- Cuisine list: the `cuisines` seed in `biteradius.sql` and the `CUISINES` array in `my-spots.js` (the server validates user spots against the SQL table).
- Price levels `$`, `$$`, `$$$`: the SQL `CHECK`, `PRICE_LEVELS` in `my-spots.js`, and `PRICE_LEVELS` plus the `user_locations` `CHECK` on the server.
- Spot source `curated` / `community`: the SQL `source` `CHECK`, `toSpot` in `server.js`, and `SOURCE_TAGS` (`results.js`) / `markToSql` (`my-spots.js`). User spots add two more kinds, `mine` and `others`, which map to layer groups through `KIND_GROUP` in `map.js`.
- Dish photos: the `dish_image` column holds paths like `images/dishes/<name>.jpg` relative to `site/`.

**Admin page** (design: `handoffs/BiteRadius_AdminPage_Handoff.md`): `server/admin.js` (routes), `server/health.js` (checks), page in `server/admin/` (outside `site/` on purpose, so `express.static` can never serve it). Off unless `ADMIN_PASSWORD` is set: `/admin` and `/api/admin/*` then fall through to the normal 404. HTTP Basic auth (any user name), checked with `timingSafeEqual`; 5 wrong passwords per minute per IP lock that IP out for the minute. Every admin write is also behind `sameOrigin`, because browsers resend Basic credentials cross-site. Routes: `GET /api/admin/queue` (`{ staged, waiting }`, each with `samePlaceAs` when it repeats a team pick, never `ownerId`), `POST /api/admin/spots/:id/accept` and `/unstage`, `DELETE /api/admin/spots/:id` (reject), `POST /api/admin/upload` and `/clear` (return `{ count }`), `GET /api/admin/health` (server, team picks DB, user store, ECS running vs desired tasks via `ecs:DescribeServices`, cached 30 s; "off" when `ECS_SERVICE_ARN` is unset). Spot states, public spots only; the store's admin methods never touch private or live spots:

| State | `staged` | `approved` | Admin section |
|---|---|---|---|
| Waiting for review | false | false | Waiting for review |
| Ready to push | true | false | Ready to push |
| Live | false | true | not shown (take down by hand, README) |

`countPending` (the 100 cap) counts both non-live states. On AWS, `env_json` sends `ADMIN_PASSWORD` (shell, else gitignored `deploy/.admin-password`; the deploy workflow uses the `ADMIN_PASSWORD` GitHub secret, and without it every deploy turns the page off) and `ECS_SERVICE_ARN`.

`.dockerignore` excludes `*.md` and `server/data/*.db` (plus `-wal`/`-shm`), so docs and local DBs, including `user-locations.db`, never reach the image. When adding a server file, add it to the runtime `COPY` line in the `Dockerfile`.

## Agent skills

### Issue tracker

Issues and specs live in GitHub Issues (`pancakecup/BiteRadius`), managed with the `gh` CLI; external PRs are not a triage surface. See `docs/agents/issue-tracker.md`.

### Triage labels

Default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
