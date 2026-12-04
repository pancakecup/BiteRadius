# BiteRadius: Admin Page Handoff (design session)

This file continues `BiteRadius_UserLocations_Handoff.md`. Everything not listed here is unchanged.

**Status (December 4, 2026): design agreed, nothing implemented.** The decisions below came out of a grilling
session (13 questions, all answered). Build from this file; do not re-open settled decisions without asking.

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
