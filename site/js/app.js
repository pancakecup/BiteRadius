// ---------- F1: Leaflet map of Toronto (OpenStreetMap tiles) ----------
// Map is limited to the service area in boundary.js:
// Dufferin St (west), Bloor St (north), Bayview Ave (east).
const areaBounds = L.latLngBounds(BOUNDARY);

const map = L.map("map", { maxBoundsViscosity: 1.0 });
map.fitBounds(areaBounds);
map.setMinZoom(map.getZoom());          // cannot zoom out past the whole area
map.setMaxBounds(areaBounds.pad(0.05)); // cannot pan away from the area

// OpenStreetMap blocks tile requests that arrive without a Referer header (HTTP 403).
// Pages opened from disk (file://) never send one, so for that case only we fall back
// to CARTO's OSM-based tiles. When served over http(s), the real OSM tiles are used.
const OSM_ATTR = '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors';
const servedOverHttp = location.protocol === "http:" || location.protocol === "https:";

if (servedOverHttp) {
  L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
    maxZoom: 19,
    referrerPolicy: "strict-origin-when-cross-origin", // send our origin as the Referer
    attribution: OSM_ATTR
  }).addTo(map);
} else {
  L.tileLayer("https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png", {
    maxZoom: 19,
    subdomains: "abcd",
    attribution: OSM_ATTR + ' &copy; <a href="https://carto.com/attributions">CARTO</a>'
  }).addTo(map);
  console.info("Opened from file://: using CARTO tiles. Serve over http for OpenStreetMap tiles.");
}

// Dashed outline so users can see where the service area ends
L.polygon(BOUNDARY, {
  color: "#DC2626", weight: 2, dashArray: "6 6",
  fillColor: "#F59E0B", fillOpacity: 0.06, interactive: false
}).addTo(map);

// ---------- Map layers: the creator's spots, my spots, other users' spots ----------
// Each source has its own layer group, so a "Show on map" checkbox adds or removes the whole
// group (setupLayerToggles, at the end of this file). The results list follows the same choices.
const spotLayer = L.layerGroup();      // creator's database (curated + community rows), /api/locations
const mineLayer = L.layerGroup();      // spots saved from this device, /api/user-locations
const othersLayer = L.layerGroup();    // other users' shared spots, fetched when the box is ticked
const spotMarkers = new Map();         // id -> Leaflet marker (one map per layer)
const mineMarkers = new Map();
const othersMarkers = new Map();

const GROUPS = {
  creator: { layer: spotLayer,   markers: spotMarkers,   box: "chk-creator", on: true },
  mine:    { layer: mineLayer,   markers: mineMarkers,   box: "chk-mine",    on: true },
  others:  { layer: othersLayer, markers: othersMarkers, box: "chk-others",  on: false }
};
// Result kinds -> layer group. "curated" and "community" both live in the creator's database.
const KIND_GROUP = { curated: "creator", community: "creator", mine: "mine", others: "others" };
const groupOf = kind => GROUPS[KIND_GROUP[kind]];
const isUserKind = kind => kind === "mine" || kind === "others";
const LAYERS_KEY = "biteradius.layers.v1";

// ---------- F2: click the map to set the center pin ----------
const statusEl = document.getElementById("status");
const nearbyEl = document.getElementById("nearby");
let pin = null;

function pinIcon() {
  return L.divIcon({
    className: "pin",
    html: '<span class="pin-dot bounce"></span>',
    iconSize: [28, 28],
    iconAnchor: [14, 28] // tip of the pin sits on the clicked point
  });
}

function showStatus(text, isSet) {
  statusEl.classList.toggle("is-set", isSet);
  statusEl.classList.toggle("is-warn", !isSet && text !== DEFAULT_STATUS);
  statusEl.textContent = text;
}
const DEFAULT_STATUS = "Click the map to drop a pin.";

// ---------- Reverse geocoding: turn coordinates into a street-level label ----------
let geocodeSeq = 0; // ignore stale responses if the user clicks again quickly
let pinGeo = null;  // street and neighbourhood of the current pin (used when the user marks a business)

async function reverseGeocode(latlng) {
  const seq = ++geocodeSeq;
  try {
    const url = "https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=18&accept-language=en" +
                `&lat=${latlng.lat}&lon=${latlng.lng}`;
    const res = await fetch(url);
    if (!res.ok) throw new Error(`Geocoder returned ${res.status}`);
    const data = await res.json();
    if (seq !== geocodeSeq) return; // a newer click happened

    const a = data.address || {};
    const street = [a.house_number, a.road].filter(Boolean).join(" ");
    const area = a.neighbourhood || a.suburb || "";
    const label = [street || a.amenity || a.building || a.road, area].filter(Boolean).join(", ");

    pinGeo = { key: cacheKey(latlng), address: street, neighbourhood: area };
    if (label) showStatus(`Pin set near ${label}.`, true);
  } catch (err) {
    console.warn("Reverse geocoding failed, keeping coordinates:", err);
  }
}

// ---------- Business under the pin (OpenStreetMap data via the Overpass API) ----------
// The map tiles are only pictures, so a business drawn on them cannot be clicked. Instead, each
// time a pin is dropped we ask Overpass which named businesses OpenStreetMap has near that point.
// ONE request feeds two places: the "Closest business" line in the side panel and a click card
// (popup) on the map. The browser calls Overpass directly, so the container, IAM roles and
// pipeline need no changes.
const NEARBY_RADIUS_M = 60;            // how far from the pin to look
const LOOKUP_KEYS = ["amenity", "shop", "office", "craft", "tourism"];
const OVERPASS_ENDPOINTS = [
  "https://overpass-api.de/api/interpreter",
  "https://overpass.kumi.systems/api/interpreter",
  "https://maps.mail.ru/osm/tools/overpass/api/interpreter"
];
const ENDPOINT_TIMEOUT_MS = 8000;      // give up on a slow server and try the next one
const CACHE_MAX = 200;

const lookupCache = new Map();         // "lat,lng" (about 11 m grid) -> ranked features
let lookupSeq = 0;                     // ignore answers from clicks that are no longer current
let lookupCtrl = null;                 // lets a newer click cancel the request in flight
let lookupPopup = null;

const cacheKey = ll => `${ll.lat.toFixed(4)},${ll.lng.toFixed(4)}`;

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

// Ask Overpass for named businesses near the point. Returns the raw elements, or null if a newer
// click replaced this lookup. Throws if every server failed.
async function queryOverpass(latlng, seq) {
  // One simple filter per tag key. This is lighter for the server than a regex over all tag keys,
  // which matters in dense areas like Kensington Market.
  const around = `(around:${NEARBY_RADIUS_M},${latlng.lat},${latlng.lng})`;
  const query = "[out:json][timeout:10];(" +
    LOOKUP_KEYS.map(k => `nwr${around}["name"]["${k}"];`).join("") +
    ");out center tags 25;";

  let lastErr = null;
  for (const endpoint of OVERPASS_ENDPOINTS) {
    const ctrl = new AbortController();
    lookupCtrl = ctrl;
    const timer = setTimeout(() => ctrl.abort(), ENDPOINT_TIMEOUT_MS);
    try {
      const res = await fetch(endpoint, {
        method: "POST",
        body: "data=" + encodeURIComponent(query),
        headers: { "Content-Type": "application/x-www-form-urlencoded" },
        signal: ctrl.signal
      });
      if (!res.ok) throw new Error(`${endpoint} returned ${res.status}`);
      const json = await res.json();
      return Array.isArray(json.elements) ? json.elements : [];
    } catch (err) {
      if (seq !== lookupSeq) return null; // cancelled by a newer click: not a real failure
      lastErr = err;
      console.warn("Overpass attempt failed:", err.message || err);
    } finally {
      clearTimeout(timer);
    }
  }
  throw lastErr || new Error("All Overpass servers failed");
}

// Turn a raw Overpass element into the small object the card needs
function normalizeFeature(e, from) {
  const t = e.tags || {};
  const lat = e.lat ?? e.center?.lat, lng = e.lon ?? e.center?.lon;
  if (!t.name || !Number.isFinite(lat) || !Number.isFinite(lng)) return null;
  if (!["node", "way", "relation"].includes(e.type)) return null;

  const kindKey = LOOKUP_KEYS.find(k => t[k]);
  const kind = kindKey ? String(t[kindKey]).replace(/_/g, " ") : "";
  return {
    name: t.name,
    kind,                                         // lower case, used in the side-panel line
    category: kind ? humanize(kind) : "Business", // used in the card
    cuisine: t.cuisine ? t.cuisine.split(";").map(humanize).join(", ") : "",
    address: [t["addr:housenumber"], t["addr:street"]].filter(Boolean).join(" "),
    hours: t.opening_hours || "",
    phone: t.phone || t["contact:phone"] || "",
    website: safeUrl(t.website || t["contact:website"]),
    osmUrl: `https://www.openstreetmap.org/${e.type}/${e.id}`,
    distance: distanceM(from.lat, from.lng, lat, lng)
  };
}

// Closest first; drop duplicates (a shop can be both a node and a building outline)
function rankFeatures(elements, from) {
  const seen = new Set();
  return elements
    .map(e => normalizeFeature(e, from))
    .filter(Boolean)
    .sort((a, b) => a.distance - b.distance)
    .filter(f => {
      const key = f.name.toLowerCase() + "|" + f.address.toLowerCase();
      if (seen.has(key)) return false;
      seen.add(key);
      return true;
    });
}

// ----- Name suggestions: saved spots near the pin, from our own server -----
// The server searches the caller's spots, the creator's database and other users' shared spots
// (in that order), so suggestions work even when a map layer is unchecked.
async function fetchSuggestions(latlng) {
  try {
    const res = await fetch(`/api/name-suggestions?lat=${latlng.lat}&lng=${latlng.lng}`);
    if (!res.ok) throw new Error(`Server returned ${res.status}`);
    const data = await res.json();
    return Array.isArray(data.suggestions)
      ? data.suggestions.filter(s => s && typeof s.name === "string" && SOURCE_TAGS[suggestionKind(s)])
      : [];
  } catch (err) {
    console.warn("Name suggestions failed:", err);
    return [];
  }
}

// A suggestion's source as a result kind (the creator's rows are curated or community)
function suggestionKind(s) {
  if (s.source === "creator") return s.creatorSource === "community" ? "community" : "curated";
  return s.source;
}

function suggestionItem(s) {
  const li = el("li", "suggest-item");
  li.appendChild(sourceTag(suggestionKind(s)));
  const text = el("span", "suggest-text");
  text.appendChild(el("strong", null, s.name));
  const meta = [s.cuisine, s.priceLevel, Number.isFinite(s.distance) ? `${s.distance} m` : ""];
  text.appendChild(el("span", "spot-meta", " " + meta.filter(Boolean).join(" · ")));
  li.appendChild(text);

  // "Show" opens the spot's own card, but only if its layer is on the map
  const marker = groupOf(suggestionKind(s)).markers.get(s.id);
  if (marker && map.hasLayer(marker)) {
    const btn = el("button", "mark-btn small", "Show");
    btn.type = "button";
    // The radius or filters may have hidden the pin since this card was drawn
    onPress(btn, () => { if (map.hasLayer(marker)) marker.openPopup(); });
    li.appendChild(btn);
  }
  return li;
}

// ----- Click card content (everything goes through textContent via el(), so OSM data cannot inject HTML) -----
// The card is rebuilt from a `state` object each time an answer arrives:
//   { latlng, suggestions: null | [...], osm: null | [...], osmError }   (null = still loading)
function lookupCard(state) {
  const box = el("div", "lookup-card");
  const sug = state.suggestions || [];

  if (sug.length) {
    box.appendChild(el("p", "lookup-heading", "Is it one of these?"));
    const ul = el("ul", "suggest-list");
    sug.slice(0, 4).forEach(s => ul.appendChild(suggestionItem(s)));
    box.appendChild(ul);
  }

  if (state.osmError) {
    box.appendChild(el("p", "lookup-msg is-warn",
      "Could not reach OpenStreetMap right now. Click again to retry."));
  } else if (!state.osm) {
    box.appendChild(el("p", "lookup-msg is-loading",
      sug.length ? "Checking OpenStreetMap…" : "Looking up this spot…"));
  } else if (!state.osm.length) {
    box.appendChild(el("p", "lookup-msg", `No named business within ${NEARBY_RADIUS_M} m on OpenStreetMap.`));
  } else if (sug.length) {
    // Saved spots come first; OpenStreetMap gets one compact line
    const t = state.osm[0];
    const p = el("p", "lookup-row");
    p.appendChild(el("strong", null, "OpenStreetMap: "));
    p.appendChild(document.createTextNode(`${t.name}${t.kind ? ` (${t.kind})` : ""}, ${Math.round(t.distance)} m`));
    box.appendChild(p);
  } else {
    osmDetails(box, state.osm);
  }

  const known = sug.length || (state.osm && state.osm.length);
  box.appendChild(markPrompt(state.latlng, known ? "Not listed? Add a spot here" : "Add a spot here"));
  if (state.osm && state.osm.length) {
    box.appendChild(el("p", "lookup-credit", "Data © OpenStreetMap contributors"));
  }
  return box;
}

// Full details of the closest OpenStreetMap business
function osmDetails(box, features) {
  const top = features[0];
  box.appendChild(el("h3", "spot-name", top.name));
  box.appendChild(el("p", "spot-meta",
    [top.category, top.cuisine].filter(Boolean).join(" \u00B7 ")));
  if (top.address) box.appendChild(el("p", "lookup-row", top.address));
  if (top.hours) {
    const p = el("p", "lookup-row");
    p.appendChild(el("strong", null, "Hours: "));
    p.appendChild(document.createTextNode(top.hours));
    box.appendChild(p);
  }
  if (top.phone) {
    const p = el("p", "lookup-row");
    p.appendChild(el("strong", null, "Phone: "));
    p.appendChild(document.createTextNode(top.phone));
    box.appendChild(p);
  }
  box.appendChild(el("p", "spot-meta", `About ${Math.round(top.distance)} m from your pin`));

  const links = el("p", "lookup-row lookup-links");
  if (top.website) {
    const a = el("a", "spot-link", "Website");
    a.href = top.website; a.target = "_blank"; a.rel = "noopener noreferrer";
    links.appendChild(a);
  }
  const osm = el("a", "spot-link", "View on OpenStreetMap");
  osm.href = top.osmUrl; osm.target = "_blank"; osm.rel = "noopener noreferrer";
  links.appendChild(osm);
  box.appendChild(links);

  if (features.length > 1) {
    const others = features.slice(1, 4).map(f => f.name).join(", ");
    box.appendChild(el("p", "spot-meta", `Also nearby: ${others}`));
  }
}

// The one-line summary under "Your pin"
function nearbyText(state) {
  const top = (state.suggestions || [])[0];
  if (top) {
    return `Known spot here: ${top.name} (${SOURCE_TAGS[suggestionKind(top)].label}), about ${top.distance} m away.`;
  }
  if (state.osm && state.osm.length) {
    const t = state.osm[0];
    return `Closest business: ${t.name}${t.kind ? ` (${t.kind})` : ""}, about ${Math.round(t.distance)} m away.`;
  }
  if (state.osmError) return "Could not look up nearby businesses.";
  if (state.osm) return `No businesses found within ${NEARBY_RADIUS_M} m.`;
  return "Looking for nearby businesses\u2026";
}

// Open the card at the clicked point (replaces any other open popup, as Leaflet does)
function openLookupPopup(latlng, content) {
  if (!lookupPopup) {
    lookupPopup = L.popup({ minWidth: 200, maxWidth: 260, offset: [0, -30], className: "lookup-popup" });
  }
  lookupPopup.setLatLng(latlng).setContent(content).openOn(map);
}

// Update the card only if it is still open. If the user closed it, or opened a food-spot popup
// meanwhile, a late answer must not pop it back open over whatever they are looking at.
function updateLookupPopup(content) {
  if (lookupPopup && map.hasLayer(lookupPopup)) lookupPopup.setContent(content);
}

let lookup = null;                     // state of the current pin's lookup card (see lookupCard)

// Redraw the card and the summary line, unless a newer click (or the add-spot form) took over
function renderLookup(state) {
  if (state !== lookup || state.seq !== lookupSeq) return;
  nearbyEl.textContent = nearbyText(state);
  updateLookupPopup(lookupCard(state));
}

function cancelLookup() {
  lookupSeq++;
  if (lookupCtrl) lookupCtrl.abort();
  nearbyEl.textContent = "";
}

// Two lookups run side by side: saved spots from our server (fast) and OpenStreetMap (slow)
async function lookupBusinesses(latlng) {
  const seq = ++lookupSeq;
  if (lookupCtrl) lookupCtrl.abort(); // a newer click replaces the request in flight

  const state = lookup = { seq, latlng, suggestions: null, osm: null, osmError: false };
  nearbyEl.textContent = nearbyText(state);
  openLookupPopup(latlng, lookupCard(state));

  fetchSuggestions(latlng).then(list => {
    state.suggestions = list;
    renderLookup(state);
  });

  const key = cacheKey(latlng);
  if (lookupCache.has(key)) {
    state.osm = lookupCache.get(key);
    renderLookup(state);
    return;
  }
  try {
    const elements = await queryOverpass(latlng, seq);
    if (elements === null || seq !== lookupSeq) return; // a newer click happened
    state.osm = rankFeatures(elements, latlng);
    if (lookupCache.size >= CACHE_MAX) lookupCache.delete(lookupCache.keys().next().value);
    lookupCache.set(key, state.osm);
  } catch (err) {
    console.warn("Business lookup failed:", err);
    state.osmError = true;
  }
  renderLookup(state);
}

// ---------- User-curated spots (a separate database on the server, see server/user-store.js) ----------
// "Mine":   spots saved from this device. An anonymous HttpOnly cookie identifies the device, so
//           there is no sign-in; clearing cookies or switching browsers loses access to them.
// "Others": spots other users chose to share (name and place only; who added them is never sent).
// "Copy SQL" still turns one of my spots into an INSERT for server/data/biteradius.sql, which is
// how a spot joins the creator's picks.
// Same list as the cuisines table in server/data/biteradius.sql (the server checks against it)
const CUISINES = ["Japanese", "Chinese", "Korean", "Thai", "Vietnamese", "Indian", "Italian", "Mexican",
  "Middle Eastern", "Caribbean", "Greek", "Burgers", "Pizza", "Cafe/Bakery", "Vegetarian/Vegan", "Other"];
const PRICE_LEVELS = ["$", "$$", "$$$"];
const LEGACY_MARKS_KEY = "biteradius.userMarks.v1"; // browser-only marks from before the server store

let mySpots = [];
let otherSpots = [];
let mineLoaded = false;
let othersLoaded = false;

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

function validUserSpot(s) {
  return !!s && typeof s.id === "string" && typeof s.name === "string" && s.name.length > 0 &&
    Number.isFinite(s.lat) && Number.isFinite(s.lng) && insideArea(s.lat, s.lng);
}

function drawUserSpots(kind, list) {
  const g = GROUPS[kind];
  g.layer.clearLayers();
  g.markers.clear();
  list.forEach(s => addUserMarker(s, kind));
}

async function loadMySpots() {
  try {
    const data = await api("GET", "/api/user-locations?include=mine");
    mySpots = (data.mine || []).filter(validUserSpot);
    mineLoaded = true;
    drawUserSpots("mine", mySpots);
  } catch (err) {
    console.warn("Could not load your spots:", err);
  }
  updateSpotsStatus();
  refreshRadius();
  migrateLegacyMarks();
}

// Called every time "Other users' spots" is ticked, so newly shared spots show up
async function loadOtherSpots() {
  try {
    const data = await api("GET", "/api/user-locations?include=others");
    otherSpots = (data.others || []).filter(validUserSpot);
    othersLoaded = true;
    drawUserSpots("others", otherSpots);
  } catch (err) {
    console.warn("Could not load other users' spots:", err);
  }
  updateSpotsStatus();
  refreshRadius();
}

// One-time move of marks saved in this browser by the older, localStorage-only version.
// They are saved as PRIVATE spots, so nothing becomes visible to others without the user's choice.
async function migrateLegacyMarks() {
  let old;
  try { old = JSON.parse(localStorage.getItem(LEGACY_MARKS_KEY) || "[]"); } catch { return; }
  if (!Array.isArray(old) || !old.length) return;

  const keep = [];
  let moved = 0;
  for (const m of old) {
    if (!m || typeof m.name !== "string" || !Number.isFinite(m.lat) || !Number.isFinite(m.lng)) continue;
    try {
      const { location } = await api("POST", "/api/user-locations", {
        name: m.name, cuisine: m.cuisine, priceLevel: m.priceLevel, lat: m.lat, lng: m.lng,
        address: m.address, neighbourhood: m.neighbourhood, signatureDish: m.signatureDish,
        visibility: "private"
      });
      mySpots.push(location);
      moved++;
    } catch (err) {
      // Invalid or already saved: drop it. Anything else (limit, server down): try again next visit.
      if (err.status !== 400 && !/already saved/i.test(err.message)) keep.push(m);
    }
  }
  try {
    if (keep.length) localStorage.setItem(LEGACY_MARKS_KEY, JSON.stringify(keep));
    else localStorage.removeItem(LEGACY_MARKS_KEY);
  } catch { /* storage blocked */ }

  if (moved) {
    drawUserSpots("mine", mySpots);
    updateSpotsStatus();
    refreshRadius();
    nearbyEl.textContent = `Moved ${moved} spot${moved === 1 ? "" : "s"} you marked earlier into your saved spots (private).`;
  }
}

// ----- SQL export -----
function sqlStr(v) {
  return v ? `'${String(v).replace(/'/g, "''")}'` : "NULL";
}

function markToSql(m) {
  const query = encodeURIComponent(`${m.name} Toronto`).replace(/%20/g, "+");
  const mapsUrl = `https://www.google.com/maps/search/?api=1&query=${query}`;
  return `-- Marked on the map${m.createdAt ? " on " + m.createdAt.slice(0, 10) : ""}. Add dish_image, rating and visited by hand.
-- source is 'community' (a user submission); change it to 'curated' if the BiteRadius team picked it.
INSERT OR IGNORE INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, source)
VALUES
    (${sqlStr(m.name)},
     (SELECT cuisine_id FROM cuisines WHERE name = ${sqlStr(m.cuisine)}),
     ${m.lat.toFixed(5)}, ${m.lng.toFixed(5)}, ${sqlStr(m.address)}, ${sqlStr(m.neighbourhood)},
     ${sqlStr(m.priceLevel)}, 0, ${sqlStr(m.signatureDish)}, NULL, NULL, ${sqlStr(mapsUrl)}, 'community');`;
}

async function copyText(text) {
  try {
    await navigator.clipboard.writeText(text);
    return true;
  } catch {
    return false; // no clipboard permission, or not a secure page
  }
}

// ----- Map marker for a user spot -----
// Told apart by label and outline, not colour alone: "Mine" (dashed) and "Shared" (dotted).
// rank > 0 puts the result number in front (F7); near = translucent "just outside the radius" pin
function userSpotIcon(spot, kind, rank = 0, near = false) {
  const mine = kind === "mine";
  return pillIcon(el("span", `spot-pin ${mine ? "is-user" : "is-others"}` + (near ? " is-near" : ""),
    pinLabel(rank, `${mine ? "Mine" : "Shared"} \u00B7 ${spot.priceLevel}`)));
}

// F7: "1 \u00B7 $$" when the pin is a numbered result, otherwise the plain label
function pinLabel(rank, text) {
  return rank ? `${rank} \u00B7 ${text}` : text;
}

// Leaflet icon for a pill-shaped pin. The label length varies (numbers, check marks), so the icon
// box width is an estimate; CSS centres the pill on the box, so the pin stays on its point either way.
function pillIcon(pill) {
  const wrap = document.createElement("div");
  wrap.appendChild(pill);
  const w = Math.max(48, pill.textContent.length * 7 + 22);
  return L.divIcon({
    className: "spot",
    html: wrap.innerHTML,
    iconSize: [w, 26],
    iconAnchor: [w / 2, 13],
    popupAnchor: [0, -14]
  });
}

const USER_SPOT_WHO = { mine: "saved by you", others: "shared by another user" };

function addUserMarker(spot, kind) {
  const marker = L.marker([spot.lat, spot.lng], {
    icon: userSpotIcon(spot, kind),
    alt: `${spot.name} (${USER_SPOT_WHO[kind]})`
  });
  // A DOM node (not a string) so the name can never be read as HTML
  marker.bindTooltip(el("span", null, `${spot.name} (${USER_SPOT_WHO[kind]})`),
    { direction: "top", offset: [0, -14], opacity: 1 });
  // Built each time it opens, so the distance matches the current pin
  marker.bindPopup(() => userSpotCard(spot, kind), { minWidth: 200, maxWidth: 260 });
  marker.on("popupopen", () => marker.closeTooltip());
  marker.addTo(GROUPS[kind].layer);
  GROUPS[kind].markers.set(spot.id, marker);
  return marker;
}

// Card for a user spot (the marker's popup)
function userSpotCard(spot, kind) {
  const box = el("div", "lookup-card mark-card");
  box.appendChild(sourceTag(kind));
  box.appendChild(el("h3", "spot-name", spot.name));
  box.appendChild(favButton(spot));
  box.appendChild(el("p", "spot-meta", [spot.cuisine, spot.priceLevel].filter(Boolean).join(" \u00B7 ")));
  if (spot.signatureDish) {
    const dish = el("p", "spot-dish");
    dish.appendChild(el("strong", null, "Signature dish: "));
    dish.appendChild(document.createTextNode(spot.signatureDish));
    box.appendChild(dish);
  }
  const where = [spot.address, spot.neighbourhood].filter(Boolean).join(", ");
  if (where) box.appendChild(el("p", "lookup-row", where));
  const dist = distanceText(spot);
  if (dist) box.appendChild(el("p", "spot-meta", dist));

  if (kind === "others") {
    box.appendChild(el("p", "lookup-badge", "Shared by another BiteRadius user. Not checked by the BiteRadius team."));
    return box;
  }

  box.appendChild(el("p", "lookup-badge", visibilityText(spot)));
  const error = el("p", "lookup-msg is-warn");
  error.setAttribute("role", "alert");

  const actions = el("div", "mark-actions");
  const copy = el("button", "mark-btn primary", "Copy SQL");
  copy.type = "button";
  copy.title = "An INSERT for server/data/biteradius.sql, to add this spot to the team's picks";
  copy.addEventListener("click", async () => {
    const sql = markToSql(spot);
    if (await copyText(sql)) {
      copy.textContent = "Copied";
      setTimeout(() => { copy.textContent = "Copy SQL"; }, 1500);
    } else if (!box.querySelector(".mark-sql")) {
      // Clipboard blocked: show the SQL selected so it can be copied by hand
      const ta = document.createElement("textarea");
      ta.className = "mark-sql";
      ta.readOnly = true;
      ta.value = sql;
      box.appendChild(ta);
      ta.select();
    }
  });
  const remove = el("button", "mark-btn danger", "Remove");
  remove.type = "button";
  onPress(remove, () => removeMySpot(spot, remove, error));
  actions.appendChild(copy);
  actions.appendChild(remove);
  box.appendChild(actions);
  box.appendChild(error);
  return box;
}

function visibilityText(spot) {
  return spot.visibility === "private"
    ? "Private: only you can see it. Saved on this device; clearing cookies loses access."
    : "Shared: other users see its name and place. Saved on this device; clearing cookies loses access.";
}

async function removeMySpot(spot, button, errorEl) {
  button.disabled = true;
  try {
    await api("DELETE", `/api/user-locations/${encodeURIComponent(spot.id)}`);
  } catch (err) {
    if (err.status !== 404) { // 404: already gone, so finish removing it here too
      errorEl.textContent = `Could not remove it: ${err.message}`;
      button.disabled = false;
      return;
    }
  }
  mySpots = mySpots.filter(s => s.id !== spot.id);
  const marker = mineMarkers.get(spot.id);
  if (marker) { mineLayer.removeLayer(marker); mineMarkers.delete(spot.id); }
  map.closePopup();
  nearbyEl.textContent = `Removed ${spot.name}.`;
  updateSpotsStatus();
  refreshRadius();
}

// ----- The "mark a business here" form -----
function onPress(button, handler) {
  button.addEventListener("click", ev => {
    ev.stopPropagation();
    handler(ev);
  });
}

function markPrompt(latlng, label) {
  const p = el("p", "lookup-prompt");
  const btn = el("button", "mark-btn", label);
  btn.type = "button";
  onPress(btn, () => showMarkForm(latlng));
  p.appendChild(btn);
  return p;
}

function labelled(text, control) {
  const wrap = el("div", "mark-field");
  const label = el("label", null, text);
  label.htmlFor = control.id;
  wrap.appendChild(label);
  wrap.appendChild(control);
  return wrap;
}

function selectOf(id, options, selected) {
  const s = document.createElement("select");
  s.id = id;
  for (const o of options) {
    const opt = document.createElement("option");
    opt.value = o;
    opt.textContent = o;
    if (o === selected) opt.selected = true;
    s.appendChild(opt);
  }
  return s;
}

function textInput(id, required) {
  const i = document.createElement("input");
  i.type = "text";
  i.id = id;
  i.maxLength = 80;
  i.autocomplete = "off";
  i.required = required;
  return i;
}

// Names to offer in the form: saved spots near the pin first (with their details), then
// OpenStreetMap businesses. Taken from the lookup card of the same pin.
function nameOffers(latlng) {
  if (!lookup || cacheKey(lookup.latlng) !== cacheKey(latlng)) return [];
  const offers = [
    ...(lookup.suggestions || []).map(s => ({
      name: s.name, from: SOURCE_TAGS[suggestionKind(s)].label,
      cuisine: s.cuisine, priceLevel: s.priceLevel, signatureDish: s.signatureDish
    })),
    ...(lookup.osm || []).map(f => ({ name: f.name, from: "OpenStreetMap" }))
  ];
  const seen = new Set();
  return offers.filter(o => {
    const k = o.name.toLowerCase();
    if (seen.has(k)) return false;
    seen.add(k);
    return true;
  }).slice(0, 5);
}

function markForm(latlng) {
  const form = el("form", "lookup-card mark-form");
  form.appendChild(el("h3", "spot-name", "Add a spot here"));

  const offers = nameOffers(latlng);
  const name = textInput("mark-name", true);
  const cuisine = selectOf("mark-cuisine", CUISINES, "Other");
  const price = selectOf("mark-price", PRICE_LEVELS, "$$");
  const dish = textInput("mark-dish", false);

  // Picking an offer fills the name, and the details too when they came from a saved spot
  function useOffer(o) {
    name.value = o.name;
    if (CUISINES.includes(o.cuisine)) cuisine.value = o.cuisine;
    if (PRICE_LEVELS.includes(o.priceLevel)) price.value = o.priceLevel;
    if (o.signatureDish) dish.value = o.signatureDish;
  }

  form.appendChild(labelled("Business name", name));
  if (offers.length) {
    const chips = el("div", "name-offers");
    chips.setAttribute("role", "group");
    chips.setAttribute("aria-label", "Businesses near your pin");
    chips.appendChild(el("span", "name-offers-label", "Near your pin:"));
    for (const o of offers) {
      const chip = el("button", "name-chip", o.name);
      chip.type = "button";
      chip.title = `From ${o.from}`;
      chip.setAttribute("aria-label", `Use ${o.name} (from ${o.from})`);
      onPress(chip, () => { useOffer(o); name.focus(); });
      chips.appendChild(chip);
    }
    form.appendChild(chips);
    // The closest match is offered as the name (selected, so typing replaces it). Only the name:
    // its dish or cuisine would be wrong if the user types a different business.
    name.value = offers[0].name;
  }
  form.appendChild(labelled("Cuisine", cuisine));
  form.appendChild(labelled("Price level", price));
  form.appendChild(labelled("Signature dish (optional)", dish));

  const share = document.createElement("input");
  share.type = "checkbox";
  share.id = "mark-share";
  share.checked = true;
  const shareLabel = el("label", "mark-check", " Share with other users (name and place only)");
  shareLabel.prepend(share);
  form.appendChild(shareLabel);
  form.appendChild(el("p", "lookup-badge", "Saved on this device. Clearing cookies loses access to it."));

  const error = el("p", "lookup-msg is-warn");
  error.setAttribute("role", "alert");

  const actions = el("div", "mark-actions");
  const save = el("button", "mark-btn primary", "Save");
  save.type = "submit";
  const cancel = el("button", "mark-btn", "Cancel");
  cancel.type = "button";
  onPress(cancel, () => map.closePopup());
  actions.appendChild(save);
  actions.appendChild(cancel);
  form.appendChild(actions);
  form.appendChild(error);

  form.addEventListener("submit", async ev => {
    ev.preventDefault();
    const n = name.value.trim();
    if (!n) { name.focus(); return; }
    save.disabled = true;
    error.textContent = "";
    try {
      await createMySpot({
        name: n, cuisine: cuisine.value, priceLevel: price.value, signatureDish: dish.value.trim(),
        visibility: share.checked ? "public" : "private"
      }, latlng);
    } catch (err) {
      error.textContent = `Could not save: ${err.message}`;
      save.disabled = false;
    }
  });

  // Typing in the form must not trigger map shortcuts (+, -, arrows); Escape still closes it
  L.DomEvent.disableClickPropagation(form);
  form.addEventListener("keydown", ev => {
    if (ev.key === "Escape") map.closePopup();
    else ev.stopPropagation();
  });
  return form;
}

function showMarkForm(latlng) {
  lookupSeq++;                          // a late lookup answer must not replace the form
  if (lookupCtrl) lookupCtrl.abort();
  openLookupPopup(latlng, markForm(latlng));
  setTimeout(() => {
    const input = document.getElementById("mark-name");
    if (input) { input.focus(); input.select(); }
  }, 0);
}

// Save to the server; throws (with the server's message) so the form can show it
async function createMySpot(fields, latlng) {
  const geo = pinGeo && pinGeo.key === cacheKey(latlng) ? pinGeo : null;
  const { location } = await api("POST", "/api/user-locations", {
    ...fields,
    lat: latlng.lat,
    lng: latlng.lng,
    address: geo ? geo.address : "",
    neighbourhood: geo ? geo.neighbourhood : ""
  });
  mySpots.push(location);
  if (!GROUPS.mine.on) setLayer("mine", true); // make sure the new spot is visible
  const marker = addUserMarker(location, "mine");
  if (!matchesFilters(location)) clearFilters();
  nearbyEl.textContent = `Saved: ${location.name} (${location.cuisine}).`;
  map.closePopup();
  updateSpotsStatus();
  refreshRadius();
  if (map.hasLayer(marker)) marker.openPopup();
}

function setPin(latlng) {
  if (!insideArea(latlng.lat, latlng.lng)) {
    cancelLookup();  // cancel the business lookup and clear its line (Leaflet closes the card itself)
    geocodeSeq++;    // cancel any lookup still in flight so it can't overwrite this warning
    showStatus("That spot is outside the area. Pick a spot between Dufferin St, " +
               "Bayview Ave and Bloor St.", false);
    return;
  }

  if (pin) {
    pin.setLatLng(latlng);
    // restart the bounce animation on the existing marker
    const dot = pin.getElement().querySelector(".pin-dot");
    dot.classList.remove("bounce");
    void dot.offsetWidth;
    dot.classList.add("bounce");
  } else {
    pin = L.marker(latlng, { icon: pinIcon(), keyboard: false }).addTo(map);
  }

  // Show coordinates immediately, then upgrade to a street address when it arrives
  showStatus(`Pin set at ${latlng.lat.toFixed(5)}, ${latlng.lng.toFixed(5)}.`, true);
  pinGeo = null;
  reverseGeocode(latlng);
  lookupBusinesses(latlng);

  // Later features (radius, ranking) can hook in here.
  document.dispatchEvent(new CustomEvent("pinchange", { detail: latlng }));
}

// Clicks on the curated food-spot markers do not reach this handler, so they keep their own popups.
map.on("click", e => {
  locateSeq++; // a click is newer than any location request still waiting
  setPin(e.latlng);
});

// ---------- F10: "Use my location" ----------
// The button is never disabled while waiting: if the permission prompt is dismissed, some browsers
// call neither callback, and the user must be able to try again.
let locateSeq = 0; // ignore a position that arrives after a newer request or map click

// A warning in the status line that a late address lookup must not overwrite
function locateWarning(text) {
  geocodeSeq++;
  showStatus(`${text} Click the map to drop a pin instead.`, false);
}

function useMyLocation() {
  const seq = ++locateSeq;
  // Browsers only share location with https pages and localhost
  if (!navigator.geolocation || !window.isSecureContext) {
    locateWarning("Location is not available in this browser or on this connection.");
    return;
  }
  geocodeSeq++;
  showStatus("Finding your location…", true);
  navigator.geolocation.getCurrentPosition(
    pos => {
      if (seq !== locateSeq) return;
      const latlng = L.latLng(pos.coords.latitude, pos.coords.longitude);
      if (!insideArea(latlng.lat, latlng.lng)) {
        locateWarning("Your location is outside the map area.");
        return;
      }
      map.setView(latlng, Math.max(map.getZoom(), 16), { animate: false });
      setPin(latlng);
    },
    err => {
      if (seq !== locateSeq) return;
      console.warn("Geolocation failed:", err.message);
      locateWarning(err.code === err.PERMISSION_DENIED
        ? "Location access was denied. You can allow it in your browser's site settings."
        : "Your location could not be found.");
    },
    { enableHighAccuracy: true, timeout: 10000, maximumAge: 60000 }
  );
}

document.getElementById("locate-btn").addEventListener("click", useMyLocation);

// ---------- Favourites: starred spots, remembered in this browser only (localStorage) ----------
const FAVOURITES_KEY = "biteradius.favourites.v1";
const favOnly = document.getElementById("filter-fav");
let favourites = new Set();
try {
  const saved = JSON.parse(localStorage.getItem(FAVOURITES_KEY) || "[]");
  if (Array.isArray(saved)) favourites = new Set(saved);
} catch { /* storage blocked or bad data: start empty */ }

// User spots have a permanent string id. The creator's numeric ids can change when the database is
// rebuilt from the SQL file, so those are keyed by what the table keeps unique: name and position.
function favKey(spot) {
  return typeof spot.id === "string" ? `u:${spot.id}` : `c:${spot.name}|${spot.lat}|${spot.lng}`;
}

function paintFavButton(btn, on) {
  btn.textContent = on ? "★ Favourite" : "☆ Add favourite";
  btn.setAttribute("aria-pressed", String(on));
}

function favButton(spot) {
  const key = favKey(spot);
  const btn = el("button", "mark-btn small fav-btn");
  btn.type = "button";
  btn.dataset.fav = key;
  paintFavButton(btn, favourites.has(key));
  onPress(btn, () => toggleFavourite(key));
  return btn;
}

function toggleFavourite(key) {
  if (!favourites.delete(key)) favourites.add(key);
  try { localStorage.setItem(FAVOURITES_KEY, JSON.stringify([...favourites])); } catch { /* storage blocked */ }
  // The same spot can have a button in its result card and in its open popup
  for (const b of document.querySelectorAll(".fav-btn")) {
    if (b.dataset.fav === key) paintFavButton(b, favourites.has(key));
  }
  if (favOnly.checked) refreshRadius();
}

// ---------- F9: filter by cuisine and price tier (and favourites) ----------
// Filters apply to the results list and the map pins. They are not remembered between visits, so a
// forgotten filter never hides spots.
const cuisineFilter = document.getElementById("filter-cuisine");
const priceFilters = [...document.querySelectorAll('input[name="filter-price"]')];
const clearFiltersBtn = document.getElementById("filter-clear");

for (const c of CUISINES) {
  const opt = document.createElement("option");
  opt.value = opt.textContent = c;
  cuisineFilter.appendChild(opt);
}

function filtersActive() {
  return cuisineFilter.value !== "" || priceFilters.some(b => b.checked) || favOnly.checked;
}

// No cuisine chosen means any cuisine; no price ticked means any price
function matchesFilters(spot) {
  const prices = priceFilters.filter(b => b.checked).map(b => b.value);
  return (!cuisineFilter.value || spot.cuisine === cuisineFilter.value) &&
         (!prices.length || prices.includes(spot.priceLevel)) &&
         (!favOnly.checked || favourites.has(favKey(spot)));
}

function applyFilters() {
  clearFiltersBtn.disabled = !filtersActive();
  refreshRadius();
}

function clearFilters() {
  cuisineFilter.value = "";
  priceFilters.forEach(b => { b.checked = false; });
  favOnly.checked = false;
  applyFilters();
}

cuisineFilter.addEventListener("change", applyFilters);
priceFilters.forEach(b => b.addEventListener("change", applyFilters));
favOnly.addEventListener("change", applyFilters);
clearFiltersBtn.addEventListener("click", clearFilters);
// Browsers may restore form values on reload or Back, so start the button in the matching state
clearFiltersBtn.disabled = !filtersActive();

// ---------- F3: search radius (walking time or distance) and F4: distance to every spot ----------
// Walking distance is estimated as straight line x detour factor (streets are not straight lines).
// Both radius modes compare against that walking estimate, so "1 km" means about 1 km on foot.
// The circle on the map is drawn at the matching straight-line radius (walking limit / detour).
const travel = { walkMetersPerMin: 80, detourFactor: 1.3 }; // same defaults as server.js; /api/config overrides
const RADIUS_OPTIONS = {
  time: [5, 10, 15, 20, 30],              // minutes on foot
  distance: [250, 500, 1000, 1500, 2000]  // metres on foot
};
const RADIUS_DEFAULT = { time: 10, distance: 1000 };

const radiusSelect = document.getElementById("radius-value");
const radiusStatusEl = document.getElementById("radius-status");
const radiusModeInputs = document.querySelectorAll('input[name="radius-mode"]');
let radiusMode = "time";
let radiusCircle = null;
let spots = [];                         // curated spots from /api/locations; each gets .dist (F4)

function formatDistance(m) {
  if (m < 10) return "under 10 m";
  if (m < 1000) return `${Math.round(m / 10) * 10} m`;
  return `${(m / 1000).toFixed(1)} km`;
}

function formatMinutes(min) {
  return min < 1 ? "under 1 min" : `${Math.round(min)} min`;
}

function radiusLabel(mode, value) {
  return mode === "time" ? `${value} min walk` : `${formatDistance(value)} walk`;
}

// A radius option (minutes or metres) as a walking distance in metres
function optionWalkM(value) {
  return radiusMode === "time" ? value * travel.walkMetersPerMin : value;
}

// The selected radius as a walking distance in metres
function radiusWalkM() {
  return optionWalkM(Number(radiusSelect.value));
}

// The next larger radius option as a walking distance, or null when the largest is selected
function nextRadiusWalkM() {
  const opts = RADIUS_OPTIONS[radiusMode];
  const i = opts.indexOf(Number(radiusSelect.value));
  return i >= 0 && i + 1 < opts.length ? optionWalkM(opts[i + 1]) : null;
}

function fillRadiusOptions() {
  radiusSelect.textContent = "";
  for (const v of RADIUS_OPTIONS[radiusMode]) {
    const opt = el("option", null, radiusLabel(radiusMode, v));
    opt.value = String(v);
    if (v === RADIUS_DEFAULT[radiusMode]) opt.selected = true;
    radiusSelect.appendChild(opt);
  }
}

// F4: straight-line and estimated walking distance/time from a point to one spot
function spotDistance(spot, from) {
  const straightM = distanceM(from.lat, from.lng, spot.lat, spot.lng);
  const walkM = straightM * travel.detourFactor;
  return { straightM, walkM, walkMin: walkM / travel.walkMetersPerMin };
}

// One line for cards and popups, or "" when no pin is set
function distanceText(spot) {
  if (!spot.dist) return "";
  return `About ${formatMinutes(spot.dist.walkMin)} walk (${formatDistance(spot.dist.walkM)}) from your pin`;
}

// Every place the list can show, limited to the layers ticked under "Show on map": the creator's
// spots (curated or community), my spots and other users' shared spots.
function resultEntries(from) {
  const entries = [
    ...(GROUPS.creator.on ? spots.map(s => ({ kind: s.source === "community" ? "community" : "curated", item: s })) : []),
    ...(GROUPS.mine.on ? mySpots.map(s => ({ kind: "mine", item: s })) : []),
    ...(GROUPS.others.on ? otherSpots.map(s => ({ kind: "others", item: s })) : [])
  ];
  for (const e of entries) {
    e.dist = from ? spotDistance(e.item, from) : null;
    e.item.dist = e.dist; // used by the spot's hover card and popup
  }
  return entries;
}

// Recompute distances, redraw the circle, update the panel line and the results list. Called when
// the pin, the radius, the filters, the spots, the marks or the config change.
function refreshRadius() {
  const from = pin ? pin.getLatLng() : null;
  const all = resultEntries(from);
  const entries = all.filter(e => matchesFilters(e.item)); // F9
  const filtered = filtersActive();
  hideMapPins(all.filter(e => !entries.includes(e)));
  shareBtn.disabled = !from;
  clearViewStatus(); // an old surprise pick or link no longer matches what is shown

  if (!from) {
    // No pin yet: list everything alphabetically, without distances, and show every map pin
    renderResults(entries.sort((a, b) => a.item.name.localeCompare(b.item.name)), false,
      filtered && all.length ? "No spots match these filters." : "");
    updateMapPins(entries, [], null);
    return;
  }

  const limit = radiusWalkM();
  const inside = entries.filter(e => e.dist.walkM <= limit).sort((a, b) => a.dist.walkM - b.dist.walkM);
  renderResults(inside, true, filtered
    ? "No matching spots in this radius. Try a bigger one or clear the filters."
    : "No spots in this radius. Try a bigger one.");
  updateMapPins(entries, inside, nextRadiusWalkM());

  const circleM = limit / travel.detourFactor;
  if (radiusCircle) {
    radiusCircle.setLatLng(from).setRadius(circleM);
  } else {
    radiusCircle = L.circle(from, {
      radius: circleM, color: "#DC2626", weight: 2, dashArray: "4 6",
      fillColor: "#DC2626", fillOpacity: 0.06,
      interactive: false // clicks inside the circle must still move the pin
    }).addTo(map);
  }

  const label = radiusLabel(radiusMode, Number(radiusSelect.value));
  const noun = filtered ? "matching spots" : "spots";
  if (!entries.length) {
    radiusStatusEl.textContent = filtered && all.length
      ? "No spots match these filters."
      : `Showing a ${label} around your pin.`;
  } else if (!inside.length) {
    const nearest = entries.reduce((a, b) => (a.dist.walkM <= b.dist.walkM ? a : b));
    radiusStatusEl.textContent = `No ${noun} within a ${label}. The closest is ${nearest.item.name}, ` +
      `about ${formatMinutes(nearest.dist.walkMin)} (${formatDistance(nearest.dist.walkM)}) away.`;
  } else {
    const first = inside[0];
    radiusStatusEl.textContent = `${inside.length} of ${entries.length} ${noun} within a ${label}. ` +
      `Closest: ${first.item.name}, about ${formatMinutes(first.dist.walkMin)} (${formatDistance(first.dist.walkM)}).`;
  }
}

// F9: take the pins of spots that fail the filters off the map
function hideMapPins(entries) {
  for (const e of entries) {
    const { markers, layer } = groupOf(e.kind);
    const marker = markers.get(e.item.id);
    if (marker) layer.removeLayer(marker); // also closes its popup
  }
}

// ---------- F7: map pins follow the results ----------
// With a pin set: results get their list number on the pin, spots that the next larger radius
// option would add are drawn translucent, and everything further away is hidden. With no pin,
// every pin is shown without a number. Icons are only rebuilt when a pin's state changes.
function updateMapPins(entries, inside, nextLimit) {
  const ranks = new Map(inside.map((e, i) => [e, i + 1]));
  for (const e of entries) {
    const user = isUserKind(e.kind);
    const { markers, layer } = groupOf(e.kind);
    const marker = markers.get(e.item.id);
    if (!marker) continue;

    const rank = ranks.get(e) || 0;
    const near = !rank && !!e.dist && nextLimit !== null && e.dist.walkM <= nextLimit;
    if (e.dist && !rank && !near) {
      layer.removeLayer(marker); // also closes its popup
      continue;
    }

    const key = `${rank}:${near}`;
    if (marker.pinKey !== key) {
      marker.pinKey = key;
      const icon = user ? userSpotIcon(e.item, e.kind, rank, near) : spotIcon(e.item, rank, near);
      marker.setIcon(icon);
      marker.setZIndexOffset(rank ? 1000 - rank : 0); // results above translucent pins, #1 on top
      // The hover card sits beside the pill, so its offset follows the pill's width
      if (!user && marker.getTooltip()) marker.getTooltip().options.offset = [icon.options.iconSize[0] / 2, 0];
    }
    if (!layer.hasLayer(marker)) layer.addLayer(marker);
  }
}

// ---------- Results list (replaces F5): every spot within the radius as its own card ----------
// Not a top-N: all database spots and the user's own marks inside the radius are listed, closest
// first. A tag says who added each one. Everything is built with textContent via el().
const resultsEl = document.getElementById("results");
const SOURCE_TAGS = {
  curated:   { label: "Curated",   title: "Picked by the BiteRadius team" },
  community: { label: "Community", title: "Suggested by a user and added by the BiteRadius team" },
  mine:      { label: "Your spot", title: "Saved by you on this device" },
  others:    { label: "Shared",    title: "Added by another BiteRadius user, not checked by the team" }
};
const PRICE_WORDS = { "$": "Budget", "$$": "Moderate", "$$$": "Upscale" };

function sourceTag(kind) {
  const t = SOURCE_TAGS[kind];
  const tag = el("span", `tag tag-${kind}`, t.label);
  tag.title = t.title;
  return tag;
}

function labelledRow(label, text) {
  const p = el("p", "result-row");
  p.appendChild(el("strong", null, label));
  p.appendChild(document.createTextNode(text));
  return p;
}

function resultCard(entry, withDistance, rank) {
  const s = entry.item;
  const li = el("li", `result-card is-${entry.kind}`);

  const pic = isUserKind(entry.kind) ? null : dishPhoto(s, "result-img");
  if (pic) li.appendChild(pic);

  const body = el("div", "result-body");
  const top = el("div", "result-top");
  const who = el("span", "result-who");
  if (rank) {
    // Same number as the spot's map pin (F7)
    const badge = el("span", "result-rank", String(rank));
    badge.title = `Number ${rank} on the map`;
    who.appendChild(badge);
  }
  who.appendChild(sourceTag(entry.kind));
  top.appendChild(who);
  if (withDistance && entry.dist) {
    top.appendChild(el("span", "result-dist",
      `${formatMinutes(entry.dist.walkMin)} walk · ${formatDistance(entry.dist.walkM)}`));
  }
  body.appendChild(top);

  body.appendChild(el("h3", "result-name", s.name));

  // Ratings are hidden for now (F19); the rating column is still in the database and API
  const meta = [s.cuisine, s.priceLevel && `${s.priceLevel} ${PRICE_WORDS[s.priceLevel] || ""}`.trim()];
  body.appendChild(el("p", "result-meta", meta.filter(Boolean).join(" · ")));

  const where = [s.address, s.neighbourhood].filter(Boolean).join(", ");
  if (where) body.appendChild(el("p", "result-row", where));
  if (s.signatureDish) body.appendChild(labelledRow("Signature dish: ", s.signatureDish));

  if (entry.kind === "mine") {
    body.appendChild(el("p", "result-note", visibilityText(s)));
  } else if (entry.kind === "others") {
    body.appendChild(el("p", "result-note", "Shared by another user. Not checked by the BiteRadius team."));
  } else {
    body.appendChild(el("p", "result-visit",
      s.visited ? `Visited${s.visitedOn ? " on " + s.visitedOn : ""}` : "Not visited yet"));
    if (s.notes) body.appendChild(el("p", "result-note", s.notes));
  }

  const actions = el("div", "result-actions");
  const show = el("button", "mark-btn", "Show on map");
  show.type = "button";
  show.addEventListener("click", () => showOnMap(entry));
  actions.appendChild(show);
  actions.appendChild(favButton(s));
  if (!isUserKind(entry.kind) && typeof s.mapsUrl === "string" && s.mapsUrl.startsWith("https://")) {
    const a = el("a", "spot-link", "Google Maps");
    a.href = s.mapsUrl; a.target = "_blank"; a.rel = "noopener noreferrer";
    actions.appendChild(a);
  }
  body.appendChild(actions);

  li.appendChild(body);
  return li;
}

// emptyText is shown when there is nothing to list ("" shows nothing)
function renderResults(entries, withDistance, emptyText) {
  listed = entries;
  surpriseBtn.disabled = !entries.length;
  resultsEl.textContent = "";
  if (!entries.length) {
    if (emptyText) resultsEl.appendChild(el("li", "result-empty", emptyText));
    return;
  }
  entries.forEach((e, i) => resultsEl.appendChild(resultCard(e, withDistance, withDistance ? i + 1 : 0)));
}

// Open the spot's own popup on the map (and bring the map into view on phones, where it sits above the list)
function showOnMap(entry) {
  const marker = groupOf(entry.kind).markers.get(entry.item.id);
  if (!marker || !map.hasLayer(marker)) return;
  document.getElementById("map").scrollIntoView({ block: "nearest" });
  marker.openPopup();
}

// ---------- F18: "Surprise me", a random pick from the spots currently listed ----------
const surpriseBtn = document.getElementById("surprise-btn");
const viewStatusEl = document.getElementById("view-status");
const shareUrlEl = document.getElementById("share-url");
let listed = [];       // what the results list shows: passing the filters, and in range once pinned
let lastSurprise = ""; // avoid picking the same spot twice in a row

function clearViewStatus() {
  viewStatusEl.textContent = "";
  shareUrlEl.hidden = true;
}

surpriseBtn.addEventListener("click", () => {
  if (!listed.length) return;
  const fresh = listed.filter(e => favKey(e.item) !== lastSurprise);
  const pool = fresh.length ? fresh : listed;
  const pick = pool[Math.floor(Math.random() * pool.length)];
  lastSurprise = favKey(pick.item);
  clearViewStatus();
  viewStatusEl.textContent = `How about ${pick.item.name}?`;
  showOnMap(pick);
});

// ---------- Shareable links: ?pin=lat,lng&mode=time&r=10&cuisine=Thai&price=$,$$ ----------
// Only the view is shared. Which layers are ticked and which spots are favourites stay personal.
const shareBtn = document.getElementById("share-btn");

function viewUrl() {
  const { lat, lng } = pin.getLatLng();
  const q = new URLSearchParams({
    pin: `${lat.toFixed(5)},${lng.toFixed(5)}`, mode: radiusMode, r: radiusSelect.value
  });
  if (cuisineFilter.value) q.set("cuisine", cuisineFilter.value);
  const prices = priceFilters.filter(b => b.checked).map(b => b.value);
  if (prices.length) q.set("price", prices.join(","));
  return `${location.origin}${location.pathname}?${q}`;
}

shareBtn.addEventListener("click", async () => {
  if (!pin) return;
  const url = viewUrl();
  clearViewStatus();
  if (await copyText(url)) {
    viewStatusEl.textContent = "Link copied.";
  } else {
    // Clipboard blocked: show the link selected so it can be copied by hand
    viewStatusEl.textContent = "Copy this link:";
    shareUrlEl.value = url;
    shareUrlEl.hidden = false;
    shareUrlEl.select();
  }
});

// Restore a shared view. Anything missing or unrecognised is ignored.
function applySharedView() {
  const q = new URLSearchParams(location.search);
  if (!q.has("pin")) return;

  const mode = q.get("mode");
  if (mode === "time" || mode === "distance") {
    radiusMode = mode;
    radiusModeInputs.forEach(i => { i.checked = i.value === radiusMode; });
    fillRadiusOptions();
  }
  if (RADIUS_OPTIONS[radiusMode].includes(Number(q.get("r")))) radiusSelect.value = q.get("r");
  cuisineFilter.value = CUISINES.includes(q.get("cuisine")) ? q.get("cuisine") : "";
  const prices = (q.get("price") || "").split(",");
  priceFilters.forEach(b => { b.checked = prices.includes(b.value); });
  favOnly.checked = false; // the browser may have restored it, and it would hide shared results
  applyFilters();

  const [lat, lng] = q.get("pin").split(",").map(Number);
  if (Number.isFinite(lat) && Number.isFinite(lng)) {
    if (insideArea(lat, lng)) map.setView([lat, lng], 15, { animate: false });
    setPin(L.latLng(lat, lng)); // warns if the point is outside the area
  }
  // Drop the parameters so a later reload does not jump back to this pin
  history.replaceState(null, "", location.pathname);
}

radiusModeInputs.forEach(input => input.addEventListener("change", () => {
  if (!input.checked) return;
  radiusMode = input.value === "distance" ? "distance" : "time";
  fillRadiusOptions();
  refreshRadius();
}));
radiusSelect.addEventListener("change", refreshRadius);
document.addEventListener("pinchange", refreshRadius);
fillRadiusOptions();

// ---------- Food spots: read from the database (via /api/locations) and draw as pins ----------
// (spotLayer and spotMarkers are defined with the other map layers near the top)
const spotsStatusEl = document.getElementById("spots-status");
let creatorStatus = "loading";          // "loading" | "ok" | "error"

// Small helper: build an element with text (textContent, so data can never inject HTML)
function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined && text !== null) node.textContent = text;
  return node;
}

// Pill-shaped marker showing the price level. Visited spots get a check mark
// (not color alone) so the difference is clear to everyone.
// rank > 0 puts the result number in front (F7); near = translucent "just outside the radius" pin
function spotIcon(spot, rank = 0, near = false) {
  const mark = spot.visited ? "\u2713 " : "";
  const cls = "spot-pin" + (spot.visited ? " is-visited" : "") +
    (spot.source === "community" ? " is-community" : "") + (near ? " is-near" : "");
  return pillIcon(el("span", cls, pinLabel(rank, mark + spot.priceLevel)));
}

// Dish photo element for a spot, or null if there isn't a usable one.
// Only images from our own images/ folder are allowed.
function dishPhoto(spot, className) {
  const img = spot.dishImage;
  if (!img || !/^images\/[\w\-./]+$/.test(img) || img.includes("..")) return null;
  const pic = el("img", className);
  pic.alt = spot.signatureDish ? `Signature dish: ${spot.signatureDish}` : "";
  pic.loading = "lazy";
  pic.addEventListener("error", () => pic.remove()); // hide if the file is missing
  pic.src = img;
  return pic;
}

// Popup content for one spot
function spotPopup(spot) {
  const box = el("div", "spot-popup");

  const pic = dishPhoto(spot, "spot-img");
  if (pic) box.appendChild(pic);
  box.appendChild(sourceTag(spot.source === "community" ? "community" : "curated"));

  box.appendChild(el("h3", "spot-name", spot.name));
  box.appendChild(favButton(spot));
  box.appendChild(el("p", "spot-meta",
    [spot.cuisine, spot.priceLevel, spot.neighbourhood].filter(Boolean).join(" \u00B7 ")));
  if (spot.signatureDish) {
    const dish = el("p", "spot-dish");
    dish.appendChild(el("strong", null, "Signature dish: "));
    dish.appendChild(document.createTextNode(spot.signatureDish));
    box.appendChild(dish);
  }
  const dist = distanceText(spot);
  if (dist) box.appendChild(el("p", "spot-meta", dist));
  box.appendChild(el("p", "spot-visit",
    spot.visited ? `Visited${spot.visitedOn ? " on " + spot.visitedOn : ""}` : "Not visited yet"));

  // Only link out to https URLs
  if (typeof spot.mapsUrl === "string" && spot.mapsUrl.startsWith("https://")) {
    const a = el("a", "spot-link", "Open in Google Maps");
    a.href = spot.mapsUrl;
    a.target = "_blank";
    a.rel = "noopener noreferrer";
    box.appendChild(a);
  }
  return box;
}

// Card shown when hovering over a food spot (similar to a Google Maps place card).
// Built with textContent, so database values can never inject HTML.
function spotCard(spot) {
  const card = el("div", "spot-card");

  const pic = dishPhoto(spot, "spot-card-img");
  if (pic) card.appendChild(pic);

  const body = el("div", "spot-card-body");
  body.appendChild(el("p", "spot-card-name", spot.name));

  const kind = [spot.cuisine, spot.priceLevel].filter(Boolean).join(" \u00B7 ");
  if (kind) body.appendChild(el("p", "spot-card-meta", kind));

  const where = [spot.address, spot.neighbourhood].filter(Boolean).join(", ");
  if (where) body.appendChild(el("p", "spot-card-meta", where));

  if (spot.signatureDish) {
    body.appendChild(el("p", "spot-card-meta", `Signature dish: ${spot.signatureDish}`));
  }

  const dist = distanceText(spot);
  if (dist) body.appendChild(el("p", "spot-card-meta", dist));

  body.appendChild(el("p", "spot-card-visit",
    spot.visited ? `Visited${spot.visitedOn ? " on " + spot.visitedOn : ""}` : "Not visited yet"));

  card.appendChild(body);
  return card;
}

function addSpotMarker(spot) {
  // Skip bad rows rather than breaking the whole map
  if (!Number.isFinite(spot.lat) || !Number.isFinite(spot.lng)) return;
  const marker = L.marker([spot.lat, spot.lng], {
    icon: spotIcon(spot),
    // No native title here: it would show a second, plain tooltip on top of our card
    alt: `${spot.name} (${spot.cuisine}, ${spot.priceLevel})`
  });
  // Content is built each time it opens (functions, not nodes), so the F4 distance always
  // matches the current pin
  marker.bindTooltip(() => spotCard(spot), {
    direction: "auto",     // left or right of the pill, whichever has room
    offset: [24, 0],
    opacity: 1,
    className: "spot-tooltip"
  });
  marker.bindPopup(() => spotPopup(spot), { minWidth: 200, maxWidth: 260 });
  // Once the full popup is open, hide the hover card so they don't overlap
  marker.on("popupopen", () => marker.closeTooltip());
  marker.addTo(spotLayer);
  spotMarkers.set(spot.id, marker);
}

// Fetch all locations from the container's database and put them on the map
async function loadLocations() {
  try {
    const res = await fetch("/api/locations");
    if (!res.ok) throw new Error(`Server returned ${res.status}`);
    const { locations } = await res.json();

    spotLayer.clearLayers();
    spotMarkers.clear();
    spots = locations.filter(s => Number.isFinite(s.lat) && Number.isFinite(s.lng));
    locations.forEach(addSpotMarker);
    creatorStatus = "ok";
  } catch (err) {
    console.error("Could not load locations:", err);
    creatorStatus = "error";
  }
  updateSpotsStatus();
  refreshRadius(); // the user's own spots can still be listed
}

// One line summing up what each source holds
function updateSpotsStatus() {
  const parts = [];
  if (creatorStatus === "ok") {
    const visited = spots.filter(s => s.visited).length;
    parts.push(`${spots.length} team picks (${visited} visited)`);
  } else if (creatorStatus === "error") {
    parts.push("the team picks could not be loaded");
  }
  if (mineLoaded) parts.push(`${mySpots.length} saved by you`);
  if (othersLoaded) parts.push(`${otherSpots.length} shared by other users`);
  if (!parts.length) { spotsStatusEl.textContent = "Loading spots…"; return; }
  const text = parts.join(", ");
  spotsStatusEl.textContent = text.charAt(0).toUpperCase() + text.slice(1) + ". Click a pin for details.";
}

// ---------- "Show on map" checkboxes (creator / mine / others), remembered in localStorage ----------
function saveLayerChoices() {
  const choices = Object.fromEntries(Object.entries(GROUPS).map(([k, g]) => [k, g.on]));
  try { localStorage.setItem(LAYERS_KEY, JSON.stringify(choices)); } catch { /* storage blocked */ }
}

function setLayer(name, on) {
  const g = GROUPS[name];
  g.on = on;
  document.getElementById(g.box).checked = on;
  if (on) map.addLayer(g.layer); else map.removeLayer(g.layer);
  saveLayerChoices();
  if (name === "others" && on) loadOtherSpots(); // fetched lazily, and refreshed each time
  refreshRadius();
}

function setupLayerToggles() {
  let saved = {};
  try { saved = JSON.parse(localStorage.getItem(LAYERS_KEY) || "{}") || {}; } catch { /* use defaults */ }
  for (const [name, g] of Object.entries(GROUPS)) {
    if (typeof saved[name] === "boolean") g.on = saved[name];
    const box = document.getElementById(g.box);
    box.checked = g.on;
    if (g.on) map.addLayer(g.layer);
    box.addEventListener("change", () => setLayer(name, box.checked));
  }
  if (GROUPS.others.on) loadOtherSpots();
}

setupLayerToggles();
loadLocations();
loadMySpots();
applySharedView();

// ---------- Config from the container's environment variables (/api/config) ----------
// Shows the banner text and the image version in the footer. If the endpoint is
// unreachable, the page simply keeps working without them.
async function loadConfig() {
  try {
    const res = await fetch("/api/config", { cache: "no-store" });
    if (!res.ok) throw new Error(`Server returned ${res.status}`);
    const cfg = await res.json();
    // Walking speed and detour factor feed F3/F4; keep the defaults if a value is missing or bad
    if (Number.isFinite(cfg.walkMetersPerMin) && cfg.walkMetersPerMin > 0) travel.walkMetersPerMin = cfg.walkMetersPerMin;
    if (Number.isFinite(cfg.detourFactor) && cfg.detourFactor >= 1) travel.detourFactor = cfg.detourFactor;
    refreshRadius();

    const parts = [];
    if (cfg.bannerText) parts.push(cfg.bannerText);
    parts.push(`Version: ${cfg.version}`);
    document.getElementById("footer-text").textContent = parts.join(" | ");
  } catch (err) {
    console.warn("Could not load config:", err);
  }
}

loadConfig();
