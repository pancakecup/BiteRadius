# BiteRadius: Admin Page Handoff (design session)

This file continues `BiteRadius_UserLocations_Handoff.md`. Everything not listed here is unchanged.

**Status (December 4, 2026): design agreed, nothing implemented.** The decisions below came out of a grilling
session (13 questions, all answered). Build from this file; do not re-open settled decisions without asking.

**Update (December 6, 2026): steps 1 to 6 built on branch `feature/admin_page`, not committed, never run on
AWS or RDS, never opened in a browser.** Read section 8 first: it records what changed from this design, what is
left for the user to do, and what was already broken before this work. Sections 1 to 7 are the original design.

---

## 1. The request

An admin page with three sections, top to bottom:

1. **Health checks from AWS:** show that the Docker service (the ECS service) and the databases are running.
2. **Ready to push:** user-generated spots the admin has accepted, with two buttons near the top: **Clear queue** and **Upload**.
3. **Review queue:** every shared user spot waiting for the admin to review it.

---

## 2. Starting point (facts from the code, December 4, 2026)

- A shared spot is stored with `visibility = public` and `approved = 0` (SQLite) or no `approved` attribute (DynamoDB).
  Setting `approved` makes it visible to other users. There is no approval route; the README section
  "Approving shared spots" describes doing it by hand.
- `CLAUDE.md` says "there is no approval route or admin page, by design". `?admin=1` only hides UI; it is not access control.
- Store interface (`server/user-store.js`): `put`, `listMine`, `listOthers`, `countPending`, `remove(ownerId, locationId)`.
  DynamoDB key is `ownerId` + `locationId`.
- Task role policy (`deploy/policies/task-role-policy.json`) allows only `PutItem`, `Query`, `Scan`, `DeleteItem`.
- The ECS service ARN is `arn:aws:ecs:<region>:<account>:service/default/biteradius` (`deploy/lib.sh:46`).
  The container does not receive it today.
- Every value `env_json` in `deploy/lib.sh` sends lands in plain text in the ECS task definition.
- `server.js` already has `sameOrigin`, `wrap`, `readLimit` and `writeLimit` helpers to reuse.

---

## 3. Decisions

| # | Topic | Decision | Rejected / later |
|---|---|---|---|
| Q1 | What **Upload** does | Sets `approved = 1` on every staged spot: they go live as other users' spots at once, no deploy | Promote to team picks in `biteradius.sql` (needs commit, PR, deploy): **stretch goal** |
| Q2 | Admin login | HTTP Basic auth, password from env var `ADMIN_PASSWORD`, on `/admin` and `/api/admin/*`. Unset password: admin routes return 404 (page off by default) | Cognito (about a day); cookie login form |
| Q3 | Health checks | Real AWS calls (ECS running vs desired tasks, DynamoDB table status) plus server self-checks (curated DB readable, user store reachable, image tag, uptime). Locally the AWS rows say "not on AWS" | Self-checks only |
| Q4 | Where the page lives | Separate `site/admin.html` + `site/js/admin.js`, served at `/admin` behind the auth | Inside the main map page |
| Q5 | Storing "ready to push" | New persistent `staged` flag in both adapters, so it survives restarts and is shared by both ECS tasks | In-memory list |
| Q6 | **Clear queue** | Moves staged spots back to review (`staged = 0`). Deletes nothing. Confirm: "Move N spots back to review?" | Reject (delete) them |
| Q7 | Row actions | Review list: **Accept** (to staged), **Reject** (delete, with confirm). Staged list: **Move back**. No editing of spot text | Inline edit |
| Q7 | Row contents | Name, cuisine, price, dish, address, neighbourhood, date added, "Open on map" link, and a "same place as a team pick" warning from `server/same-place.js` | |
| Q8 | Upload scope | Publishes every staged spot, after a confirm: "Publish N spots?" | Tick-to-select |
| Q9 | Approved spots | Not shown on the page. Taking a live spot down stays a console job (README) | Fourth "live" section |
| Q10 | Health refresh | On page load and a **Refresh** button. Server caches AWS results for 30 s. No auto-polling | Polling |
| Q11 | Storing `ADMIN_PASSWORD` on AWS | Plain env var sent by `set-config.sh`, read from the shell or a gitignored `deploy/.admin-password`, never from `config.env`. Failed logins limited to 5 per minute per IP | SSM SecureString: **later**, if the project outlives the demo (Express Mode secret support unverified) |
| Q12 | Tests | See section 5 | |
| Q13 | Docs | Update `CLAUDE.md` and the README approval section | |

### Spot states

| State | `staged` | `approved` | Admin section |
|---|---|---|---|
| Waiting for review | 0 | 0 | Bottom |
| Ready to push | 1 | 0 | Middle |
| Live | 0 | 1 | Not shown |

Private spots never appear on the admin page. `countPending` (the 100-spot cap) should keep counting both waiting
and staged spots, since neither is live.

---

## 4. Build steps (about 6 to 8 hours total)

### Step 1: store (about 1.5 h)

In `server/user-store.js`, both adapters:

- SQLite: add `staged INTEGER NOT NULL DEFAULT 0 CHECK (staged IN (0, 1))`, with a migration for existing
  databases in the same style as the `approved` migration. DynamoDB: a Boolean `staged` attribute; absent means false.
- New methods: `listQueue()` (public, not approved; returns waiting and staged, oldest first),
  `setStaged(locationId, bool)`, `publishStaged()` (set `approved` true and `staged` false on every staged spot;
  return the count), `clearStaged()` (return the count), `adminRemove(locationId)`.
- The admin addresses spots by `locationId` only. DynamoDB needs `ownerId` for the key, so look it up with a Scan
  (acceptable at class scale; same shortcut as `listOthers`). Never send `ownerId` to the browser, admin included.

### Step 2: admin API (about 1.5 h)

In `server/server.js`, before `express.static` and the 404 handler:

- `requireAdmin` middleware: 404 if `ADMIN_PASSWORD` is unset; otherwise check Basic auth with
  `crypto.timingSafeEqual`, reply 401 with `WWW-Authenticate: Basic realm="BiteRadius admin"` on failure;
  rate-limit failures to 5 per minute per IP.
- Routes (all behind `requireAdmin`; every POST and DELETE also behind `sameOrigin`, because browsers resend Basic
  credentials on cross-site requests):
  - `GET /admin` serves `admin.html`
  - `GET /api/admin/queue` returns `{ staged: [...], waiting: [...] }`, each spot with a `samePlaceAs` field when it matches a team pick
  - `POST /api/admin/spots/:id/accept`, `POST /api/admin/spots/:id/unstage`
  - `DELETE /api/admin/spots/:id` (reject)
  - `POST /api/admin/upload`, `POST /api/admin/clear` (both return the count)
  - `GET /api/admin/health` (step 3)
- Set `Cache-Control: no-store` on all admin responses.
- Make sure `site/admin.html` is NOT reachable through `express.static` without auth (move it out of the static
  path, or block the path before the static handler). Keep both `SITE_DIR` layouts working (repo and Docker).

### Step 3: health checks (about 1.5 h)

New `server/health.js`, exposed as `GET /api/admin/health`, results cached 30 s:

- **Server:** curated DB readable (a `SELECT 1` on the read-only DB), user store reachable (a cheap read),
  `IMAGE_TAG`, uptime.
- **ECS:** running vs desired task count for `ECS_SERVICE_ARN`. New dependency `@aws-sdk/client-ecs`.
  **Unverified:** whether Express Mode services answer `DescribeServices` (cluster `default`) or need
  `DescribeExpressGatewayService`. Check the AWS docs before writing it.
- **DynamoDB:** `DescribeTable` on `USER_TABLE`, report `TableStatus`.
- No `ECS_SERVICE_ARN` / `USER_STORE` not `dynamodb`: those rows report "not on AWS" instead of an error.
- Each check has a short timeout so one slow AWS call does not hang the page.

### Step 4: page (about 2 h)

`site/admin.html` + `site/js/admin.js`, plain script like the rest of the front end (no bundler):

- **Top:** health rows (OK / failing / not on AWS) and a Refresh button.
- **Middle:** "Ready to push (N)", Clear queue and Upload buttons, each with a confirm showing the count;
  Move back on each row.
- **Bottom:** "Waiting for review (N)", Accept and Reject (with confirm) on each row.
- Build all text with `textContent`. Reuse `util.js` helpers (`el`, `safeUrl`, `api`) if they load cleanly on their own.

### Step 5: deploy (about 45 min)

- `deploy/policies/task-role-policy.json`: add `dynamodb:UpdateItem`, `dynamodb:DescribeTable` on the table ARN, and
  the ECS describe action on the service ARN.
- `env_json` in `deploy/lib.sh`: add `ECS_SERVICE_ARN` and `ADMIN_PASSWORD` (from the shell, else `deploy/.admin-password`).
  `update_service` sends the full set on every update, so nothing is dropped.
- `.gitignore`: add `deploy/.admin-password`.
- `Dockerfile`: add `health.js` to the runtime `COPY` line, and `admin.html` / `admin.js` wherever site files are copied.
- `docker-compose.yml`: pass `ADMIN_PASSWORD` through from the shell for local testing.

### Step 6: docs (about 20 min)

- `CLAUDE.md`: remove "no admin page, by design"; describe the admin routes, `ADMIN_PASSWORD`, `ECS_SERVICE_ARN`, and the spot states table.
- `README.md` "Approving shared spots": the admin page becomes the main method; keep the console and `node -e` steps as a fallback.

---

## 5. Tests (`cd server && npm test`)

- **Store** (`test/user-store.test.js`), both adapters: waiting to staged to live; Move back; Clear queue; Upload count;
  reject deletes; old databases get the `staged` column.
- **API** (`test/api.test.js`): admin routes 404 when `ADMIN_PASSWORD` is unset; 401 on a wrong password; failed-login
  rate limit; accept / reject / upload / clear change the right rows; a staged spot stays hidden from other users until
  Upload; cross-site POST is refused; `ownerId` never appears in admin responses.
- **Health:** stand-in ECS and DynamoDB clients only (the same approach as the DynamoDB adapter today).

---

## 6. Risks and things to check

1. ECS describe call and its IAM action name are unverified for Express Mode.
2. Nothing here has run against real AWS, including the existing DynamoDB adapter. Run a full deploy cycle once before the demo.
3. `ADMIN_PASSWORD` is readable by anyone with ECS read access in the AWS account (accepted for the demo; see Q11).
4. Basic auth relies on HTTPS from the load balancer. Locally it runs over plain http; do not reuse a real password.
5. Upload is per-item `UpdateItem` calls in DynamoDB, not atomic. A failure halfway leaves some spots live and some
   staged; the page should show the returned count and reload the queue.

---

## 7. Later (only if time permits)

- Move `ADMIN_PASSWORD` to SSM Parameter Store (Q11 option B).
- Promote spots to team picks in `biteradius.sql` (Q1 option B): needs GitHub write access from the server, or keep using "Copy SQL" by hand.
- A "live spots" section to take approved spots down without the console (Q9).

---

## 8. Implementation status (December 6, 2026)

### 8.1 What changed from the design, and why

Between December 4 and the build, the code moved to **PostgreSQL (RDS)**: `server.js` requires `DATABASE_URL`
(injected by ECS from Secrets Manager), reads team picks from Postgres, and `USER_STORE` defaults to `postgres`
on the same connection pool (`deploy/lib.sh` sends `USER_STORE=postgres`). `build-db.js` was deleted
(commit `7e29c1e`) and the SQLite user store is commented out. The user answered three questions:

| Topic | Original design | Built (user's choice) |
|---|---|---|
| Store | SQLite + DynamoDB adapters | **Postgres + DynamoDB** adapters. SQLite left commented out |
| "Databases" health check | DynamoDB `DescribeTable` | Queries through the existing pg pool (no RDS API call) |
| Tests | Real server on temp SQLite | **pg-mem** (in-memory Postgres, devDependency), in-process |

Other differences, decided during the build:

- **Page location:** `server/admin/admin.html` + `server/admin/admin.js`, not `site/`. Outside the static folder,
  so `express.static` can never serve it (checked: `/admin.html` and `/js/../admin/admin.html` both 404).
  Served by explicit routes `GET /admin` and `GET /admin/admin.js`. The page loads `/js/util.js` for `el` and `api`.
- **Postgres Upload is atomic** (one `UPDATE ... WHERE staged = TRUE`), so risk 5 now applies only to DynamoDB.
- **Migration:** `ALTER TABLE user_locations ADD COLUMN IF NOT EXISTS staged BOOLEAN NOT NULL DEFAULT FALSE`,
  inside its own try/catch in the store's `ready` step. If RDS refuses it (for example, the DB user does not own
  the table), the error is logged and only admin writes fail; normal user-spot routes keep working (tested).
- **ECS check:** `DescribeExpressGatewayService` returns no task counts (checked in the SDK types), so the check
  calls the standard `ecs:DescribeServices` with the cluster parsed from `ECS_SERVICE_ARN`
  (`service/<cluster>/<name>`). **Still unverified against a live Express Mode service** (risk 1).
- **Admin scope in the store:** every admin method only touches `visibility = 'public' AND approved = false`
  rows, so the admin cannot accept, move or delete private or live spots (returns 404).
- **Failed-login limit** counts only requests with wrong credentials; a browser's first request without
  credentials is not counted. After 5 failures in a minute, that IP gets 429 even with the right password.
- **Off switch:** with `ADMIN_PASSWORD` unset or empty, the admin router calls `next("router")`, so `/admin` and
  `/api/admin/*` fall through to the normal 404 page / JSON 404.
- **Health caching:** only the ECS answer is cached (30 s); the database checks run on every request. Each check
  has a 3 s timeout.

### 8.2 Files

New:
- `server/admin.js`: `createAdminRouter({ userStore, getCuratedLocations, health, password })`: auth, routes.
- `server/health.js`: `createHealth({ pool, userStore, env, ecsClient, timeoutMs })`. Rows: Server (version,
  uptime), Team picks database (`SELECT COUNT(*) FROM v_locations`), User spots store (`countPending`),
  ECS service (running vs desired; "off" when `ECS_SERVICE_ARN` is unset).
- `server/http-utils.js`: `wrap`, `sameOrigin`, `rateLimit`, moved out of `server.js` unchanged.
- `server/admin/admin.html`, `server/admin/admin.js`: the page (health, Ready to push, Waiting for review).
- `server/test/admin.test.js`: 12 tests (auth, lockout, full state flow, reject, `samePlaceAs` and no `ownerId`,
  cross-site refusal, old-table migration, failed migration, health ok / fail / off / cache).

Changed:
- `server/user-store.js`: `staged` field; `listQueue`, `setStaged`, `publishStaged`, `clearStaged`,
  `adminRemove` in the Postgres and DynamoDB adapters.
- `server/server.js`: requires `http-utils`, mounts the admin router before `express.static`.
- `server/test/user-store.test.js`: 2 DynamoDB stand-in tests for the admin methods.
- `server/package.json`: `@aws-sdk/client-ecs` (dependency), `pg-mem` (devDependency).
- `deploy/policies/task-role-policy.json`: `dynamodb:UpdateItem`, and `ecs:DescribeServices` on
  `service/default/__APP_NAME__`.
- `deploy/lib.sh`: `admin_password()` (shell `ADMIN_PASSWORD`, else first line of `deploy/.admin-password`);
  `env_json` adds `ECS_SERVICE_ARN` and `ADMIN_PASSWORD`, and prints a note when no password is found.
- `deploy/set-config.sh` (comment only), `.gitignore` (`deploy/.admin-password`), `Dockerfile` (new server files
  plus `COPY server/admin ./admin`), `docker-compose.yml` (`ADMIN_PASSWORD` from the shell).
- `.github/workflows/deploy.yml`: passes `ADMIN_PASSWORD: ${{ secrets.ADMIN_PASSWORD }}` to `update_service`,
  and syntax-checks `admin.js`, `health.js`, `http-utils.js`.
- `CLAUDE.md`: admin section, spot states table, env vars, and an "out of date" note about the Postgres move.
- `README.md` "Approving shared spots": admin page first; Postgres SQL, DynamoDB console and SQLite as fallbacks.

### 8.3 Verified

- `node --test test/admin.test.js test/user-store.test.js`: 16 pass, 0 fail.
- Mutation check: removing the `sameOrigin` guard makes the cross-site test fail.
- Smoke test of the real `server.js` with pg-mem standing in for the `pg` module: every admin path is 401 without
  login and 200 with it (including `/ADMIN`); a spot saved through `POST /api/user-locations`, accepted and
  uploaded through the admin API then appears in `/api/user-locations?include=others`.

### 8.4 Not verified

- Nothing has run against RDS or AWS. Only pg-mem and stand-in AWS clients.
- `admin.js` (the browser script) has never run in a browser.
- `ecs:DescribeServices` on an Express Mode service (risk 1).
- Whether the RDS user may run the `ALTER TABLE` (if not, the log says so and the admin writes fail).

### 8.5 To do (user)

1. **Add the `ADMIN_PASSWORD` GitHub secret before merging.** Every deploy resends all env vars; without the
   secret each deploy turns the admin page off.
2. **Create `deploy/.admin-password`** (gitignored, first line is the password) for `deploy.sh` / `set-config.sh`.
3. **Re-run `deploy/05-setup-dynamodb.sh` once** to grant `ecs:DescribeServices` to the task role. Side effect:
   it also creates (and protects) the DynamoDB table if it no longer exists, though the app now uses Postgres.
4. **Check the ECS call once:**
   `aws ecs describe-services --cluster default --services <service-arn> --query 'services[0].[status,runningCount,desiredCount]'`.
   Three values back means risk 1 is closed. Otherwise the ECS row shows "Failing" with the reason; nothing else breaks.
5. Open the page in a browser (locally via the smoke script below, then on AWS) and run one full
   accept / move back / clear / upload / reject cycle.
6. Commit and open the PR (nothing is committed yet).

**Trying the page without Postgres:** a smoke script that starts the real `server.js` on pg-mem was written to the
session scratchpad, `C:\Users\Rober\AppData\Local\Temp\claude\s\901133818134\scratchpad\smoke.js` (may have been
cleared). Run it with `node <path-to-smoke.js> "<repo>/server"`, then open http://localhost:18080/admin with any
user name and password `pw`. It mocks `pg` by hooking `Module._load` to return `newDb().adapters.createPg()`, and
creates `cuisines` and `v_locations` tables first.

### 8.6 Already broken before this work (reported, not fixed)

- **CI cannot go green from this branch.** `ci.yml` runs `npm run build-db`, but `build-db.js` was deleted;
  the container health-check step will also crash at startup without `DATABASE_URL`.
- `api.test.js` (server needs `DATABASE_URL`) and `same-place.test.js` (requires `../build-db`) fail.
- `USER_STORE=sqlite` throws a ReferenceError: `createSqliteStore` is commented out but still called.
- `CLAUDE.md` still describes SQLite (`build-db`, `DB_PATH`, read-only `.db`) in several places.
