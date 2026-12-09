// The team's spots from /api/locations: markers, popups and hover cards.

// ---------- Food spots: read from the database (via /api/locations) and draw as pins ----------
// (spotLayer and spotMarkers are defined with the other map layers in map.js)
const spotsStatusEl = document.getElementById("spots-status");

// Pill-shaped marker showing the price level. Visited spots get a check mark
// (not color alone) so the difference is clear to everyone.
// rank > 0 puts the result number in front (F7); near = translucent "just outside the radius" pin
function spotIcon(spot, rank = 0, near = false) {
  const mark = spot.visited ? "\u2713 " : "";
  const cls = "spot-pin" + (spot.visited ? " is-visited" : "") +
    (spot.source === "community" ? " is-community" : "") + (near ? " is-near" : "");
  return pillIcon(el("span", cls, pinLabel(rank, mark + spot.priceLevel)));
}

// Stand-in picture for a spot without a photo, by cuisine
const CUISINE_ICONS = {
  "Japanese": "🍜", "Chinese": "🥟", "Korean": "🍲", "Thai": "🍛", "Vietnamese": "🥖",
  "Indian": "🌶️", "Italian": "🍝", "Mexican": "🌮", "Middle Eastern": "🥙", "Caribbean": "🍗",
  "Greek": "🥗", "Burgers": "🍔", "Pizza": "🍕", "Cafe/Bakery": "🥐", "Vegetarian/Vegan": "🥦",
  "Bar": "🍺", "Sandwich": "🥪", "Dessert": "🍰", "Boba": "🍵", "Fish (Cooked)": "🐟",
  "Fish (Raw)": "🍣", "Other": "🍽️"
};

function dishPlaceholder(spot, className) {
  const box = el("div", `${className} dish-placeholder`, CUISINE_ICONS[spot.cuisine] || CUISINE_ICONS.Other);
  box.setAttribute("aria-hidden", "true"); // decoration: the cuisine is already shown as text
  return box;
}

// Dish photo element for a spot, or the cuisine placeholder if there isn't a usable one.
// Only images from our own images/ folder are allowed.
function dishPhoto(spot, className) {
  const img = spot.dishImage;
  if (!img || !/^images\/[\w\-./]+$/.test(img) || img.includes("..")) {
    return dishPlaceholder(spot, className);
  }
  const pic = el("img", className);
  pic.alt = spot.signatureDish ? `Signature dish: ${spot.signatureDish}` : "";
  pic.loading = "lazy";
  // The file is missing: swap in the placeholder
  pic.addEventListener("error", () => pic.replaceWith(dishPlaceholder(spot, className)));
  pic.src = img;
  return pic;
}

// Popup content for one spot. User spots (my-spots.js) reuse it with options:
//   tag: the source tag kind; where: a node for the location line; mapsUrl: link when the spot has none
function spotPopup(spot, opts = {}) {
  const box = el("div", "spot-popup");

  box.appendChild(dishPhoto(spot, "spot-img"));
  box.appendChild(sourceTag(opts.tag || (spot.source === "community" ? "community" : "curated")));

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
  if (opts.where) box.appendChild(opts.where);
  const dist = distanceText(spot);
  if (dist) box.appendChild(el("p", "spot-meta", dist));
  // User spots have no visited flag: leave the line out rather than say "Not visited yet"
  if (typeof spot.visited === "boolean") {
    box.appendChild(el("p", "spot-visit", spot.visited ? "Visited" : "Not visited yet"));
  }

  // Only link out to https URLs
  const mapsUrl = spot.mapsUrl || opts.mapsUrl;
  if (typeof mapsUrl === "string" && mapsUrl.startsWith("https://")) {
    const a = el("a", "spot-link", "Open in Google Maps");
    a.href = mapsUrl;
    a.target = "_blank";
    a.rel = "noopener noreferrer";
    box.appendChild(a);
  }
  return box;
}

// Card shown when hovering over a food spot (similar to a Google Maps place card).
// Built with textContent, so database values can never inject HTML.
// opts.where replaces the address line (user spots pass an approximate one when they have no address).
function spotCard(spot, opts = {}) {
  const card = el("div", "spot-card");

  card.appendChild(dishPhoto(spot, "spot-card-img"));

  const body = el("div", "spot-card-body");
  body.appendChild(el("p", "spot-card-name", spot.name));

  const kind = [spot.cuisine, spot.priceLevel].filter(Boolean).join(" \u00B7 ");
  if (kind) body.appendChild(el("p", "spot-card-meta", kind));

  const where = opts.where || [spot.address, spot.neighbourhood].filter(Boolean).join(", ");
  if (where) body.appendChild(el("p", "spot-card-meta", where));

  if (spot.signatureDish) {
    body.appendChild(el("p", "spot-card-meta", `Signature dish: ${spot.signatureDish}`));
  }

  const dist = distanceText(spot);
  if (dist) body.appendChild(el("p", "spot-card-meta", dist));

  if (typeof spot.visited === "boolean") {
    body.appendChild(el("p", "spot-card-visit", spot.visited ? "Visited" : "Not visited yet"));
  }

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
  const group = GROUPS.creator;
  if (group.status !== "ok") group.status = "loading";
  try {
    const res = await fetch("/api/locations");
    if (!res.ok) throw new Error(`Server returned ${res.status}`);
    const { locations } = await res.json();

    spotLayer.clearLayers();
    spotMarkers.clear();
    spots = locations.filter(s => Number.isFinite(s.lat) && Number.isFinite(s.lng));
    locations.forEach(addSpotMarker);
    group.status = "ok";
  } catch (err) {
    console.error("Could not load locations:", err);
    if (group.status !== "ok") group.status = "error";
  }
  updateSpotsStatus();
  refreshRadius(); // the user's own spots can still be listed
}

// One line summing up what each source holds
function updateSpotsStatus() {
  const parts = [];
  if (GROUPS.creator.status === "ok") {
    const visited = spots.filter(s => s.visited).length;
    parts.push(`${spots.length} team picks (${visited} visited)`);
  } else if (GROUPS.creator.status === "error") {
    parts.push("the team picks could not be loaded");
  }
  if (GROUPS.mine.status === "ok") parts.push(`${mySpots.length} saved by you`);
  if (GROUPS.others.status === "ok") parts.push(`${otherSpots.length} shared by other users`);
  if (!parts.length) { spotsStatusEl.textContent = "Loading spots…"; return; }
  const text = parts.join(", ");
  spotsStatusEl.textContent = text.charAt(0).toUpperCase() + text.slice(1) + ". Click a pin for details.";
}
