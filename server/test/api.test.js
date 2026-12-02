// Starts the real server on temporary databases and checks the rules for user spots.
// Run with: npm test
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const os = require("os");
const path = require("path");
const net = require("net");
const { spawn } = require("child_process");
const { DatabaseSync } = require("node:sqlite");

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "biteradius-test-"));
const userDb = path.join(tmp, "users.db");
let server, base;

const freePort = () => new Promise(resolve => {
  const s = net.createServer().listen(0, () => {
    const { port } = s.address();
    s.close(() => resolve(port));
  });
});

test.before(async () => {
  const port = await freePort();
  base = `http://localhost:${port}`;
  server = spawn(process.execPath, ["--disable-warning=ExperimentalWarning", "server.js"], {
    cwd: path.join(__dirname, ".."),
    env: { ...process.env, PORT: String(port), DB_PATH: path.join(tmp, "spots.db"),
           USER_DB_PATH: userDb, USER_STORE: "sqlite", TRUST_PROXY: "" },
    stdio: ["ignore", "ignore", "inherit"]
  });
  for (let i = 0; i < 100; i++) {
    try { if ((await fetch(`${base}/healthz`)).ok) return; } catch { /* not listening yet */ }
    await new Promise(r => setTimeout(r, 100));
  }
  throw new Error("The server did not start");
});

test.after(async () => {
  if (server.exitCode === null) {
    const exited = new Promise(r => server.once("exit", r));
    server.kill();
    await exited;
  }
  fs.rmSync(tmp, { recursive: true, force: true });
});

const spot = { name: "Pho Test", cuisine: "Vietnamese", priceLevel: "$", lat: 43.65, lng: -79.40 };

const save = (body, headers = {}) => fetch(`${base}/api/user-locations`, {
  method: "POST", headers: { "Content-Type": "application/json", ...headers }, body: JSON.stringify(body)
});
const cookieOf = res => res.headers.get("set-cookie").split(";")[0];
const list = async cookie =>
  (await fetch(`${base}/api/user-locations`, { headers: cookie ? { cookie } : {} })).json();
const suggested = async () => (await (await fetch(
  `${base}/api/name-suggestions?lat=${spot.lat}&lng=${spot.lng}`)).json()).suggestions.map(s => s.name);
// What the moderator does by hand
const approve = id => {
  const db = new DatabaseSync(userDb);
  db.prepare("UPDATE user_locations SET approved = 1 WHERE location_id = ?").run(id);
  db.close();
};

test("shows a shared spot to others only once approved, without saying who added it", async () => {
  const res = await save({ ...spot, visibility: "public", approved: true }); // a client cannot approve itself
  assert.strictEqual(res.status, 201);
  const cookie = cookieOf(res);
  const { location } = await res.json();

  assert.deepStrictEqual((await list(cookie)).mine.map(s => [s.id, s.approved]), [[location.id, false]]);
  assert.ok(!(await list()).others.some(s => s.id === location.id));
  assert.ok(!(await suggested()).includes(spot.name));

  approve(location.id);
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
  approve(location.id);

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
  approve(location.id);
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
  const db = new DatabaseSync(userDb);
  const waiting = db.prepare(`SELECT COUNT(*) AS n FROM user_locations
    WHERE visibility = 'public' AND approved = 0`).get().n;
  const insert = db.prepare(`INSERT INTO user_locations
    (owner_id, location_id, name, cuisine, price_level, latitude, longitude, visibility, created_at)
    VALUES ('d_filler', ?, 'Filler', 'Other', '$', 43.65, -79.40, 'public', '2026-01-01')`);
  for (let i = waiting; i < 99; i++) insert.run(`filler-${i}`);
  db.close();

  const share = name => save({ ...spot, name, visibility: "public" });
  assert.strictEqual((await share("Number 100")).status, 201);
  assert.strictEqual((await share("Number 101")).status, 409);
  assert.strictEqual((await save({ ...spot, name: "Private" })).status, 201);
  approve(`filler-${waiting}`);
  assert.strictEqual((await share("Number 101")).status, 201);
});
