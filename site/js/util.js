// Small helpers shared by the other scripts.

// Small helper: build an element with text (textContent, so data can never inject HTML)
function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined && text !== null) node.textContent = text;
  return node;
}
// Straight-line distance in metres between two lat/lng points
function distanceM(lat1, lng1, lat2, lng2) {
  const R = 6371000, rad = Math.PI / 180;
  const dLat = (lat2 - lat1) * rad, dLng = (lng2 - lng1) * rad;
  const h = Math.sin(dLat / 2) ** 2 +
            Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}
// "fast_food" -> "Fast food"
function humanize(value) {
  const s = String(value).replace(/_/g, " ").trim();
  return s.charAt(0).toUpperCase() + s.slice(1);
}
// Accept only http(s) links (OSM tags are user-edited data, so never trust them blindly)
function safeUrl(value) {
  if (typeof value !== "string" || !value.trim()) return null;
  const raw = value.trim();
  try {
    const u = new URL(/^[a-z][a-z0-9+.-]*:/i.test(raw) ? raw : "https://" + raw);
    return (u.protocol === "https:" || u.protocol === "http:") ? u.href : null;
  } catch {
    return null;
  }
}
// fetch() wrapper for our JSON API. Throws an Error with the server's message and .status.
async function api(method, url, body) {
  const opts = { method, headers: {} };
  if (body !== undefined) {
    opts.headers["Content-Type"] = "application/json";
    opts.body = JSON.stringify(body);
  }
  const res = await fetch(url, opts);
  let data = null;
  if (res.status !== 204) {
    try { data = await res.json(); } catch { /* not JSON */ }
  }
  if (!res.ok) {
    const err = new Error((data && data.error) || `Server returned ${res.status}`);
    err.status = res.status;
    throw err;
  }
  return data;
}
async function copyText(text) {
  try {
    await navigator.clipboard.writeText(text);
    return true;
  } catch {
    return false; // no clipboard permission, or not a secure page
  }
}
function onPress(button, handler) {
  button.addEventListener("click", ev => {
    ev.stopPropagation();
    handler(ev);
  });
}
