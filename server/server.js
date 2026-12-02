const express = require("express");
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");
const { DatabaseSync } = require("node:sqlite");
const { buildDb } = require("./build-db");
const { createUserStore } = require("./user-store");
const { samePlace } = require("./same-place");

const app = express();
// Behind a load balancer (AWS), set TRUST_PROXY=1 so req.secure and req.ip use X-Forwarded-*.
// Left off locally, so a client cannot fake its IP for the rate limiter.
if (process.env.TRUST_PROXY) app.set("trust proxy", Number(process.env.TRUST_PROXY) || process.env.TRUST_PROXY);

// Works both in the Docker image (/app/server.js + /app/site) and in the repo (server/ + site/).
const SITE_DIR = [path.join(__dirname, "site"), path.join(__dirname, "..", "site")]
  .find(p => fs.existsSync(p));
if (!SITE_DIR) throw new Error("Could not find the site/ folder");

const SQL_PATH = path.join(__dirname, "data", "biteradius.sql");
const DB_PATH = process.env.DB_PATH || path.join(__dirname, "data", "biteradius.db");

// Local development: build the database from the .sql file if it doesn't exist yet.
// (In Docker the database is built at image build time.)
if (!fs.existsSync(DB_PATH) && fs.existsSync(SQL_PATH)) {
  console.log(`Building ${DB_PATH} from ${SQL_PATH}`);
  buildDb(SQL_PATH, DB_PATH);
}

// Read-only: the database is seed data shipped with the image.
const db = new DatabaseSync(DB_PATH, { readOnly: true });

const listLocations = db.prepare(`
  SELECT location_id, name, cuisine, latitude, longitude, address, neighbourhood,
         price_level, visited, signature_dish, dish_image, rating, maps_url,
         notes, source
  FROM v_locations
  ORDER BY location_id
`);

const toSpot = r => ({
  id: r.location_id,
  name: r.name,
  cuisine: r.cuisine,
  lat: r.latitude,
  lng: r.longitude,
  address: r.address,
  neighbourhood: r.neighbourhood,
  priceLevel: r.price_level,
  visited: r.visited === 1,
  signatureDish: r.signature_dish,
  dishImage: r.dish_image,
  rating: r.rating,
  mapsUrl: r.maps_url,
  notes: r.notes,
  source: r.source === "community" ? "community" : "curated"
});

// ---------- Config from environment variables ----------
// Changing these on the running service (see deploy/set-config.sh) is the "live config update".
function config() {
  const tag = process.env.IMAGE_TAG || "dev";
  return {
    // 80 m/min (4.8 km/h): urban-planning "5-minute walk = 400 m" rule, near typical adult pace of ~1.3 m/s
    walkMetersPerMin: Number(process.env.WALK_M_PER_MIN || 80),
    detourFactor: Number(process.env.DETOUR_FACTOR || 1.3),
    bannerText: process.env.BANNER_TEXT || "",
    // Show a short commit SHA instead of the full 40 characters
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

// ---------- All locations (small dataset, so one call is fine) ----------
app.get("/api/locations", (_req, res) => {
  try {
    const locations = listLocations.all().map(toSpot);
    res.set("Cache-Control", "no-cache");
    res.json({ count: locations.length, locations });
  } catch (err) {
    console.error("Database error:", err);
    res.status(500).json({ error: "Could not read locations" });
  }
});

// =====================================================================================
// User-curated locations (separate database, see user-store.js)
// =====================================================================================
const userStore = createUserStore();
console.log(`User locations store: ${userStore.kind}`);
// The browser's service-area polygon, reused so the server enforces the same boundary
const { insideArea } = require(path.join(SITE_DIR, "js", "boundary.js"));

const MAX_SPOTS_PER_OWNER = 50;
// A new cookie gets a new owner, so the per-owner limit cannot stop a script. This bounds the
// queue a moderator has to clear.
const MAX_PENDING_SPOTS = 100;
const DUPLICATE_RADIUS_M = 25;   // the same owner cannot save the same name twice this close
const SUGGEST_RADIUS_M = 75;     // name suggestions for a dropped pin
const CUISINES = new Set(db.prepare("SELECT name FROM cuisines").all().map(r => r.name));
const PRICE_LEVELS = ["$", "$$", "$$$"];

// Straight-line distance in metres (same formula as distanceM in site/js/util.js)
function distanceM(lat1, lng1, lat2, lng2) {
  const R = 6371000, rad = Math.PI / 180;
  const dLat = (lat2 - lat1) * rad, dLng = (lng2 - lng1) * rad;
  const h = Math.sin(dLat / 2) ** 2 +
            Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}

// Express 4 does not catch rejected promises, so async handlers go through this
const wrap = fn => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

// ---------- Identity: an anonymous device cookie ----------
// The cookie holds a random 256-bit token. Only a hash of it is stored (as ownerId), so a leaked
// database cannot be turned back into working cookies. No passwords, no server sessions.
const COOKIE = "br_device";
const hashToken = t => "d_" + crypto.createHash("sha256").update(t).digest("hex").slice(0, 32);

function readCookie(req, name) {
  for (const part of (req.headers.cookie || "").split(";")) {
    const i = part.indexOf("=");
    if (i > 0 && part.slice(0, i).trim() === name) return part.slice(i + 1).trim();
  }
  return "";
}

// Reads the cookie if present; never creates one on a plain page view
function identify(req, _res, next) {
  const t = readCookie(req, COOKIE);
  req.ownerId = /^[A-Za-z0-9_-]{43}$/.test(t) ? hashToken(t) : null;
  next();
}

// Creates the cookie on the first save
function requireOwner(req, res, next) {
  if (!req.ownerId) {
    const t = crypto.randomBytes(32).toString("base64url");
    res.cookie(COOKIE, t, {
      httpOnly: true, secure: req.secure, sameSite: "lax", path: "/",
      maxAge: 1000 * 60 * 60 * 24 * 730 // two years
    });
    req.ownerId = hashToken(t);
  }
  next();
}

// ---------- CSRF defence for writes ----------
// SameSite=Lax already keeps the cookie off cross-site POST/DELETE. On top of that, reject requests
// whose Origin or Sec-Fetch-Site says they came from another site.
function sameOrigin(req, res, next) {
  const origin = req.get("origin");
  let ok = req.get("sec-fetch-site") !== "cross-site";
  if (ok && origin) {
    try { ok = new URL(origin).host === req.get("host"); } catch { ok = false; }
  }
  if (!ok) return res.status(403).json({ error: "Forbidden" });
  next();
}

// JSON only: a plain HTML form cannot send application/json without a CORS preflight
function jsonOnly(req, res, next) {
  if (!req.is("application/json")) return res.status(415).json({ error: "Send JSON" });
  next();
}

// ---------- Small in-memory rate limiter (per task; good enough for a demo) ----------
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

// What the browser sees. ownerId is never sent; visibility, approval and createdAt only to the owner.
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

// Other users' spots that repeat a curated spot are left out, so the map shows the place once.
// The owner still sees theirs under "mine". The curated database is read-only, so read it once.
let curatedForMatching;
function withoutCuratedRepeats(others) {
  curatedForMatching ??= listLocations.all().map(toSpot);
  return others.filter(r => !curatedForMatching.some(c => samePlace(r, c)));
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
// Spots within SUGGEST_RADIUS_M from all three sources, ordered: the caller's own, the creator's,
// then other users' public spots; nearest first within each. One entry per name.
const SOURCE_RANK = { mine: 0, creator: 1, others: 2 };

app.get("/api/name-suggestions", readLimit, wrap(async (req, res) => {
  const lat = Number(req.query.lat), lng = Number(req.query.lng);
  if (!Number.isFinite(lat) || !Number.isFinite(lng) || !insideArea(lat, lng)) {
    return res.status(400).json({ error: "lat and lng must be inside the service area" });
  }
  const [mine, others] = await Promise.all([
    req.ownerId ? userStore.listMine(req.ownerId) : [],
    userStore.listOthers(req.ownerId).then(withoutCuratedRepeats)
  ]);
  const candidates = [
    ...mine.map(r => shapeUserSpot(r, "mine")),
    ...listLocations.all().map(toSpot).map(s => ({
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

// ---------- Errors (bad JSON, body too large, store failures) as JSON, never a stack trace ----------
app.use((err, req, res, _next) => {
  const status = err.status || err.statusCode || 500;
  if (status >= 500) console.error(`${req.method} ${req.path} failed:`, err);
  const msg = status === 413 ? "Request too large" : status < 500 ? "Bad request" : "Server error";
  res.status(status).json({ error: msg });
});

const port = process.env.PORT || 8080;
app.listen(port, () => console.log(`BiteRadius listening on ${port}`));
