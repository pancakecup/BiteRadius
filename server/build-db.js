// Builds the SQLite database file from data/biteradius.sql using Node's built-in SQLite
// (node:sqlite, Node 22.13 or newer), so there is no native module to install or compile.
// Used by the Dockerfile (build stage), by CI (as a validity check), and by server.js
// when the .db file is missing (local development).
const fs = require("fs");
const path = require("path");
const { DatabaseSync } = require("node:sqlite");

function buildDb(
  sqlPath = path.join(__dirname, "data", "biteradius.sql"),
  dbPath = path.join(__dirname, "data", "biteradius.db")
) {
  const sql = fs.readFileSync(sqlPath, "utf8");
  for (const f of [dbPath, dbPath + "-journal"]) fs.rmSync(f, { force: true });

  const db = new DatabaseSync(dbPath);
  let ok = false;
  try {
    db.exec(sql);
    const n = db.prepare("SELECT COUNT(*) AS n FROM locations").get().n;
    ok = true;
    return n;
  } finally {
    db.close();
    if (!ok) fs.rmSync(dbPath, { force: true }); // never leave a half-built database behind
  }
}

module.exports = { buildDb };

if (require.main === module) {
  try {
    const n = buildDb();
    if (n === 0) throw new Error("The database has no locations");
    console.log(`Built database with ${n} locations`);
  } catch (err) {
    console.error("Database build failed:", err.message);
    process.exit(1);
  }
}
