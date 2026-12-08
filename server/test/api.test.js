// Starts the real server (in this process) on an in-memory Postgres (pg-mem) and checks the rules
// for user spots. No database is needed. Run with: npm test
const test = require("node:test");
const assert = require("node:assert");
const path = require("path");
const net = require("net");
const express = require("express");
const { newDb } = require("pg-mem");

// server.js builds its own pg Pool at load time, so swap in a pg-mem pool before requiring it.
const { Pool } = newDb({ noAstCoverageCheck: true }).adapters.createPg();
const pool = new Pool();
require("pg").Pool = function () { return pool; };

// server.js calls app.listen() at load time and exports nothing: keep the http.Server to close it.
let server, base;
const listen = express.application.listen;
express.application.listen = function (...args) { return (server = listen.apply(this, args)); };

const freePort = () => new Promise(resolve => {
  const s = net.createServer().listen(0, () => {
    const { port } = s.address();
    s.close(() => resolve(port));
  });
});

test.before(async () => {
  // Stand-ins for the team picks: the cuisines table and the v_locations view (one team pick)
  await pool.query("CREATE TABLE cuisines (name TEXT)");
  await pool.query(`INSERT INTO cuisines VALUES ('Vietnamese'), ('Cafe/Bakery'), ('Other'), ('Thai')`);
  await pool.query(`CREATE TABLE v_locations (
    location_id INTEGER, name TEXT, cuisine TEXT, latitude DOUBLE PRECISION, longitude DOUBLE PRECISION,
    address TEXT, neighbourhood TEXT, price_level TEXT, visited BOOLEAN, signature_dish TEXT,
    dish_image TEXT, rating DOUBLE PRECISION, maps_url TEXT, source TEXT)`);
  // 'Matcha Haus' is a team pick at 324 Bathurst St
  await pool.query(`INSERT INTO v_locations VALUES
    (1, 'Matcha Haus', 'Cafe/Bakery', 43.65160, -79.40590, '324 Bathurst St', 'Kensington', '$$',
     TRUE, 'Matcha latte', NULL, NULL, NULL, 'curated')`);

  const port = await freePort();
  base = `http://localhost:${port}`;
  Object.assign(process.env, { PORT: String(port), USER_STORE: "postgres", TRUST_PROXY: "",
    DATABASE_URL: "postgres://test:test@localhost:5432/test" });
  delete process.env.ADMIN_PASSWORD;
  require(path.join(__dirname, "..", "server.js"));
  for (let i = 0; i < 100; i++) {
    try { if ((await fetch(`${base}/healthz`)).ok) return; } catch { /* not listening yet */ }
    await new Promise(r => setTimeout(r, 100));
  }
  throw new Error("The server did not start");
});

test.after(() => new Promise(resolve => server.close(resolve)));

const spot = { name: "Pho Test", cuisine: "Vietnamese", priceLevel: "$", lat: 43.65, lng: -79.40 };

const save = (body, headers = {}) => fetch(`${base}/api/user-locations`, {
  method: "POST", headers: { "Content-Type": "application/json", ...headers }, body: JSON.stringify(body)
});
const cookieOf = res => res.headers.get("set-cookie").split(";")[0];
const list = async cookie =>
  (await fetch(`${base}/api/user-locations`, { headers: cookie ? { cookie } : {} })).json();
const suggested = async () => (await (await fetch(
  `${base}/api/name-suggestions?lat=${spot.lat}&lng=${spot.lng}`)).json()).suggestions.map(s => s.name);
// What the moderator does (the admin page sets this same flag)
const approve = id => pool.query("UPDATE user_locations SET approved = TRUE WHERE location_id = $1", [id]);

test("shows a shared spot to others only once approved, without saying who added it", async () => {
  const res = await save({ ...spot, visibility: "public", approved: true }); // a client cannot approve itself
  assert.strictEqual(res.status, 201);
  const cookie = cookieOf(res);
  const { location } = await res.json();

  assert.deepStrictEqual((await list(cookie)).mine.map(s => [s.id, s.approved]), [[location.id, false]]);
  assert.ok(!(await list()).others.some(s => s.id === location.id));
  assert.ok(!(await suggested()).includes(spot.name));

  await approve(location.id);
  assert.strictEqual((await list(cookie)).mine[0].approved, true);
  const seenByOthers = (await list()).others.find(s => s.id === location.id);
  assert.ok(seenByOthers);
  assert.ok(!("ownerId" in seenByOthers));
  assert.ok((await suggested()).includes(spot.name));

  assert.strictEqual((await save(spot, { cookie })).status, 409); // duplicate
});

test("hides another user's spot that repeats a curated spot, but its owner still sees it", async () => {
  // 'Matcha Haus' is a curated spot at 324 Bathurst St
  const at = { lat: 43.65160, lng: -79.40590 };
  const res = await save({ ...spot, ...at, name: "Matcha Haus Bathurst", cuisine: "Cafe/Bakery",
                           visibility: "public" });
  assert.strictEqual(res.status, 201);
  const cookie = cookieOf(res);
  const { location } = await res.json();
  await approve(location.id);

  assert.ok((await list(cookie)).mine.some(s => s.id === location.id));
  assert.ok(!(await list()).others.some(s => s.id === location.id));
  const names = (await (await fetch(`${base}/api/name-suggestions?lat=${at.lat}&lng=${at.lng}`))
    .json()).suggestions.map(s => s.name);
  assert.ok(names.includes("Matcha Haus"));
  assert.ok(!names.includes("Matcha Haus Bathurst"));
});

test("keeps a spot private unless sharing is asked for, even if approved", async () => {
  const res = await save({ ...spot, name: "Secret" });
  const { location } = await res.json();
  assert.strictEqual(location.visibility, "private");
  await approve(location.id);
  assert.ok(!(await list()).others.some(s => s.id === location.id));
});

test("rejects bad input and requests from other sites", async () => {
  for (const bad of [{ name: " " }, { cuisine: "Nope" }, { priceLevel: "$$$$" }, { lat: 43.70 }]) {
    assert.strictEqual((await save({ ...spot, ...bad })).status, 400, JSON.stringify(bad));
  }
  assert.strictEqual((await save(spot, { origin: "https://example.com" })).status, 403);
});

test("only the owner can delete a spot", async () => {
  const mine = await save({ ...spot, name: "Mine" });
  const theirs = await save({ ...spot, name: "Theirs" });
  const { location } = await mine.json();
  const remove = cookie => fetch(`${base}/api/user-locations/${location.id}`,
    { method: "DELETE", headers: cookie ? { cookie } : {} });

  assert.strictEqual((await remove()).status, 404);
  assert.strictEqual((await remove(cookieOf(theirs))).status, 404);
  assert.strictEqual((await remove(cookieOf(mine))).status, 204);
});

// Keep this test last: it fills the approval queue
test("stops new shared spots when too many are waiting, but still saves private ones", async () => {
  const waiting = Number((await pool.query(`SELECT COUNT(*) AS n FROM user_locations
    WHERE visibility = 'public' AND approved = FALSE`)).rows[0].n);
  for (let i = waiting; i < 99; i++) {
    await pool.query(`INSERT INTO user_locations
      (owner_id, location_id, name, cuisine, price_level, latitude, longitude, visibility, created_at)
      VALUES ('d_filler', $1, 'Filler', 'Other', '$', 43.65, -79.40, 'public', '2026-01-01')`, [`filler-${i}`]);
  }

  const share = name => save({ ...spot, name, visibility: "public" });
  assert.strictEqual((await share("Number 100")).status, 201);
  assert.strictEqual((await share("Number 101")).status, 409);
  assert.strictEqual((await save({ ...spot, name: "Private" })).status, 201);
  await approve(`filler-${waiting}`);
  assert.strictEqual((await share("Number 101")).status, 201);
});
