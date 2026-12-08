// Express helpers shared by server.js and admin.js.

// Passes errors from async route handlers to Express
const wrap = fn => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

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

module.exports = { wrap, sameOrigin, rateLimit };
