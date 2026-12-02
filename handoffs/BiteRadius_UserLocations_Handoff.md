# BiteRadius: User-Curated Locations Handoff (design session)

This file continues `BiteRadius_Project_Context.md` and `BiteRadius_Progress_Handoff.md` (NEST 206, Project 6).
Everything not listed here is unchanged: Docker/ECR/ECS Express Mode hosting, GitHub Actions OIDC pipeline,
the read-only SQLite database for the creator's spots, the `deploy/` scripts and IAM policies, and the front-end
pin, reverse-geocode, Overpass and hover-card work.

**Status (updated November 30, 2026): implemented in the local folder** (U1 to U6). What differs from the draft below:

- **Store:** `server/user-store.js` has two adapters behind one interface. **SQLite** (`server/data/user-locations.db`,
  the default) is used locally and in Docker with the `userdata` volume. **DynamoDB** (`USER_STORE=dynamodb`) follows §4.1
  and is required on ECS. The AWS parts of §6 are now written (`deploy/05-setup-dynamodb.sh`, task role, settings sent on
  every update). Neither they nor the adapter has run against real AWS.
- **Only the AWS SDK was added** as a new dependency. The server has a small cookie reader and an in-memory rate limiter instead of `cookie-parser`
  and `express-rate-limit`. `helmet` was skipped because of the CSP risk in §8.1.
- **`Secure` cookie** follows `req.secure`, not `NODE_ENV`, because the Docker image sets `NODE_ENV=production` but runs over
  plain http locally. On AWS set `TRUST_PROXY=1` so `req.secure` and `req.ip` see the load balancer's headers.
- **CSRF:** POST must be JSON. POST and DELETE reject a foreign `Origin` or `Sec-Fetch-Site: cross-site`. DELETE has no body,
  so the draft's JSON check would have blocked it.
- **Extras:** duplicate check (same owner, same name, within 25 m, returns 409); DELETE returns 404 for rows that are not yours;
  JSON error handler; old localStorage marks are migrated once as **private** spots.
- **Front end:** the add form defaults to **private**, with a checkbox to share the spot.
- **Moderation:** a shared spot is visible to others only after a team member sets `approved` by hand. This replaces the
  `hidden` flag in the draft below. See "Approving shared spots" in `README.md`.
- **Tested:** curl against every route, plus a headless-Chrome run of migration, suggestions, add, duplicate, layer toggles,
  remove and reload. **Not tested:** `docker build`, the DynamoDB adapter against DynamoDB, and anything on AWS.

Original design notes follow.

Date of session: Monday, November 30, 2026. Presentation weeks: August 6, 2026 (out of 100) and August 13, 2026 (out of 90) per the course outline; confirm the current schedule with the instructor.

---

## 1. The request

1. Users can add their own locations.
2. Their favorites are saved per device (cookie or similar), or the user signs in (SSO or username and password). Keep it simple to implement and secure.
3. User-curated locations go in a separate database from the creator's.
4. Checkboxes let a user show any combination of: creator's locations, their own, other users' locations.
5. When a user drops a pin, check the user-curated database and offer matches as the business name.

---

## 2. Decisions

| Topic | Decision | Reason |
|---|---|---|
| User data store | **Amazon DynamoDB**, one table `biteradius-user-locations`, on-demand billing | The SQLite file is baked into the image and read-only. Express Mode runs 1 to 2 Fargate tasks with ephemeral, unshared disks, so a writable SQLite file would be lost on deploy and diverge between tasks. DynamoDB is serverless, cheap, and uses the ECS task role (no keys in the repo). |
| Rejected options | Writable SQLite in container; SQLite on EFS; RDS | Data loss / locking fragility / cost and VPC overkill |
| Identity, phase 1 | **Device cookie** with a random 256-bit token; `ownerId = "d_" + sha256(token)` (first 32 hex chars) | No passwords, no signing secret, no server sessions (needed because of two tasks). Raw token is never stored. |
| Identity, phase 2 (optional) | **Amazon Cognito Hosted UI**, authorization code + PKCE public client, verify ID token with `aws-jwt-verify`, `ownerId = "u_" + sub` | Cognito handles passwords, email verification, Google/SSO. Strengthens rubric items 3 and 4. |
| Data model rule | Everything keys off a single `ownerId` string | Identity source can change later without touching data |
| Separate database | Creator spots stay in `biteradius.sql` (SQLite). User spots live only in DynamoDB. | Matches requirement 3 |
| Name suggestions | Server-side endpoint searching all three sources | Works even when a map layer is unchecked, and surfaces the creator's spots, which Overpass may not know |

Known downside of phase 1: clearing cookies or switching devices loses access to "my spots". The UI must say
"Saved on this device. Sign in to keep it everywhere."

---

## 3. Data model

Table `biteradius-user-locations`: partition key `ownerId` (S), sort key `locationId` (S, UUID).

| Attribute | Notes |
|---|---|
| `ownerId` | `d_...` (device) or `u_...` (Cognito sub) |
| `locationId` | `crypto.randomUUID()` |
| `name`, `cuisine`, `priceLevel`, `lat`, `lng`, `address`, `neighbourhood`, `signatureDish` | Same field names as `/api/locations`, so the front end can reuse `addSpotMarker` |
| `visibility` | `public` or `private` |
| `createdAt` | ISO string |
| `hidden` | Optional moderation flag. Set it in the console to hide a row from other users. |

- "Mine": Query on the partition key.
- "Others": Scan with `visibility = public AND ownerId <> me AND attribute_not_exists(hidden)`. Fine at class scale; add a GSI on `visibility` if it ever grows.
- Never return `ownerId` to the browser.

---

## 4. Server changes (draft)

New dependencies in `server/package.json`: `@aws-sdk/client-dynamodb`, `@aws-sdk/lib-dynamodb`, `cookie-parser`,
`express-rate-limit`, `helmet`. Also `app.set("trust proxy", 1)` so `Secure` cookies work behind the load balancer.

### 4.1 `server/user-store.js`

```js
const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, PutCommand, QueryCommand,
        ScanCommand, DeleteCommand } = require("@aws-sdk/lib-dynamodb");

const TABLE = process.env.USER_TABLE || "biteradius-user-locations";
const ddb = DynamoDBDocumentClient.from(new DynamoDBClient({}));

module.exports = {
  put: item => ddb.send(new PutCommand({ TableName: TABLE, Item: item })),

  async listMine(ownerId) {
    const r = await ddb.send(new QueryCommand({
      TableName: TABLE,
      KeyConditionExpression: "ownerId = :o",
      ExpressionAttributeValues: { ":o": ownerId }
    }));
    return r.Items || [];
  },

  async listOthers(ownerId) {
    const items = []; let key;
    do {
      const r = await ddb.send(new ScanCommand({
        TableName: TABLE,
        FilterExpression: "visibility = :p AND ownerId <> :o AND attribute_not_exists(hidden)",
        ExpressionAttributeValues: { ":p": "public", ":o": ownerId },
        ExclusiveStartKey: key
      }));
      items.push(...(r.Items || [])); key = r.LastEvaluatedKey;
    } while (key);
    return items;
  },

  // Key includes ownerId, so you can only ever delete your own rows
  remove: (ownerId, locationId) =>
    ddb.send(new DeleteCommand({ TableName: TABLE, Key: { ownerId, locationId } }))
};
```

### 4.2 Identity and routes (in `server/server.js`)

```js
const crypto = require("crypto");
const cookieParser = require("cookie-parser");
const userStore = require("./user-store");
const { insideArea } = require(path.join(SITE_DIR, "js", "boundary.js")); // reuse the polygon check

app.set("trust proxy", 1);
app.use(cookieParser());
app.use(express.json({ limit: "10kb" }));

const hashToken = t => "d_" + crypto.createHash("sha256").update(t).digest("hex").slice(0, 32);

// Reads the cookie if present; never creates one on a plain page view
app.use((req, _res, next) => {
  const t = req.cookies.br_device;
  req.ownerId = /^[A-Za-z0-9_-]{43}$/.test(t || "") ? hashToken(t) : null;
  next();
});

function requireOwner(req, res, next) {   // creates the cookie on the first save
  if (!req.ownerId) {
    const t = crypto.randomBytes(32).toString("base64url");
    res.cookie("br_device", t, {
      httpOnly: true, secure: process.env.NODE_ENV === "production",
      sameSite: "lax", maxAge: 1000 * 60 * 60 * 24 * 730
    });
    req.ownerId = hashToken(t);
  }
  next();
}

// CSRF defence for writes: JSON only, same-origin only
function sameOriginJson(req, res, next) {
  const origin = req.get("origin");
  if (!req.is("application/json") || (origin && new URL(origin).host !== req.get("host")))
    return res.status(403).json({ error: "Forbidden" });
  next();
}

const CUISINES = new Set(db.prepare("SELECT name FROM cuisines").all().map(r => r.name));

function validate(b) {
  const s = (v, max) => (typeof v === "string" ? v.trim().slice(0, max) : "");
  const lat = Number(b.lat), lng = Number(b.lng);
  const out = {
    name: s(b.name, 80), cuisine: s(b.cuisine, 40), priceLevel: b.priceLevel,
    lat, lng, address: s(b.address, 120), neighbourhood: s(b.neighbourhood, 60),
    signatureDish: s(b.signatureDish, 80),
    visibility: b.visibility === "private" ? "private" : "public"
  };
  if (!out.name) return "Name is required";
  if (!CUISINES.has(out.cuisine)) return "Unknown cuisine";
  if (!["$", "$$", "$$$"].includes(out.priceLevel)) return "Bad price level";
  if (!Number.isFinite(lat) || !Number.isFinite(lng) || !insideArea(lat, lng))
    return "Location is outside the service area";
  return out;
}

app.post("/api/user-locations", sameOriginJson, requireOwner, async (req, res) => {
  const v = validate(req.body);
  if (typeof v === "string") return res.status(400).json({ error: v });
  if ((await userStore.listMine(req.ownerId)).length >= 50)
    return res.status(429).json({ error: "Limit of 50 spots reached" });
  const item = { ownerId: req.ownerId, locationId: crypto.randomUUID(),
                 createdAt: new Date().toISOString(), ...v };
  await userStore.put(item);
  res.status(201).json({ id: item.locationId });
});

app.get("/api/user-locations", async (req, res) => {
  const include = new Set((req.query.include || "mine,others").split(","));
  const [mine, others] = await Promise.all([
    include.has("mine") && req.ownerId ? userStore.listMine(req.ownerId) : [],
    include.has("others") ? userStore.listOthers(req.ownerId || "") : []
  ]);
  const shape = (r, source) => ({ id: r.locationId, source, name: r.name, cuisine: r.cuisine,
    lat: r.lat, lng: r.lng, address: r.address, neighbourhood: r.neighbourhood,
    priceLevel: r.priceLevel, signatureDish: r.signatureDish });
  res.set("Cache-Control", "no-store");
  res.json({ mine: mine.map(r => shape(r, "mine")), others: others.map(r => shape(r, "others")) });
});

app.delete("/api/user-locations/:id", sameOriginJson, async (req, res) => {
  if (!req.ownerId) return res.status(404).end();
  await userStore.remove(req.ownerId, req.params.id);
  res.status(204).end();
});
```

Route and middleware order matters: these must be registered before the `express.static` and 404 handlers.
Wrap the async handlers so a DynamoDB error returns a JSON 500 instead of crashing the request.

### 4.3 Name suggestions (not yet written)

`GET /api/name-suggestions?lat=&lng=` returns spots within about 75 m, nearest first, from three sources:
1. the caller's own spots (`source: "mine"`)
2. the creator's SQLite spots (`source: "creator"`)
3. other users' public spots (`source: "others"`)

Use a haversine helper copied from `app.js` (`distanceM`). Validate `lat`/`lng` and check `insideArea`.

---

## 5. Front-end changes (draft, not yet written)

1. Checkboxes in the panel of `site/index.html`:

```html
<fieldset class="layer-toggles">
  <legend>Show on map</legend>
  <label><input type="checkbox" id="chk-creator" checked> Creator's picks</label>
  <label><input type="checkbox" id="chk-mine" checked> My spots</label>
  <label><input type="checkbox" id="chk-others"> Other users' spots</label>
</fieldset>
```

2. Three `L.layerGroup`s: `creatorLayer`, `mineLayer`, `othersLayer`. A checkbox change calls `map.addLayer` or
   `map.removeLayer`. Fetch "others" lazily the first time that box is ticked. Remember the choices in `localStorage`.
3. Distinguish sources by shape or label, not color alone: creator pills unchanged, "mine" gets a star prefix,
   "others" gets a dashed border.
4. "Add this spot" form after a pin is dropped, prefilled from the reverse-geocode address, with a shared/private toggle and the note
   "Saved on this device. Sign in to keep it everywhere."
5. In `setPin`, call `/api/name-suggestions` and list results ("Is this one of these?") above or beside the Overpass
   "closest business" line. Order: mine, creator, others, then OSM. Show the source label. Use `textContent` for everything.

---

## 6. AWS and deploy changes (not yet written)

- **`deploy/05-setup-dynamodb.sh`**:
  `aws dynamodb create-table --table-name biteradius-user-locations --billing-mode PAY_PER_REQUEST --key-schema AttributeName=ownerId,KeyType=HASH AttributeName=locationId,KeyType=RANGE --attribute-definitions AttributeName=ownerId,AttributeType=S AttributeName=locationId,AttributeType=S`.
  Optionally enable point-in-time recovery.
- **New task role** `biteradius-task-role`, trusted by `ecs-tasks.amazonaws.com`, inline policy allowing only
  `dynamodb:PutItem`, `Query`, `Scan`, `DeleteItem` on that table's ARN. This is the *task* role, not the execution role.
  Pass it to `create-express-gateway-service`. **The flag name `--task-role-arn` is unverified**: check
  `aws ecs create-express-gateway-service help`, since Express Mode is new. Express Mode may also need the task role passed on updates.
- **`github-deploy-policy.json`**: add the task role ARN to the `iam:PassRole` resources.
- **`config.env`, `lib.sh`, `set-config.sh`**: add `USER_TABLE` and make sure `AWS_REGION` reaches the container as an environment variable.
  `env_json` currently sends only three variables, and `set-config.sh` sends the complete set, so any new variable must be added to
  `env_json` or it will be dropped on the next config update.
- **CI deploy step** sends only the image. The README already warns env vars may not persist across an image-only update; verify this with
  the new variables (`USER_TABLE`, `AWS_REGION`) before relying on it.
- **`teardown.sh --all`**: also delete the table and the new role.
- **Local dev**: a `USER_STORE=file` JSON adapter, or DynamoDB Local in `docker-compose.yml`, so teammates can work without AWS credentials.

---

## 7. Security checklist (for the report)

- No passwords stored by the app. Cognito handles them in phase 2.
- Cookie is `HttpOnly`, `Secure`, `SameSite=Lax`; the table stores only a hash of the token.
- Writes are JSON-only and same-origin checked; all input validated server-side; coordinates must fall inside the service polygon.
- Least-privilege task role scoped to one table.
- Per-user cap (50), rate limiting (per task, fine for a demo), 10 kb body limit, `hidden` moderation flag.
- Shared spots expose name and place only, never `ownerId`. Say so in the UI and add a privacy-notes line:
  user-added spots may be visible to other users.
- Pin clicks already send coordinates to Nominatim and Overpass (see the earlier handoff); mention this too.

---

## 8. Risks and things to check

1. **`helmet` default Content-Security-Policy will block** the Leaflet CDN (`unpkg.com`), Google Fonts, OSM/CARTO tiles, and the Nominatim/Overpass
   calls. Either configure CSP explicitly or disable CSP at first and add it back deliberately.
2. `boundary.js` is a browser script that exports via `module.exports` only when `module` exists; the server `require` of it should work, but test it
   in both the repo layout (`site/` beside `server/`) and the Docker layout (`/app/site`).
3. The `trust proxy` setting and `Secure` cookie need testing behind the real HTTPS load balancer; locally over http the cookie is not `Secure`
   (handled by the `NODE_ENV` check).
4. Scan cost and latency are fine at class scale but unbounded; the GSI is the upgrade path.
5. `sameOriginJson` compares `Origin` host to `Host`; confirm the load balancer forwards the original `Host` header.
6. Public submissions are unmoderated. Decide whether the default visibility should be `private` for the demo, and who will watch for abuse.
7. The Express Mode task-role flag and the IAM policy are written from documentation and memory; test early on real AWS.
8. Still untested from earlier: `docker build` and every real AWS call. Run the full deploy cycle once well before the demo and keep a screen recording as a backup.

---

## 9. Suggested build order

1. DynamoDB table script, task role, policy updates, and `user-store.js`.
2. Cookie identity plus POST / GET / DELETE routes (test with curl).
3. Checkboxes and the three layers on the map.
4. Add-spot form.
5. `/api/name-suggestions` and its hook in `setPin`.
6. Local-dev adapter, then teardown and config updates.
7. Cognito sign-in, only if time allows.
8. Report: add the DynamoDB and identity design, security checklist, updated architecture diagram, and the contribution matrix entries for each teammate.

## 10. Requirements tracking

The user-locations feature is new and is not in `BiteRadius_Function_Handoff.md`. Suggested new IDs:
U1 add spot, U2 device-cookie identity, U3 separate user table, U4 layer checkboxes (creator / mine / others), U5 name suggestions on pin drop,
U6 delete own spot, U7 optional Cognito sign-in. The earlier open items still apply: F3 to F11 (radius, distances, ranking, result cards,
filters, use-my-location, empty state), the Overpass reliability question, confirming the `server.js` cache-header change, and adding real dish photos (the test data was
removed on December 1, 2026).

## 11. Offered next steps

Write out: the full updated `app.js` sections (layers, form, suggestions), `server.js` integration, `deploy/05-setup-dynamodb.sh`,
the task-role policy JSON, and the updated `github-deploy-policy.json`.
