// Favourites, filters, search radius, results list, "Surprise me" and shared links.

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

// The filters sit in a collapsed section, so its heading says when any are on
function paintFilterSummary() {
  const n = [cuisineFilter.value !== "", priceFilters.some(b => b.checked), favOnly.checked].filter(Boolean).length;
  document.getElementById("more-summary").textContent =
    "Filters and map layers" + (n ? ` (${n} filter${n > 1 ? "s" : ""} on)` : "");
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
const countBtn = document.getElementById("count-btn");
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
// spots (curated or community), my spots and other users' shared spots. Unticked layers are
// included too, so an empty radius can say what ticking them would reveal.
function resultEntries(from) {
  const entries = [
    ...spots.map(s => ({ kind: s.source === "community" ? "community" : "curated", item: s })),
    ...mySpots.map(s => ({ kind: "mine", item: s })),
    ...otherSpots.map(s => ({ kind: "others", item: s }))
  ];
  for (const e of entries) {
    e.layer = KIND_GROUP[e.kind];
    e.dist = from ? spotDistance(e.item, from) : null;
    e.item.dist = e.dist; // used by the spot's hover card and popup
  }
  return entries;
}

// The count button under the pin status; summary comes from countSummary, or is null with no pin
function paintCountButton(summary, sub = "") {
  countBtn.hidden = !summary;
  if (!summary) return;
  countBtn.className = `count-btn is-${summary.tone}`;
  document.getElementById("count-title").textContent = summary.title;
  document.getElementById("count-sub").textContent = sub;
}

countBtn.addEventListener("click", () => {
  const title = document.getElementById("results-title");
  title.focus({ preventScroll: true }); // keyboard and screen reader users move to the list too
  title.scrollIntoView({ block: "start" });
});

// Recompute distances, redraw the circle, update the count button and the results list. Called when
// the pin, the radius, the filters, the spots, the marks or the config change.
function refreshRadius() {
  const from = pin ? pin.getLatLng() : null;
  const loaded = resultEntries(from);
  const all = loaded.filter(e => GROUPS[e.layer].on);
  const entries = all.filter(e => matchesFilters(e.item)); // F9
  const filtered = filtersActive();
  hideMapPins(all.filter(e => !entries.includes(e)));
  shareBtn.disabled = !from;
  document.getElementById("clear-pin-btn").disabled = !from;
  clearViewStatus(); // an old surprise pick or link no longer matches what is shown
  paintFilterSummary();

  if (!from) {
    // No pin yet: list everything alphabetically, without distances, and show every map pin
    renderResults(entries.sort((a, b) => a.item.name.localeCompare(b.item.name)), false,
      filtered && all.length ? "No spots match these filters." : "");
    updateMapPins(entries, [], null);
    if (radiusCircle) radiusCircle.remove(); // the pin was cleared
    radiusCircle = null;
    paintCountButton(null);
    return;
  }

  const limit = radiusWalkM();
  const inside = entries.filter(e => e.dist.walkM <= limit).sort((a, b) => a.dist.walkM - b.dist.walkM);
  const label = radiusLabel(radiusMode, Number(radiusSelect.value));

  let plan = null;
  if (inside.length) {
    renderResults(inside, true, "");
  } else {
    if (GROUPS.others.status === "idle") loadOtherSpots(); // once; it refreshes again when done
    plan = emptyRadiusPlan(loaded, GROUPS, matchesFilters, limit);
    const nearest = plan.suggestions[0];
    const widen = nearest && RADIUS_OPTIONS[radiusMode].find(v => optionWalkM(v) >= nearest.dist.walkM);
    renderEmptyRadius(plan, `No ${filtered ? "matching spots" : "spots"} within a ${label}.`, filtered, widen);
  }
  updateMapPins(entries, inside, nextRadiusWalkM(), plan ? plan.suggestions : []);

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

  const first = inside[0];
  paintCountButton(countSummary(plan ? plan.state : "", inside.length, filtered, label),
    first ? `Closest: ${first.item.name}, ${formatMinutes(first.dist.walkMin)} walk ` +
            `(${formatDistance(first.dist.walkM)})` : "");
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
// option would add (and any suggested for an empty radius) are drawn translucent, and everything
// else is hidden. With no pin, every pin is shown without a number. Icons are only rebuilt when a pin's state changes.
function updateMapPins(entries, inside, nextLimit, suggested = []) {
  const ranks = new Map(inside.map((e, i) => [e, i + 1]));
  for (const e of entries) {
    const user = isUserKind(e.kind);
    const { markers, layer } = groupOf(e.kind);
    const marker = markers.get(e.item.id);
    if (!marker) continue;

    const rank = ranks.get(e) || 0;
    const near = !rank && !!e.dist &&
      (suggested.includes(e) || (nextLimit !== null && e.dist.walkM <= nextLimit));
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
  others:    { label: "Shared",    title: "Added by another BiteRadius user, details not verified" }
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

// outside = suggested although it is beyond the radius
function resultCard(entry, withDistance, rank, outside = false) {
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
  if (outside) body.appendChild(el("p", "result-outside", "Outside your radius"));

  // Ratings are hidden for now (F19); the rating column is still in the database and API
  const meta = [s.cuisine, s.priceLevel && `${s.priceLevel} ${PRICE_WORDS[s.priceLevel] || ""}`.trim()];
  body.appendChild(el("p", "result-meta", meta.filter(Boolean).join(" · ")));

  const where = [s.address, s.neighbourhood].filter(Boolean).join(", ");
  if (where) body.appendChild(el("p", "result-row", where));
  if (s.signatureDish) body.appendChild(labelledRow("Signature dish: ", s.signatureDish));

  if (entry.kind === "mine") {
    body.appendChild(el("p", "result-note", visibilityText(s)));
  } else if (entry.kind === "others") {
    body.appendChild(el("p", "result-note", "Shared by another user. Details not verified."));
  } else {
    body.appendChild(el("p", "result-visit",
      s.visited ? `Visited${s.visitedOn ? " on " + s.visitedOn : ""}` : "Not visited yet"));
    if (s.notes) body.appendChild(el("p", "result-note", s.notes));
  }

  const actions = el("div", "result-actions");
  const show = el("button", "mark-btn", "Show on map");
  show.type = "button";
  show.addEventListener("click", () => showOnMap(entry, outside));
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
  document.getElementById("results-title").textContent = !entries.length ? "Food spots"
    : `${entries.length} food spot${entries.length > 1 ? "s" : ""}`;
  resultsEl.textContent = "";
  if (!entries.length) {
    if (emptyText) resultsEl.appendChild(el("li", "result-empty", emptyText));
    return;
  }
  entries.forEach((e, i) => resultsEl.appendChild(resultCard(e, withDistance, withDistance ? i + 1 : 0)));
}

// Open the spot's own popup on the map (and bring the map into view on phones, where it sits above the list)
// withPin also zooms so that both the pin and the spot are in view
function showOnMap(entry, withPin = false) {
  const marker = groupOf(entry.kind).markers.get(entry.item.id);
  if (!marker || !map.hasLayer(marker)) return;
  document.getElementById("map").scrollIntoView({ block: "nearest" });
  if (withPin && pin) {
    map.fitBounds(L.latLngBounds([pin.getLatLng(), marker.getLatLng()]),
      { padding: [60, 60], maxZoom: 17, animate: false });
  }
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
