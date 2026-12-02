// Fails when biteradius.sql holds the same place twice: the same Google place ID, or two rows
// within SAME_PLACE_RADIUS_M whose names share a word (see same-place.js).
// Two rows that really are different places are excused with a comment anywhere in the .sql:
//   -- not-a-duplicate: Name A | Name B
// Run with: npm test
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const os = require("os");
const path = require("path");
const { DatabaseSync } = require("node:sqlite");
const { buildDb } = require("../build-db");
const { samePlace, nameWords } = require("../same-place");

const SQL_PATH = path.join(__dirname, "..", "data", "biteradius.sql");

function readCurated() {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "biteradius-dup-"));
  const dbPath = path.join(tmp, "spots.db");
  try {
    buildDb(SQL_PATH, dbPath);
    const db = new DatabaseSync(dbPath, { readOnly: true });
    const rows = db.prepare(
      "SELECT name, latitude AS lat, longitude AS lng, maps_url AS mapsUrl FROM locations").all();
    db.close();
    return rows;
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
}

const pairKey = (a, b) => [a, b].map(s => s.trim().toLowerCase()).sort().join(" | ");

function readExceptions(sql) {
  const keys = new Set();
  for (const m of sql.matchAll(/^\s*--\s*not-a-duplicate:\s*(.+?)\s*\|\s*(.+?)\s*$/gm)) {
    keys.add(pairKey(m[1], m[2]));
  }
  return keys;
}

test("biteradius.sql has no place entered twice", () => {
  const rows = readCurated();
  const exceptions = readExceptions(fs.readFileSync(SQL_PATH, "utf8"));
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
    "Remove one row of each pair, or if they really are two places add to biteradius.sql:\n" +
    "  -- not-a-duplicate: Name A | Name B");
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
