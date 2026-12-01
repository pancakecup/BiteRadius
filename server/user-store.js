// User-curated locations: a SEPARATE database from the creator's read-only biteradius.db.
//
// Every row is keyed by a single ownerId string ("d_<hash>" for a device cookie, later "u_<sub>" if
// Cognito sign-in is added), so the identity source can change without touching the data.
//
// Two interchangeable adapters with the same async interface:
//   USER_STORE=sqlite   (default) writable SQLite file, USER_DB_PATH or server/data/user-locations.db.
//                       Good for local runs and Docker with a volume. NOT for ECS: Fargate disks are
//                       ephemeral and not shared between tasks.
//   USER_STORE=dynamodb DynamoDB table USER_TABLE (default biteradius-user-locations), partition key
//                       ownerId, sort key locationId. Needs `npm install @aws-sdk/client-dynamodb
//                       @aws-sdk/lib-dynamodb` and an ECS task role (see handoffs/). Untested.
//
// Items use the same camelCase field names as /api/locations:
//   { ownerId, locationId, name, cuisine, priceLevel, lat, lng, address, neighbourhood,
//     signatureDish, visibility: "public"|"private", createdAt, hidden }
const fs = require("fs");
const path = require("path");

function createSqliteStore(dbPath) {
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
      -- Moderation: set to 1 by hand to hide a row from other users (the owner still sees it)
      hidden          INTEGER NOT NULL DEFAULT 0 CHECK (hidden IN (0, 1))
    );
    CREATE INDEX IF NOT EXISTS idx_user_locations_owner ON user_locations(owner_id);
  `);

  const insert = db.prepare(`
    INSERT INTO user_locations (owner_id, location_id, name, cuisine, price_level, latitude, longitude,
      address, neighbourhood, signature_dish, visibility, created_at)
    VALUES (:ownerId, :locationId, :name, :cuisine, :priceLevel, :lat, :lng,
      :address, :neighbourhood, :signatureDish, :visibility, :createdAt)`);
  const mine = db.prepare("SELECT * FROM user_locations WHERE owner_id = ? ORDER BY created_at");
  const others = db.prepare(`SELECT * FROM user_locations
    WHERE visibility = 'public' AND owner_id <> ? AND hidden = 0 ORDER BY created_at`);
  const del = db.prepare("DELETE FROM user_locations WHERE owner_id = ? AND location_id = ?");

  const toItem = r => ({
    ownerId: r.owner_id, locationId: r.location_id, name: r.name, cuisine: r.cuisine,
    priceLevel: r.price_level, lat: r.latitude, lng: r.longitude, address: r.address,
    neighbourhood: r.neighbourhood, signatureDish: r.signature_dish, visibility: r.visibility,
    createdAt: r.created_at, hidden: r.hidden === 1
  });

  return {
    kind: `sqlite (${dbPath})`,
    async put(item) { insert.run(item); },
    async listMine(ownerId) { return mine.all(ownerId).map(toItem); },
    async listOthers(ownerId) { return others.all(ownerId || "").map(toItem); },
    // The owner is part of the WHERE clause, so nobody can delete someone else's row
    async remove(ownerId, locationId) { return del.run(ownerId, locationId).changes > 0; }
  };
}

function createDynamoStore(table) {
  let sdk, lib;
  try {
    sdk = require("@aws-sdk/client-dynamodb");
    lib = require("@aws-sdk/lib-dynamodb");
  } catch {
    throw new Error("USER_STORE=dynamodb needs: npm install @aws-sdk/client-dynamodb @aws-sdk/lib-dynamodb");
  }
  const { PutCommand, QueryCommand, ScanCommand, DeleteCommand } = lib;
  const ddb = lib.DynamoDBDocumentClient.from(new sdk.DynamoDBClient({}));

  return {
    kind: `dynamodb (${table})`,
    async put(item) { await ddb.send(new PutCommand({ TableName: table, Item: item })); },

    async listMine(ownerId) {
      const items = []; let key;
      do {
        const r = await ddb.send(new QueryCommand({
          TableName: table,
          KeyConditionExpression: "ownerId = :o",
          ExpressionAttributeValues: { ":o": ownerId },
          ExclusiveStartKey: key
        }));
        items.push(...(r.Items || [])); key = r.LastEvaluatedKey;
      } while (key);
      return items;
    },

    // A Scan is fine at class scale; add a GSI on visibility if the table grows
    async listOthers(ownerId) {
      const items = []; let key;
      do {
        const r = await ddb.send(new ScanCommand({
          TableName: table,
          FilterExpression: "visibility = :p AND ownerId <> :o AND (attribute_not_exists(hidden) OR hidden = :f)",
          ExpressionAttributeValues: { ":p": "public", ":o": ownerId || "", ":f": false },
          ExclusiveStartKey: key
        }));
        items.push(...(r.Items || [])); key = r.LastEvaluatedKey;
      } while (key);
      return items;
    },

    async remove(ownerId, locationId) {
      const r = await ddb.send(new DeleteCommand({
        TableName: table, Key: { ownerId, locationId }, ReturnValues: "ALL_OLD"
      }));
      return !!r.Attributes;
    }
  };
}

function createUserStore() {
  const which = (process.env.USER_STORE || "sqlite").toLowerCase();
  if (which === "dynamodb") return createDynamoStore(process.env.USER_TABLE || "biteradius-user-locations");
  if (which === "sqlite") {
    return createSqliteStore(process.env.USER_DB_PATH || path.join(__dirname, "data", "user-locations.db"));
  }
  throw new Error(`Unknown USER_STORE "${which}" (use sqlite or dynamodb)`);
}

module.exports = { createUserStore };
