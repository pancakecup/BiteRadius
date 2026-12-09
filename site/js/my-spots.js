// Spots saved by users: loading, markers, cards and the add form.

// ---------- User-curated spots (a separate database on the server, see server/user-store.js) ----------
// "Mine":   spots saved from this device. An anonymous HttpOnly cookie identifies the device, so
//           there is no sign-in; clearing cookies or switching browsers loses access to them.
// "Others": spots other users shared and the team approved (who added them is never sent).
// "Copy SQL" still turns one of my spots into an INSERT for server/data/biteradius.sql, which is
// how a spot joins the creator's picks. It only shows in admin mode (see ADMIN_MODE).
// Same list as the cuisines table in server/data/biteradius.sql (the server checks against it)
const CUISINES = ["Japanese", "Chinese", "Korean", "Thai", "Vietnamese", "Indian", "Italian", "Mexican",
  "Middle Eastern", "Caribbean", "Greek", "Burgers", "Pizza", "Cafe/Bakery", "Vegetarian/Vegan",
  "Bar", "Sandwich", "Dessert", "Boba", "Fish (Cooked)", "Fish (Raw)", "Other"];
const PRICE_LEVELS = ["$", "$$", "$$$"];
const LEGACY_MARKS_KEY = "biteradius.userMarks.v1"; // browser-only marks from before the server store

// Admin mode shows maintainer tools (Copy SQL). Turn it on with ?admin=1 and off with ?admin=0;
// the choice is kept in localStorage because applySharedView strips the query string.
// It only hides UI, it is not access control: the SQL holds nothing the user doesn't already have.
const ADMIN_KEY = "biteradius.admin.v1";
const ADMIN_MODE = (() => {
  const flag = new URLSearchParams(location.search).get("admin");
  try {
    if (flag === "1") localStorage.setItem(ADMIN_KEY, "1");
    else if (flag === "0") localStorage.removeItem(ADMIN_KEY);
    return localStorage.getItem(ADMIN_KEY) === "1";
  } catch {
    return flag === "1"; // storage blocked: only for this page load
  }
})();

let mySpots = [];
let otherSpots = [];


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
  const group = GROUPS.mine;
  if (group.status !== "ok") group.status = "loading";
  try {
    const data = await api("GET", "/api/user-locations?include=mine");
    mySpots = (data.mine || []).filter(validUserSpot);
    group.status = "ok";
    drawUserSpots("mine", mySpots);
  } catch (err) {
    console.warn("Could not load your spots:", err);
    if (group.status !== "ok") group.status = "error";
  }
  updateSpotsStatus();
  refreshRadius();
  migrateLegacyMarks();
}

// Called every time "Other users' spots" is ticked, so newly shared spots show up, and once when
// the radius is empty, to learn whether ticking the box would help
async function loadOtherSpots() {
  const group = GROUPS.others;
  if (group.status !== "ok") group.status = "loading";
  try {
    const data = await api("GET", "/api/user-locations?include=others");
    otherSpots = (data.others || []).filter(validUserSpot);
    group.status = "ok";
    drawUserSpots("others", otherSpots);
  } catch (err) {
    console.warn("Could not load other users' spots:", err);
    if (group.status !== "ok") group.status = "error";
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
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, source)
VALUES
    (${sqlStr(m.name)},
     (SELECT cuisine_id FROM cuisines WHERE name = ${sqlStr(m.cuisine)}),
     ${m.lat.toFixed(5)}, ${m.lng.toFixed(5)}, ${sqlStr(m.address)}, ${sqlStr(m.neighbourhood)},
     ${sqlStr(m.priceLevel)}, 0, ${sqlStr(m.signatureDish)}, NULL, NULL, ${sqlStr(mapsUrl)}, 'community');`;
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
  // Same hover card as the team's spots (built from DOM nodes, so names can never be read as HTML)
  marker.bindTooltip(() => spotCard(spot, { where: userSpotWhere(spot) }), {
    direction: "auto",
    offset: [24, 0],
    opacity: 1,
    className: "spot-tooltip"
  });
  // Built each time it opens, so the distance matches the current pin
  marker.bindPopup(() => userSpotCard(spot, kind), { minWidth: 200, maxWidth: 260 });
  marker.on("popupopen", () => marker.closeTooltip());
  marker.addTo(GROUPS[kind].layer);
  GROUPS[kind].markers.set(spot.id, marker);
  return marker;
}

// ----- Location line for a user spot -----
// The saved address when there is one. Otherwise an approximate place: the street Nominatim finds
// at the pin (looked up when the popup opens, never on hover, and cached per spot), else the
// neighbourhood, else the coordinates.
const approxPlaces = new Map(); // spot id -> label once known ("" = nothing found), or the Promise in flight

function approxPlace(spot) {
  if (!approxPlaces.has(spot.id)) {
    const lookup = geocodeLabel(spot)
      .then(r => { approxPlaces.set(spot.id, r.label); return r.label; })
      .catch(err => {
        console.warn("Approximate location lookup failed:", err);
        approxPlaces.delete(spot.id); // try again next time the popup opens
        return "";
      });
    approxPlaces.set(spot.id, lookup);
  }
  return approxPlaces.get(spot.id);
}

function userSpotWhere(spot) {
  if (spot.address) return [spot.address, spot.neighbourhood].filter(Boolean).join(", ");
  const near = approxPlaces.get(spot.id);
  if (typeof near === "string" && near) return `Approximate location: near ${near}`;
  if (spot.neighbourhood) return `Approximate location: ${spot.neighbourhood}`;
  return `Approximate location: ${spot.lat.toFixed(4)}, ${spot.lng.toFixed(4)}`;
}

// Popup line that fills in the approximate place once the lookup returns
function userSpotWhereLine(spot) {
  const line = el("p", "lookup-row", userSpotWhere(spot));
  if (!spot.address && typeof approxPlaces.get(spot.id) !== "string") {
    approxPlace(spot).then(() => { line.textContent = userSpotWhere(spot); });
  }
  return line;
}

// Card for a user spot (the marker's popup): the team card's layout (cuisine emoji in place of a
// photo, tag, name, details, Google Maps link), then this spot's status and actions
function userSpotCard(spot, kind) {
  const box = spotPopup(spot, {
    tag: kind,
    where: userSpotWhereLine(spot),
    mapsUrl: `https://www.google.com/maps/search/?api=1&query=${spot.lat},${spot.lng}`
  });
  box.classList.add("mark-card");

  if (kind === "others") {
    box.appendChild(el("p", "lookup-badge", "Shared by another BiteRadius user. Details not verified."));
    return box;
  }

  box.appendChild(el("p", "lookup-badge", visibilityText(spot)));
  const error = el("p", "lookup-msg is-warn");
  error.setAttribute("role", "alert");

  const actions = el("div", "mark-actions");
  if (ADMIN_MODE) {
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
    actions.appendChild(copy);
  }
  const remove = el("button", "mark-btn danger", "Remove");
  remove.type = "button";
  onPress(remove, () => removeMySpot(spot, remove, error));
  actions.appendChild(remove);
  box.appendChild(actions);
  box.appendChild(error);
  return box;
}

function visibilityText(spot) {
  let who = "Private: only you can see it.";
  if (spot.visibility === "public") {
    who = spot.approved
      ? "Shared: other users see its name and place."
      : "Waiting for approval: only you can see it until the team approves it.";
  }
  return `${who} Saved on this device; clearing cookies loses access.`;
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
  const shareLabel = el("label", "mark-check", " Share with other users once approved (name and place only)");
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
