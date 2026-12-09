// Admin page and API: moderate shared user spots and see whether the service is healthy.
// Design: handoffs/BiteRadius_AdminPage_Handoff.md.
//
// Off unless ADMIN_PASSWORD is set: then /admin and /api/admin/* fall through to the normal 404.
// Login is HTTP Basic auth (any user name, the password must match). It is only safe over HTTPS,
// which the AWS load balancer provides.
//
// Spot states (see user-store.js): waiting for review -> Accept -> ready to push -> Upload -> live.
// Live spots are not shown here; taking one down is a database job (README "Approving shared spots").
const crypto = require("crypto");
const express = require("express");
const path = require("path");
const { samePlace } = require("./same-place");
const { wrap, sameOrigin } = require("./http-utils");

// The page lives outside site/ so express.static can never serve it without the login
const ADMIN_DIR = path.join(__dirname, "admin");
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const MAX_FAILED_LOGINS = 5;          // per IP, per minute
const FAILED_LOGIN_WINDOW_MS = 60 * 1000;

const sha256 = s => crypto.createHash("sha256").update(String(s)).digest();

// The password from "Authorization: Basic base64(user:password)", or null
function basicPassword(req) {
  const m = /^Basic\s+([A-Za-z0-9+/=]+)$/i.exec(req.get("authorization") || "");
  if (!m) return null;
  const decoded = Buffer.from(m[1], "base64").toString("utf8");
  const i = decoded.indexOf(":");
  return i < 0 ? null : decoded.slice(i + 1);
}

// Basic auth check. Only wrong passwords count towards the limit: a browser's first request,
// which has no credentials yet, does not.
function adminAuth(password) {
  const expected = sha256(password); // equal-length digests for timingSafeEqual
  const failures = new Map();        // ip -> { start, n }

  return (req, res, next) => {
    const now = Date.now();
    let f = failures.get(req.ip);
    if (f && now - f.start >= FAILED_LOGIN_WINDOW_MS) { failures.delete(req.ip); f = null; }
    if (f && f.n >= MAX_FAILED_LOGINS) {
      res.set("Retry-After", String(Math.ceil((f.start + FAILED_LOGIN_WINDOW_MS - now) / 1000)));
      return res.status(429).json({ error: "Too many failed logins. Try again in a minute." });
    }

    const given = basicPassword(req);
    if (given !== null && crypto.timingSafeEqual(sha256(given), expected)) return next();

    if (given !== null) {
      if (failures.size > 5000) {
        for (const [k, v] of failures) if (now - v.start >= FAILED_LOGIN_WINDOW_MS) failures.delete(k);
      }
      if (!f) { f = { start: now, n: 0 }; failures.set(req.ip, f); }
      f.n++;
    }
    res.set("WWW-Authenticate", 'Basic realm="BiteRadius admin", charset="UTF-8"');
    res.status(401).json({ error: "Admin login required" });
  };
}

// What the page may see of a queued spot: never the ownerId
function shapeQueued(r, curated) {
  const twin = curated.find(c => samePlace(r, c));
  return {
    id: r.locationId, name: r.name, cuisine: r.cuisine, priceLevel: r.priceLevel,
    signatureDish: r.signatureDish || "", address: r.address || "", neighbourhood: r.neighbourhood || "",
    lat: r.lat, lng: r.lng, createdAt: r.createdAt,
    samePlaceAs: twin ? twin.name : null
  };
}

// userStore: see user-store.js. getCuratedLocations(): the team picks, for the same-place warning.
// health: from health.js. password: ADMIN_PASSWORD (unset or empty turns the admin off).
function createAdminRouter({ userStore, getCuratedLocations, health, password }) {
  const router = express.Router();
  const ADMIN_PATHS = ["/admin", "/api/admin"];

  router.use(ADMIN_PATHS, (req, res, next) => {
    if (!password) return next("router"); // off: carry on to the normal 404
    res.set("Cache-Control", "no-store");
    next();
  });
  router.use(ADMIN_PATHS, adminAuth(password || ""));
  // Browsers resend Basic credentials on cross-site requests, so every write must be same-origin
  router.use("/api/admin", (req, res, next) => (req.method === "GET" ? next() : sameOrigin(req, res, next)));

  // ----- Page -----
  router.get("/admin", (_req, res) => res.sendFile(path.join(ADMIN_DIR, "admin.html")));
  router.get("/admin/admin.js", (_req, res) => res.sendFile(path.join(ADMIN_DIR, "admin.js")));

  // ----- Queue -----
  router.get("/api/admin/queue", wrap(async (_req, res) => {
    const [queue, curated] = await Promise.all([userStore.listQueue(), getCuratedLocations()]);
    res.json({
      staged: queue.filter(r => r.staged).map(r => shapeQueued(r, curated)),
      waiting: queue.filter(r => !r.staged).map(r => shapeQueued(r, curated))
    });
  }));

  // Accept (waiting -> ready to push), Move back (ready to push -> waiting), Reject (back to private for its owner)
  const oneSpot = action => wrap(async (req, res) => {
    const done = UUID_RE.test(req.params.id) && await action(req.params.id);
    if (!done) return res.status(404).json({ error: "That spot is no longer in the queue" });
    res.status(204).end();
  });
  router.post("/api/admin/spots/:id/accept", oneSpot(id => userStore.setStaged(id, true)));
  router.post("/api/admin/spots/:id/unstage", oneSpot(id => userStore.setStaged(id, false)));
  router.delete("/api/admin/spots/:id", oneSpot(id => userStore.adminRemove(id)));

  // Upload: every staged spot goes live. Clear queue: every staged spot back to review.
  router.post("/api/admin/upload", wrap(async (_req, res) => {
    res.json({ count: await userStore.publishStaged() });
  }));
  router.post("/api/admin/clear", wrap(async (_req, res) => {
    res.json({ count: await userStore.clearStaged() });
  }));

  // ----- Health -----
  router.get("/api/admin/health", wrap(async (_req, res) => res.json(await health.check())));

  return router;
}

module.exports = { createAdminRouter };
