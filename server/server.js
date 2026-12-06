const express = require("express");
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");
const { Pool } = require("pg");
const { createUserStore } = require("./user-store");
const { samePlace } = require("./same-place");

const app = express();
// Behind a load balancer (AWS), set TRUST_PROXY=1 so req.secure and req.ip use X-Forwarded-*.
if (process.env.TRUST_PROXY) app.set("trust proxy", Number(process.env.TRUST_PROXY) || process.env.TRUST_PROXY);

// Works both in the Docker image (/app/server.js + /app/site) and in the repo (server/ + site/).
const SITE_DIR = [path.join(__dirname, "site"), path.join(__dirname, "..", "site")]
  .find(p => fs.existsSync(p));
if (!SITE_DIR) throw new Error("Could not find the site/ folder");

// ---------- PostgreSQL (AWS RDS) ----------
// DATABASE_URL is injected by ECS from Secrets Manager. Never hard-code it in this file.
if (!process.env.DATABASE_URL) {
  throw new Error("DATABASE_URL is not set. Example: postgres://user:password@host:5432/dbname");
}
// Remove any sslmode=... from the URL so it can't override the ssl option below
const dbUrl = process.env.DATABASE_URL
  .replace(/([?&])sslmode=[^&]*&?/, "$1")
  .replace(/[?&]$/, "");

// SSL is on for RDS hosts, or when DB_SSL=1. A local Postgres usually has no SSL.
const useSsl = process.env.DB_SSL === "1" || /rds\.amazonaws\.com/.test(dbUrl);

// Verify against Amazon's CA bundle when it is in the image. If it can't be read, still
// encrypt the connection (without verifying) instead of crashing.
const caPath = path.join(__dirname, "certs", "rds-ca.pem");
let ssl = false;
if (useSsl) {
  try {
    ssl = { ca: fs.readFileSync(caPath), rejectUnauthorized: true };
  } catch (err) {
    console.warn(`RDS CA bundle not readable (${err.code}); using encrypted connection without verification`);
    ssl = { rejectUnauthorized: false };
  }
}

const pool = new Pool({ connectionString: dbUrl, ssl });
// Without this handler an idle-connection error can crash the whole process.
pool.on("error", err => console.error("Idle PG client error:", err));

const LIST_LOCATIONS_SQL = `
  SELECT location_id, name, cuisine, latitude, longitude, address, neighbourhood,
         price_level, visited, signature_dish, dish_image, rating, maps_url,
         source
  FROM v_locations
  ORDER BY location_id
`;

const toSpot = r => ({
  id: r.location_id,
  name: r.name,
  cuisine: r.cuisine,
  lat: Number(r.latitude),
  lng: Number(r.longitude),
  address: r.address,
  neighbourhood: r.neighbourhood,
  priceLevel: r.price_level,
  visited: r.visited === 1 || r.visited === true,
  signatureDish: r.signature_dish,
  dishImage: r.dish_image,
  rating: r.rating !== null ? Number(r.rating) : null,
  mapsUrl: r.maps_url,
  source: r.source === "community" ? "community" : "curated"
});

async function getCuratedLocations() {
  const { rows } = await pool.query(LIST_LOCATIONS_SQL);
  return rows.map(toSpot);
}

// ---------- Config from environment variables ----------
function config() {
  const tag = process.env.IMAGE_TAG || "dev";
  return {
    walkMetersPerMin: Number(process.env.WALK_M_PER_MIN || 80),
    detourFactor: Number(process.env.DETOUR_FACTOR || 1.3),
    bannerText: process.env.BANNER_TEXT || "",
    version: /^[0-9a-f]{40}$/.test(tag) ? tag.slice(0, 7) : tag
  };
}

// ---------- Health check ----------
app.get("/healthz", (_req, res) => res.send("ok"));

// ---------- Config ----------
app.get("/api/config", (_req, res) => {
  res.set("Cache-Control", "no-store");
  res.json(config());
});

// ---------- All locations (from PostgreSQL) ----------
app.get("/api/locations", async (_req, res) => {
  try {
    const locations = await getCuratedLocations();
    res.set("Cache-Control", "no-cache");
    res.json({ count: locations.length, locations });
  } catch (err) {
    console.error("Database error:", err);
    res.status(500).json({ error: "Could not read locations" });
  }
});

// =====================================================================================
// User-curated locations (see user-store.js: postgres by default, or dynamodb)
// =====================================================================================
const userStore = createUserStore(pool);
console.log(`User locations store: ${userStore.kind}`);
const { insideArea } = require(path.join(SITE_DIR, "js", "boundary.js"));

const MAX_SPOTS_PER_OWNER = 50;
const MAX_PENDING_SPOTS = 100;
const DUPLICATE_RADIUS_M = 25;
const SUGGEST_RADIUS_M = 75;

// Cuisine list is loaded from the database at startup, and reloaded if it is ever empty.
let CUISINES = new Set();
async function loadCuisines() {
  const { rows } = await pool.query("SELECT name FROM cuisines");
  CUISINES = new Set(rows.map(r => r.name));
}
loadCuisines().catch(err => console.error("Failed to load cuisines:", err));

const PRICE_LEVELS = ["$", "$$", "$$$"];

function distanceM(lat1, lng1, lat2, lng2) {
  const R = 6371000, rad = Math.PI / 180;
  const dLat = (lat2 - lat1) * rad, dLng = (lng2 - lng1) * rad;
  const h = Math.sin(dLat / 2) ** 2 +
            Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}

const wrap = fn => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

// ---------- Identity: an anonymous device cookie ----------
const COOKIE = "br_device";
const hashToken = t => "d_" + crypto.createHash("sha256").update(t).digest("hex").slice(0, 32);

function readCookie(req, name) {
  for (const part of (req.headers.cookie || "").split(";")) {
    const i = part.indexOf("=");
    if (i > 0 && part.slice(0, i).trim() === name) return part.slice(i + 1).trim();
  }
  return "";
}

function identify(req, _res, next) {
  const t = readCookie(req, COOKIE);
  req.ownerId = /^[A-Za-z0-9_-]{43}$/.test(t) ? hashToken(t) : null;
  next();
}

function requireOwner(req, res, next) {
  if (!req.ownerId) {
    const t = crypto.randomBytes(32).toString("base64url");
    res.cookie(COOKIE, t, {
      httpOnly: true, secure: req.secure, sameSite: "lax", path: "/",
      maxAge: 1000 * 60 * 60 * 24 * 730
    });
    req.ownerId = hashToken(t);
  }
  next();
}

// ---------- CSRF defence for writes ----------
function sameOrigin(req, res, next) {
  const origin = req.get("origin");
  let ok = req.get("sec-fetch-site") !== "cross-site";
  if (ok && origin) {
    try { ok = new URL(origin).host === req.get("host"); } catch { ok = false; }
  }
  if (!ok) return res.status(403).json({ error: "Forbidden" });
  next();
}

function jsonOnly(req, res, next) {
  if (!req.is("application/json")) return res.status(415).json({ error: "Send JSON" });
  next();
}

// ---------- Small in-memory rate limiter ----------
function rateLimit({ windowMs, max }) {
  const hits = new Map();
  return (req, res, next) => {
    const now = Date.now();
    let h = hits.get(req.ip);
    if (!h || now - h.start >= windowMs) {
      if (hits.size > 5000) for (const [k, v] of hits) if (now - v.start >= windowMs) hits.delete(k);
      h = { start: now, n: 0 };
      hits.set(req.ip, h);
    }
    if (++h.n > max) {
      res.set("Retry-After", String(Math.ceil((h.start + windowMs - now) / 1000)));
      return res.status(429).json({ error: "Too many requests. Try again in a few minutes." });
    }
    next();
  };
}
const writeLimit = rateLimit({ windowMs: 10 * 60 * 1000, max: 30 });
const readLimit = rateLimit({ windowMs: 60 * 1000, max: 120 });

// ---------- Validation ----------
function validateSpot(b) {
  if (!b || typeof b !== "object") return "Bad request";
  const s = (v, max) => (typeof v === "string" ? v.replace(/\s+/g, " ").trim().slice(0, max) : "");
  const lat = Number(b.lat), lng = Number(b.lng);
  const out = {
    name: s(b.name, 80), cuisine: s(b.cuisine, 40), priceLevel: b.priceLevel,
    lat: Math.round(lat * 1e6) / 1e6, lng: Math.round(lng * 1e6) / 1e6,
    address: s(b.address, 120), neighbourhood: s(b.neighbourhood, 60),
    signatureDish: s(b.signatureDish, 80),
    visibility: b.visibility === "public" ? "public" : "private"
  };
  if (!out.name) return "Name is required";
  if (!CUISINES.has(out.cuisine)) return "Unknown cuisine";
  if (!PRICE_LEVELS.includes(out.priceLevel)) return "Price level must be $, $$ or $$$";
  if (!Number.isFinite(lat) || !Number.isFinite(lng) || !insideArea(lat, lng)) {
    return "That location is outside the service area";
  }
  return out;
}

function shapeUserSpot(r, source) {
  const spot = {
    id: r.locationId, source, name: r.name, cuisine: r.cuisine, priceLevel: r.priceLevel,
    lat: r.lat, lng: r.lng, address: r.address || "", neighbourhood: r.neighbourhood || "",
    signatureDish: r.signatureDish || ""
  };
  if (source === "mine") {
    spot.visibility = r.visibility;
    spot.approved = r.approved === true;
    spot.createdAt = r.createdAt;
  }
  return spot;
}

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;

// Filter out other users' spots that duplicate a curated spot
async function withoutCuratedRepeats(others) {
  const curated = await getCuratedLocations();
  return others.filter(r => !curated.some(c => samePlace(r, c)));
}

app.use("/api/user-locations", identify);
app.use("/api/name-suggestions", identify);

// ---------- List: ?include=mine,others (default both) ----------
app.get("/api/user-locations", readLimit, wrap(async (req, res) => {
  const include = new Set(String(req.query.include || "mine,others").split(","));
  const [mine, others] = await Promise.all([
    include.has("mine") && req.ownerId ? userStore.listMine(req.ownerId) : [],
    include.has("others") ? userStore.listOthers(req.ownerId).then(withoutCuratedRepeats) : []
  ]);
  res.set("Cache-Control", "no-store");
  res.json({
    mine: include.has("mine") ? mine.map(r => shapeUserSpot(r, "mine")) : undefined,
    others: include.has("others") ? others.map(r => shapeUserSpot(r, "others")) : undefined
  });
}));

// ---------- Add a spot ----------
app.post("/api/user-locations", sameOrigin, jsonOnly, writeLimit,
  express.json({ limit: "10kb" }), requireOwner, wrap(async (req, res) => {
    // Reload cuisines if the startup load failed or finished late
    if (!CUISINES.size) await loadCuisines();

    const v = validateSpot(req.body);
    if (typeof v === "string") return res.status(400).json({ error: v });

    const mine = await userStore.listMine(req.ownerId);
    if (mine.length >= MAX_SPOTS_PER_OWNER) {
      return res.status(409).json({ error: `You can save up to ${MAX_SPOTS_PER_OWNER} spots. Remove one first.` });
    }
    const dup = mine.find(r => r.name.toLowerCase() === v.name.toLowerCase() &&
      distanceM(r.lat, r.lng, v.lat, v.lng) <= DUPLICATE_RADIUS_M);
    if (dup) return res.status(409).json({ error: `You already saved ${dup.name} here.` });

    if (v.visibility === "public" && (await userStore.countPending()) >= MAX_PENDING_SPOTS) {
      return res.status(409).json({
        error: "Too many spots are waiting for approval. Untick sharing to save this spot privately."
      });
    }

    const item = { ownerId: req.ownerId, locationId: crypto.randomUUID(), ...v,
                   createdAt: new Date().toISOString() };
    await userStore.put(item);

    res.status(201).json({ location: shapeUserSpot(item, "mine") });
  }));

// ---------- Delete one of your own spots ----------
app.delete("/api/user-locations/:id", sameOrigin, writeLimit, wrap(async (req, res) => {
  if (!req.ownerId || !UUID_RE.test(req.params.id)) return res.status(404).json({ error: "Not found" });
  const removed = await userStore.remove(req.ownerId, req.params.id);
  if (!removed) return res.status(404).json({ error: "Not found" });
  res.status(204).end();
}));

// ---------- Name suggestions for a dropped pin ----------
const SOURCE_RANK = { mine: 0, creator: 1, others: 2 };
app.get("/api/name-suggestions", readLimit, wrap(async (req, res) => {
  const lat = Number(req.query.lat), lng = Number(req.query.lng);
  if (!Number.isFinite(lat) || !Number.isFinite(lng) || !insideArea(lat, lng)) {
    return res.status(400).json({ error: "lat and lng must be inside the service area" });
  }
  const [mine, curated, others] = await Promise.all([
    req.ownerId ? userStore.listMine(req.ownerId) : [],
    getCuratedLocations(),
    userStore.listOthers(req.ownerId).then(withoutCuratedRepeats)
  ]);
  const candidates = [
    ...mine.map(r => shapeUserSpot(r, "mine")),
    ...curated.map(s => ({
      id: s.id, source: "creator", creatorSource: s.source, name: s.name, cuisine: s.cuisine,
      priceLevel: s.priceLevel, lat: s.lat, lng: s.lng, address: s.address || "",
      neighbourhood: s.neighbourhood || "", signatureDish: s.signatureDish || ""
    })),
    ...others.map(r => shapeUserSpot(r, "others"))
  ];
  const seen = new Set();
  const suggestions = candidates
    .map(s => ({ ...s, distance: Math.round(distanceM(lat, lng, s.lat, s.lng)) }))
    .filter(s => s.distance <= SUGGEST_RADIUS_M)
    .sort((a, b) => SOURCE_RANK[a.source] - SOURCE_RANK[b.source] || a.distance - b.distance)
    .filter(s => {
      const key = s.name.toLowerCase();
      if (seen.has(key)) return false;
      seen.add(key);
      return true;
    })
    .slice(0, 8);
  res.set("Cache-Control", "no-store");
  res.json({ radius: SUGGEST_RADIUS_M, suggestions });
}));

// ---------- Static site ----------
app.use(express.static(SITE_DIR, {
  setHeaders(res, filePath) {
    if (/\.(html|json|js|css)$/.test(filePath)) res.set("Cache-Control", "no-cache");
    else res.set("Cache-Control", "public, max-age=3600");
  }
}));

// ---------- 404 ----------
app.use((req, res) => {
  if (req.path.startsWith("/api/")) return res.status(404).json({ error: "Not found" });
  const page = path.join(SITE_DIR, "404.html");
  if (fs.existsSync(page)) res.status(404).sendFile(page);
  else res.status(404).send("Not found");
});

// ---------- Errors ----------
app.use((err, req, res, _next) => {
  const status = err.status || err.statusCode || 500;
  if (status >= 500) console.error(`${req.method} ${req.path} failed:`, err);
  const msg = status === 413 ? "Request too large" : status < 500 ? "Bad request" : "Server error";
  res.status(status).json({ error: msg });
});

// ---------- Start ----------
process.on("unhandledRejection", err => console.error("Unhandled rejection:", err));

const port = process.env.PORT || 8080;
app.listen(port, () => console.log(`BiteRadius listening on ${port}`));
