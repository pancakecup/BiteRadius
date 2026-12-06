// Fails when the team picks (v_locations in Postgres) hold the same place twice: the same Google
// place ID, or two rows within SAME_PLACE_RADIUS_M whose names share a word (see same-place.js).
// Needs DATABASE_URL (the RDS database, or any Postgres with the team picks); skipped without it,
// because biteradius.sql, the old source of the picks, no longer exists.
// Two rows that really are different places are excused with a line in server/test/not-a-duplicate.txt:
//   Name A | Name B
// Run with: npm test
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const { Pool } = require("pg");
const { samePlace, nameWords } = require("../same-place");

const EXCEPTIONS_PATH = path.join(__dirname, "not-a-duplicate.txt");

async function readCurated() {
  const url = process.env.DATABASE_URL;
  // RDS needs SSL; this test only reads names and coordinates, so it does not verify the certificate
  const ssl = process.env.DB_SSL === "1" || /rds\.amazonaws\.com/.test(url) ? { rejectUnauthorized: false } : false;
  const pool = new Pool({ connectionString: url.replace(/([?&])sslmode=[^&]*&?/, "$1").replace(/[?&]$/, ""), ssl });
  try {
    const { rows } = await pool.query(
      "SELECT name, latitude AS lat, longitude AS lng, maps_url AS \"mapsUrl\" FROM v_locations");
    return rows.map(r => ({ ...r, lat: Number(r.lat), lng: Number(r.lng) }));
  } finally {
    await pool.end();
  }
}

const pairKey = (a, b) => [a, b].map(s => s.trim().toLowerCase()).sort().join(" | ");

function readExceptions() {
  if (!fs.existsSync(EXCEPTIONS_PATH)) return new Set();
  const keys = new Set();
  for (const m of fs.readFileSync(EXCEPTIONS_PATH, "utf8").matchAll(/^\s*([^#|\n]+?)\s*\|\s*(.+?)\s*$/gm)) {
    keys.add(pairKey(m[1], m[2]));
  }
  return keys;
}

test("the team picks have no place entered twice", {
  skip: process.env.DATABASE_URL ? false : "DATABASE_URL is not set (set it to check the real team picks)"
}, async () => {
  const rows = await readCurated();
  const exceptions = readExceptions();
  const found = [];
  for (let i = 0; i < rows.length; i++) {
    for (let j = i + 1; j < rows.length; j++) {
      const reason = samePlace(rows[i], rows[j]);
      if (reason && !exceptions.has(pairKey(rows[i].name, rows[j].name))) {
        found.push(`'${rows[i].name}' and '${rows[j].name}': ${reason}`);
      }
    }
  }
  assert.deepStrictEqual(found, [],
    "Delete one row of each pair, or if they really are two places add a line to server/test/not-a-duplicate.txt:\n" +
    "  Name A | Name B");
});

test("name words drop branch tags, accents and filler words", () => {
  assert.deepStrictEqual(nameWords("Molly Tea (Downtown)"), ["molly", "tea"]);
  assert.deepStrictEqual(nameWords("Au Pain Doré Bakery"), ["au", "pain", "dore"]);
  assert.deepStrictEqual(nameWords("Sammie’s Cafe Toronto"), ["sammies"]);
});

test("samePlace: place ID always matches; otherwise near and a shared name word", () => {
  const url = id => `https://www.google.com/maps/place/x/data=!4m2!3m1!1s${id}`;
  const a = { name: "Thai Mart Toronto", lat: 43.66312, lng: -79.38400, mapsUrl: url("0x1:0xa") };
  assert.ok(samePlace(a, { name: "Totally Different", lat: 43.66, lng: -79.39, mapsUrl: url("0x1:0xA") }));
  assert.ok(samePlace(a, { name: "555 Boat Noodles - Thai Mart", lat: 43.66306, lng: -79.38413 }));
  assert.strictEqual(samePlace(a, { name: "Kream Dessert", lat: 43.66312, lng: -79.38400 }), null);
  assert.strictEqual(samePlace(a, { name: "Thai Mart", lat: 43.6500, lng: -79.3840 }), null); // 1.4 km
});
