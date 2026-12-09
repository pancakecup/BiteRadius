// Admin page: login, the review queue, Upload / Clear queue, and the health checks.
// Runs the real Postgres user store against pg-mem (an in-memory Postgres), so no database is needed.
// Run with: npm test
const test = require("node:test");
const assert = require("node:assert");
const crypto = require("crypto");
const express = require("express");
const { newDb } = require("pg-mem");
const { createUserStore } = require("../user-store");
const { createAdminRouter } = require("../admin");
const { createHealth } = require("../health");

process.env.USER_STORE = "postgres";

// A Postgres pool on a fresh in-memory database, with a stand-in for the team picks view
function memoryPool() {
  const { Pool } = newDb({ noAstCoverageCheck: true }).adapters.createPg(); // CREATE TABLE IF NOT EXISTS on an existing table
  return new Pool();
}

// 'Matcha Haus' is a team pick at 324 Bathurst St
const TEAM_PICKS = [{ id: 1, name: "Matcha Haus", lat: 43.65160, lng: -79.40590 }];

// Starts an app with only the admin routes (plus the normal 404). Returns its base URL.
async function startAdmin(t, { password = "s3cret", health } = {}) {
  const pool = memoryPool();
  await pool.query("CREATE TABLE v_locations (location_id INTEGER)");
  await pool.query("INSERT INTO v_locations VALUES (1), (2)");
  const store = createUserStore(pool);
  const app = express();
  app.use(createAdminRouter({
    userStore: store, getCuratedLocations: async () => TEAM_PICKS, password,
    health: health || createHealth({ pool, userStore: store, env: {} })
  }));
  app.use((_req, res) => res.status(404).json({ error: "Not found" }));
  const server = await new Promise(resolve => { const s = app.listen(0, () => resolve(s)); });
  t.after(() => server.close());
  return { base: `http://localhost:${server.address().port}`, store };
}

const auth = (password = "s3cret") =>
  ({ authorization: "Basic " + Buffer.from(`admin:${password}`).toString("base64") });
const call = (base, method, path, headers = auth()) => fetch(base + path, { method, headers });

let n = 0;
async function addSpot(store, over = {}) {
  const item = {
    ownerId: "d_owner", locationId: crypto.randomUUID(), name: `Spot ${++n}`, cuisine: "Thai",
    priceLevel: "$", lat: 43.65, lng: -79.40, address: "1 Main St", neighbourhood: "Annex",
    signatureDish: "Pad thai", visibility: "public", createdAt: new Date(Date.now() + n).toISOString(), ...over
  };
  await store.put(item);
  return item.locationId;
}

const queueIds = async base => {
  const q = await (await call(base, "GET", "/api/admin/queue")).json();
  return { staged: q.staged.map(s => s.id), waiting: q.waiting.map(s => s.id) };
};
const liveIds = async store => (await store.listOthers("d_someone_else")).map(r => r.locationId);

test("admin is off (plain 404) when ADMIN_PASSWORD is not set", async t => {
  const { base } = await startAdmin(t, { password: "" });
  for (const path of ["/admin", "/admin/admin.js", "/api/admin/queue", "/api/admin/health"]) {
    assert.strictEqual((await call(base, "GET", path)).status, 404, path);
  }
});

test("asks for a login, refuses a wrong password, serves the page with the right one", async t => {
  const { base } = await startAdmin(t);
  const anon = await call(base, "GET", "/admin", {});
  assert.strictEqual(anon.status, 401);
  assert.match(anon.headers.get("www-authenticate"), /^Basic realm="BiteRadius admin"/);
  assert.strictEqual((await call(base, "GET", "/api/admin/queue", auth("wrong"))).status, 401);

  const page = await call(base, "GET", "/admin");
  assert.strictEqual(page.status, 200);
  assert.match(page.headers.get("content-type"), /html/);
  assert.strictEqual(page.headers.get("cache-control"), "no-store");
  assert.strictEqual((await call(base, "GET", "/admin/admin.js")).status, 200);
});

test("locks an IP out for a minute after 5 wrong passwords", async t => {
  const { base } = await startAdmin(t);
  for (let i = 0; i < 3; i++) await call(base, "GET", "/admin", {}); // no credentials: not counted
  for (let i = 0; i < 5; i++) {
    assert.strictEqual((await call(base, "GET", "/admin", auth("guess" + i))).status, 401);
  }
  assert.strictEqual((await call(base, "GET", "/admin", auth("guess"))).status, 429);
  assert.strictEqual((await call(base, "GET", "/admin")).status, 429); // even the right one
});

test("waiting -> accept -> move back / clear -> accept -> upload makes spots live", async t => {
  const { base, store } = await startAdmin(t);
  const [a, b, c] = [await addSpot(store), await addSpot(store), await addSpot(store)];
  const secret = await addSpot(store, { visibility: "private" });

  assert.deepStrictEqual(await queueIds(base), { staged: [], waiting: [a, b, c] }); // private never listed

  for (const id of [a, b]) assert.strictEqual((await call(base, "POST", `/api/admin/spots/${id}/accept`)).status, 204);
  assert.deepStrictEqual(await queueIds(base), { staged: [a, b], waiting: [c] });
  assert.deepStrictEqual(await liveIds(store), [], "staged spots stay hidden until Upload");
  assert.strictEqual(await store.countPending(), 3, "staged spots still count towards the 100 cap");

  assert.strictEqual((await call(base, "POST", `/api/admin/spots/${b}/unstage`)).status, 204);
  assert.deepStrictEqual(await queueIds(base), { staged: [a], waiting: [b, c] });

  await call(base, "POST", `/api/admin/spots/${b}/accept`);
  assert.deepStrictEqual(await (await call(base, "POST", "/api/admin/clear")).json(), { count: 2 });
  assert.deepStrictEqual(await queueIds(base), { staged: [], waiting: [a, b, c] }, "Clear queue deletes nothing");

  for (const id of [a, b]) await call(base, "POST", `/api/admin/spots/${id}/accept`);
  assert.deepStrictEqual(await (await call(base, "POST", "/api/admin/upload")).json(), { count: 2 });
  assert.deepStrictEqual(await queueIds(base), { staged: [], waiting: [c] });
  assert.deepStrictEqual(await liveIds(store), [a, b]);

  // Live and private spots are out of the admin's reach
  for (const id of [a, secret]) {
    assert.strictEqual((await call(base, "POST", `/api/admin/spots/${id}/accept`)).status, 404);
    assert.strictEqual((await call(base, "DELETE", `/api/admin/spots/${id}`)).status, 404);
  }
  assert.strictEqual((await call(base, "POST", "/api/admin/spots/not-a-uuid/accept")).status, 404);
});

test("reject takes the spot out of the queue but its owner keeps it, private", async t => {
  const { base, store } = await startAdmin(t);
  const id = await addSpot(store, { ownerId: "d_rejected" });
  assert.strictEqual((await call(base, "DELETE", `/api/admin/spots/${id}`)).status, 204);
  const mine = await store.listMine("d_rejected");
  assert.deepStrictEqual(mine.map(s => [s.locationId, s.visibility, s.staged]), [[id, "private", false]]);
  assert.deepStrictEqual(await store.listQueue(), []);
  assert.strictEqual(await store.countPending(), 0);
  assert.strictEqual((await call(base, "DELETE", `/api/admin/spots/${id}`)).status, 404);
});

test("queue rows warn about team-pick repeats and never include the owner", async t => {
  const { base, store } = await startAdmin(t);
  await addSpot(store, { ownerId: "d_secret_owner", name: "Matcha Haus Bathurst", lat: 43.65161, lng: -79.40591 });
  await addSpot(store, { ownerId: "d_secret_owner", name: "Somewhere Else" });
  const res = await call(base, "GET", "/api/admin/queue");
  const text = await res.text();
  assert.ok(!/ownerId|d_secret_owner/.test(text), "owner leaked");
  assert.deepStrictEqual(JSON.parse(text).waiting.map(s => s.samePlaceAs), ["Matcha Haus", null]);
});

test("refuses writes from other sites (browsers resend Basic credentials)", async t => {
  const { base, store } = await startAdmin(t);
  const id = await addSpot(store);
  for (const [method, path] of [["POST", `/api/admin/spots/${id}/accept`], ["POST", "/api/admin/upload"],
                                ["POST", "/api/admin/clear"], ["DELETE", `/api/admin/spots/${id}`]]) {
    const res = await call(base, method, path, { ...auth(), origin: "https://evil.example" });
    assert.strictEqual(res.status, 403, path);
    const sfs = await call(base, method, path, { ...auth(), "sec-fetch-site": "cross-site" });
    assert.strictEqual(sfs.status, 403, path);
  }
  assert.deepStrictEqual(await queueIds(base), { staged: [], waiting: [id] });
});

test("an old user_locations table gets the staged column", async () => {
  const pool = memoryPool();
  await pool.query(`CREATE TABLE user_locations (
    owner_id TEXT NOT NULL, location_id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, cuisine TEXT NOT NULL,
    price_level TEXT NOT NULL, latitude DOUBLE PRECISION NOT NULL, longitude DOUBLE PRECISION NOT NULL,
    address TEXT NOT NULL DEFAULT '', neighbourhood TEXT NOT NULL DEFAULT '', signature_dish TEXT NOT NULL DEFAULT '',
    visibility TEXT NOT NULL, created_at TEXT NOT NULL, approved BOOLEAN NOT NULL DEFAULT FALSE)`);
  await pool.query(`INSERT INTO user_locations (owner_id, location_id, name, cuisine, price_level, latitude,
    longitude, visibility, created_at) VALUES ('d_old', 'old-1', 'Old', 'Thai', '$', 43.65, -79.4, 'public', '2026-01-01')`);
  const store = createUserStore(pool);
  assert.deepStrictEqual((await store.listQueue()).map(r => [r.locationId, r.staged]), [["old-1", false]]);
  assert.strictEqual(await store.setStaged("old-1", true), true);
  assert.strictEqual(await store.publishStaged(), 1);
});

test("user spots keep working if the staged column cannot be added", async t => {
  const pool = memoryPool();
  const query = pool.query.bind(pool);
  pool.query = (sql, ...rest) =>
    (/ALTER TABLE/.test(sql) ? Promise.reject(new Error("must be owner of table")) : query(sql, ...rest));
  t.mock.method(console, "error", () => {});
  const store = createUserStore(pool);
  await addSpot(store, { ownerId: "d_a", locationId: "kept" });
  assert.deepStrictEqual((await store.listMine("d_a")).map(r => r.locationId), ["kept"]);
  assert.strictEqual(await store.countPending(), 1);
});

// ---------- Health ----------
const fakeEcs = reply => {
  const sent = [];
  return { sent, client: { async send(cmd) { sent.push(cmd.input); return typeof reply === "function" ? reply() : reply; } } };
};
const ARN = "arn:aws:ecs:us-east-2:123456789012:service/default/biteradius";
const statusOf = (result, name) => result.checks.find(c => c.name === name);

test("health: databases and ECS counts, with ECS cached between calls", async () => {
  const pool = memoryPool();
  await pool.query("CREATE TABLE v_locations (location_id INTEGER)");
  await pool.query("INSERT INTO v_locations VALUES (1), (2), (3)");
  const store = createUserStore(pool);
  const ecs = fakeEcs({ services: [{ status: "ACTIVE", runningCount: 2, desiredCount: 2 }] });
  const health = createHealth({ pool, userStore: store, env: { ECS_SERVICE_ARN: ARN, IMAGE_TAG: "a".repeat(40) },
                                ecsClient: ecs.client });

  const r = await health.check();
  assert.deepStrictEqual(r.checks.map(c => c.status), ["ok", "ok", "ok", "ok"]);
  assert.match(statusOf(r, "Server").detail, /^Version aaaaaaa, up /);
  assert.match(statusOf(r, "Team picks database").detail, /3 team picks/);
  assert.strictEqual(statusOf(r, "ECS service").detail, "2 of 2 tasks running");
  assert.deepStrictEqual(ecs.sent, [{ cluster: "default", services: [ARN] }]);

  await health.check();
  assert.strictEqual(ecs.sent.length, 1, "second check within 30 s used the cache");
});

test("health: missing tasks, missing service, slow AWS and broken database are failures", async () => {
  const pool = memoryPool(); // no v_locations table: the team picks check fails
  const store = createUserStore(pool);
  const cases = [
    [{ services: [{ status: "ACTIVE", runningCount: 1, desiredCount: 2, pendingCount: 1 }] }, /1 of 2 tasks running, 1 starting/],
    [{ services: [], failures: [{ reason: "MISSING" }] }, /MISSING/],
    [() => new Promise(() => {}), /did not answer/]
  ];
  for (const [reply, detail] of cases) {
    const health = createHealth({ pool, userStore: store, env: { ECS_SERVICE_ARN: ARN },
                                  ecsClient: fakeEcs(reply).client, timeoutMs: 50 });
    const r = await health.check();
    assert.strictEqual(statusOf(r, "ECS service").status, "fail");
    assert.match(statusOf(r, "ECS service").detail, detail);
    assert.strictEqual(statusOf(r, "Team picks database").status, "fail");
  }
});

test("health: off AWS, the ECS row says so instead of failing", async () => {
  const pool = memoryPool();
  const r = await createHealth({ pool, userStore: createUserStore(pool), env: {} }).check();
  assert.strictEqual(statusOf(r, "ECS service").status, "off");
});
