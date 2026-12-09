// User-curated locations: a SEPARATE database from the creator's read-only biteradius.db.
//
// Every row is keyed by a single ownerId string ("d_<hash>" for a device cookie, later "u_<sub>" if
// Cognito sign-in is added), so the identity source can change without touching the data.
//
// Two interchangeable adapters with the same async interface:
//   USER_STORE=postgres (default) table user_locations in the shared pg Pool (DATABASE_URL). Used on ECS (RDS).
//   USER_STORE=dynamodb DynamoDB table USER_TABLE (default biteradius-user-locations), partition key
//                       ownerId, sort key locationId. Not used by the current deploy;
//                       deploy/05-setup-dynamodb.sh creates the table and the task role.
// (A SQLite adapter exists below but is commented out; USER_STORE=sqlite throws a clear error.)
//
// Items use the same camelCase field names as /api/locations:
//   { ownerId, locationId, name, cuisine, priceLevel, lat, lng, address, neighbourhood,
//     signatureDish, visibility: "public"|"private", createdAt, approved, staged }
//
// A public spot is shown to other users only once approved. New rows have no approval.
// Moderation states of a public spot (the admin page, server/admin.js):
//   waiting for review  staged false, approved false
//   ready to push       staged true,  approved false
//   live                staged false, approved true
// The admin methods (listQueue, setStaged, publishStaged, clearStaged, adminRemove) only ever
// touch public spots that are not live, and address them by locationId alone.
const fs = require("fs");
const path = require("path");

// ---------------------------------------------------------------------------
// PostgreSQL (shares the pg Pool created in server.js)
// ---------------------------------------------------------------------------
function createPostgresStore(pool) {
  // Tables are created once, lazily, and every method waits for that to finish.
  const ready = (async () => {
    await pool.query(`
      CREATE TABLE IF NOT EXISTS user_locations (
        owner_id        TEXT             NOT NULL,
        location_id     TEXT             NOT NULL PRIMARY KEY,
        name            TEXT             NOT NULL,
        cuisine         TEXT             NOT NULL,
        price_level     TEXT             NOT NULL CHECK (price_level IN ('$', '$$', '$$$')),
        latitude        DOUBLE PRECISION NOT NULL,
        longitude       DOUBLE PRECISION NOT NULL,
        address         TEXT             NOT NULL DEFAULT '',
        neighbourhood   TEXT             NOT NULL DEFAULT '',
        signature_dish  TEXT             NOT NULL DEFAULT '',
        visibility      TEXT             NOT NULL CHECK (visibility IN ('public', 'private')),
        created_at      TEXT             NOT NULL,
        -- Moderation: set to TRUE by hand to show a public row to other users
        approved        BOOLEAN          NOT NULL DEFAULT FALSE
      )`);
    // Added with the admin page: accepted by the admin, waiting for Upload. If this fails (for example
    // the DB user does not own the table), only the admin writes break; user spots keep working.
    try {
      await pool.query(
        "ALTER TABLE user_locations ADD COLUMN IF NOT EXISTS staged BOOLEAN NOT NULL DEFAULT FALSE"
      );
    } catch (err) {
      console.error("Could not add the staged column; the admin page will fail until it exists:", err.message);
    }
    await pool.query(
      "CREATE INDEX IF NOT EXISTS idx_user_locations_owner ON user_locations(owner_id)"
    );
  })();
  ready.catch(err => console.error("Failed to initialise user_locations table:", err));

  const toItem = r => ({
    ownerId: r.owner_id, locationId: r.location_id, name: r.name, cuisine: r.cuisine,
    priceLevel: r.price_level, lat: Number(r.latitude), lng: Number(r.longitude),
    address: r.address, neighbourhood: r.neighbourhood, signatureDish: r.signature_dish,
    visibility: r.visibility, createdAt: r.created_at, approved: r.approved === true,
    staged: r.staged === true
  });

  // Public spots that are not live yet: the only rows the admin methods may change
  const QUEUE = "visibility = 'public' AND approved = FALSE";

  return {
    kind: "postgres",

    async put(item) {
      await ready;
      await pool.query(
        `INSERT INTO user_locations
           (owner_id, location_id, name, cuisine, price_level, latitude, longitude,
            address, neighbourhood, signature_dish, visibility, created_at)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)`,
        [item.ownerId, item.locationId, item.name, item.cuisine, item.priceLevel,
         item.lat, item.lng, item.address, item.neighbourhood, item.signatureDish,
         item.visibility, item.createdAt]
      );
    },

    async listMine(ownerId) {
      await ready;
      const { rows } = await pool.query(
        "SELECT * FROM user_locations WHERE owner_id = $1 ORDER BY created_at", [ownerId]
      );
      return rows.map(toItem);
    },

    async listOthers(ownerId) {
      await ready;
      const { rows } = await pool.query(
        `SELECT * FROM user_locations
         WHERE visibility = 'public' AND owner_id <> $1 AND approved = TRUE
         ORDER BY created_at`, [ownerId || ""]
      );
      return rows.map(toItem);
    },

    async countPending() {
      await ready;
      const { rows } = await pool.query(
        `SELECT COUNT(*) AS n FROM user_locations
         WHERE visibility = 'public' AND approved = FALSE`
      );
      return Number(rows[0].n); // COUNT(*) comes back as a string in pg
    },

    // The owner is part of the WHERE clause, so nobody can delete someone else's row
    async remove(ownerId, locationId) {
      await ready;
      const r = await pool.query(
        "DELETE FROM user_locations WHERE owner_id = $1 AND location_id = $2",
        [ownerId, locationId]
      );
      return r.rowCount > 0;
    },

    // ----- Admin -----
    async listQueue() {
      await ready;
      const { rows } = await pool.query(
        `SELECT * FROM user_locations WHERE ${QUEUE} ORDER BY created_at`
      );
      return rows.map(toItem);
    },

    async setStaged(locationId, staged) {
      await ready;
      const r = await pool.query(
        `UPDATE user_locations SET staged = $2 WHERE location_id = $1 AND ${QUEUE}`,
        [locationId, staged === true]
      );
      return r.rowCount > 0;
    },

    // One statement, so it is all or nothing
    async publishStaged() {
      await ready;
      const r = await pool.query(
        `UPDATE user_locations SET approved = TRUE, staged = FALSE WHERE staged = TRUE AND ${QUEUE}`
      );
      return r.rowCount;
    },

    async clearStaged() {
      await ready;
      const r = await pool.query(
        `UPDATE user_locations SET staged = FALSE WHERE staged = TRUE AND ${QUEUE}`
      );
      return r.rowCount;
    },

    // Reject: the spot leaves the queue but stays with its owner, as a private spot
    async adminRemove(locationId) {
      await ready;
      const r = await pool.query(
        `UPDATE user_locations SET visibility = 'private', staged = FALSE
         WHERE location_id = $1 AND ${QUEUE}`, [locationId]
      );
      return r.rowCount > 0;
    }
  };
}

// ---------------------------------------------------------------------------
// SQLite (local development only)
// ---------------------------------------------------------------------------
/*function createSqliteStore(dbPath) {
  const { DatabaseSync } = require("node:sqlite");
  fs.mkdirSync(path.dirname(dbPath), { recursive: true });
  const db = new DatabaseSync(dbPath);
  db.exec(`
    PRAGMA journal_mode = WAL;
    CREATE TABLE IF NOT EXISTS user_locations (
      owner_id        TEXT    NOT NULL,
      location_id     TEXT    NOT NULL PRIMARY KEY,
      name            TEXT    NOT NULL,
      cuisine         TEXT    NOT NULL,
      price_level     TEXT    NOT NULL CHECK (price_level IN ('$', '$$', '$$$')),
      latitude        REAL    NOT NULL,
      longitude       REAL    NOT NULL,
      address         TEXT    NOT NULL DEFAULT '',
      neighbourhood   TEXT    NOT NULL DEFAULT '',
      signature_dish  TEXT    NOT NULL DEFAULT '',
      visibility      TEXT    NOT NULL CHECK (visibility IN ('public', 'private')),
      created_at      TEXT    NOT NULL,
      approved        INTEGER NOT NULL DEFAULT 0 CHECK (approved IN (0, 1))
    );
    CREATE INDEX IF NOT EXISTS idx_user_locations_owner ON user_locations(owner_id);
  `);
  if (!db.prepare("PRAGMA table_info(user_locations)").all().some(c => c.name === "approved")) {
    db.exec("ALTER TABLE user_locations ADD COLUMN approved INTEGER NOT NULL DEFAULT 0 CHECK (approved IN (0, 1))");
  }

  const insert = db.prepare(`
    INSERT INTO user_locations (owner_id, location_id, name, cuisine, price_level, latitude, longitude,
      address, neighbourhood, signature_dish, visibility, created_at)
    VALUES (:ownerId, :locationId, :name, :cuisine, :priceLevel, :lat, :lng,
      :address, :neighbourhood, :signatureDish, :visibility, :createdAt)`);
  const mine = db.prepare("SELECT * FROM user_locations WHERE owner_id = ? ORDER BY created_at");
  const others = db.prepare(`SELECT * FROM user_locations
    WHERE visibility = 'public' AND owner_id <> ? AND approved = 1 ORDER BY created_at`);
  const pending = db.prepare(`SELECT COUNT(*) AS n FROM user_locations
    WHERE visibility = 'public' AND approved = 0`);
  const del = db.prepare("DELETE FROM user_locations WHERE owner_id = ? AND location_id = ?");

  const toItem = r => ({
    ownerId: r.owner_id, locationId: r.location_id, name: r.name, cuisine: r.cuisine,
    priceLevel: r.price_level, lat: r.latitude, lng: r.longitude, address: r.address,
    neighbourhood: r.neighbourhood, signatureDish: r.signature_dish, visibility: r.visibility,
    createdAt: r.created_at, approved: r.approved === 1
  });

  return {
    kind: `sqlite (${dbPath})`,
    async put(item) { insert.run(item); },
    async listMine(ownerId) { return mine.all(ownerId).map(toItem); },
    async listOthers(ownerId) { return others.all(ownerId || "").map(toItem); },
    async countPending() { return pending.get().n; },
    async remove(ownerId, locationId) { return del.run(ownerId, locationId).changes > 0; }
  };
}
*/
// ---------------------------------------------------------------------------
// DynamoDB (unchanged)
// ---------------------------------------------------------------------------
function createDynamoStore(table) {
  const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
  const { DynamoDBDocumentClient, PutCommand, QueryCommand, ScanCommand, DeleteCommand, UpdateCommand } =
    require("@aws-sdk/lib-dynamodb");
  const ddb = DynamoDBDocumentClient.from(new DynamoDBClient({}));

  async function readAll(Command, input) {
    const items = []; let key;
    do {
      const r = await ddb.send(new Command({ TableName: table, ...input, ExclusiveStartKey: key }));
      items.push(...(r.Items || [])); key = r.LastEvaluatedKey;
    } while (key);
    return items.sort((a, b) => a.createdAt.localeCompare(b.createdAt));
  }

  // Public spots that are not live yet ("approved" absent means not approved)
  const QUEUE = "visibility = :p AND (attribute_not_exists(approved) OR approved <> :t)";
  const QUEUE_VALUES = { ":p": "public", ":t": true };
  const queue = (extra = "", values = {}) => readAll(ScanCommand, {
    FilterExpression: QUEUE + extra, ExpressionAttributeValues: { ...QUEUE_VALUES, ...values }
  });
  const stagedQueue = () => queue(" AND staged = :s", { ":s": true });
  // The admin knows only locationId, and the key needs ownerId: find it with a Scan
  // (fine at class scale, like listOthers)
  const findQueued = async locationId => (await queue(" AND locationId = :id", { ":id": locationId }))[0];
  // Not atomic: a failure halfway leaves the rest unchanged, and the count says how many were done
  async function updateEach(items, update, values) {
    let n = 0;
    for (const { ownerId, locationId } of items) {
      await ddb.send(new UpdateCommand({
        TableName: table, Key: { ownerId, locationId },
        UpdateExpression: update, ExpressionAttributeValues: values
      }));
      n++;
    }
    return n;
  }

  return {
    kind: `dynamodb (${table})`,
    async put(item) { await ddb.send(new PutCommand({ TableName: table, Item: item })); },
    async listMine(ownerId) {
      return readAll(QueryCommand, {
        KeyConditionExpression: "ownerId = :o",
        ExpressionAttributeValues: { ":o": ownerId },
        ConsistentRead: true
      });
    },
    async listOthers(ownerId) {
      return readAll(ScanCommand, {
        FilterExpression: "visibility = :p AND ownerId <> :o AND approved = :t",
        ExpressionAttributeValues: { ":p": "public", ":o": ownerId || "", ":t": true }
      });
    },
    async countPending() {
      return (await readAll(ScanCommand, {
        FilterExpression: "visibility = :p AND (attribute_not_exists(approved) OR approved <> :t)",
        ExpressionAttributeValues: { ":p": "public", ":t": true }
      })).length;
    },
    async remove(ownerId, locationId) {
      const r = await ddb.send(new DeleteCommand({
        TableName: table, Key: { ownerId, locationId }, ReturnValues: "ALL_OLD"
      }));
      return !!r.Attributes;
    },

    // ----- Admin -----
    async listQueue() {
      return (await queue()).map(i => ({ ...i, approved: false, staged: i.staged === true }));
    },
    async setStaged(locationId, staged) {
      const item = await findQueued(locationId);
      if (!item) return false;
      await updateEach([item], "SET staged = :s", { ":s": staged === true });
      return true;
    },
    async publishStaged() {
      return updateEach(await stagedQueue(), "SET approved = :t, staged = :f", { ":t": true, ":f": false });
    },
    async clearStaged() {
      return updateEach(await stagedQueue(), "SET staged = :f", { ":f": false });
    },
    async adminRemove(locationId) {
      const item = await findQueued(locationId);
      if (!item) return false;
      await updateEach([item], "SET visibility = :v, staged = :f", { ":v": "private", ":f": false });
      return true;
    }
  };
}

// createUserStore(pool): pass the pg Pool from server.js.
// USER_STORE = postgres | dynamodb. Default: postgres. (The SQLite adapter is commented out above.)
function createUserStore(pool) {
  const which = (process.env.USER_STORE || "postgres").toLowerCase();
  if (which === "postgres") {
    if (!pool) throw new Error("USER_STORE=postgres needs a pg Pool: createUserStore(pool)");
    return createPostgresStore(pool);
  }
  if (which === "dynamodb") return createDynamoStore(process.env.USER_TABLE || "biteradius-user-locations");
  if (which === "sqlite") {
    throw new Error('USER_STORE=sqlite is no longer supported (its adapter is commented out in user-store.js). Use USER_STORE=postgres with DATABASE_URL set, or USER_STORE=dynamodb.');
  }
  throw new Error(`Unknown USER_STORE "${which}" (use postgres or dynamodb)`);
}

module.exports = { createUserStore };
