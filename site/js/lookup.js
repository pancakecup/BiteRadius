// What is under the pin: OpenStreetMap businesses, name suggestions and the click card.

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
  "https://overpass.kumi.systems/api/interpreter"
];
const ENDPOINT_TIMEOUT_MS = 8000;      // give up on a slow server and try the next one
const CACHE_MAX = 200;

const lookupCache = new Map();         // "lat,lng" (about 11 m grid) -> ranked features
let lookupSeq = 0;                     // ignore answers from clicks that are no longer current
let lookupCtrl = null;                 // lets a newer click cancel the request in flight
let lookupPopup = null;

const cacheKey = ll => `${ll.lat.toFixed(4)},${ll.lng.toFixed(4)}`;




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
