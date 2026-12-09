// The map, its layers, the pin and "Use my location".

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
// group (setupLayerToggles, in main.js). The results list follows the same choices.
const spotLayer = L.layerGroup();      // creator's database (curated + community rows), /api/locations
const mineLayer = L.layerGroup();      // spots saved from this device, /api/user-locations
const othersLayer = L.layerGroup();    // other users' shared spots, fetched when the box is ticked
const spotMarkers = new Map();         // id -> Leaflet marker (one map per layer)
const mineMarkers = new Map();
const othersMarkers = new Map();

// status: "idle" (never requested) | "loading" | "ok" | "error". A failed reload keeps "ok".
const GROUPS = {
  creator: { layer: spotLayer,   markers: spotMarkers,   box: "chk-creator", on: true,  status: "idle" },
  mine:    { layer: mineLayer,   markers: mineMarkers,   box: "chk-mine",    on: true,  status: "idle" },
  others:  { layer: othersLayer, markers: othersMarkers, box: "chk-others",  on: false, status: "idle" }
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

// Nominatim lookup with no side effects: { street, area, label } for a point (any may be "")
async function geocodeLabel(latlng) {
  const url = "https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=18&accept-language=en" +
              `&lat=${latlng.lat}&lon=${latlng.lng}`;
  const res = await fetch(url);
  if (!res.ok) throw new Error(`Geocoder returned ${res.status}`);
  const a = (await res.json()).address || {};
  const street = [a.house_number, a.road].filter(Boolean).join(" ");
  const area = a.neighbourhood || a.suburb || "";
  const label = [street || a.amenity || a.building || a.road, area].filter(Boolean).join(", ");
  return { street, area, label };
}

async function reverseGeocode(latlng) {
  const seq = ++geocodeSeq;
  try {
    const { street, area, label } = await geocodeLabel(latlng);
    if (seq !== geocodeSeq) return; // a newer click happened

    pinGeo = { key: cacheKey(latlng), address: street, neighbourhood: area };
    if (label) showStatus(`Pin set near ${label}.`, true);
  } catch (err) {
    console.warn("Reverse geocoding failed, keeping coordinates:", err);
  }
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

function clearPin() {
  if (!pin) return;
  locateSeq++;       // a location request still waiting must not bring the pin back
  geocodeSeq++;      // nor may a late address overwrite the status line
  cancelLookup();
  map.closePopup();  // the pin's card or add form, or a spot popup showing a distance from the pin
  pin.remove();
  pin = null;
  pinGeo = null;
  showStatus(DEFAULT_STATUS, false);
  document.dispatchEvent(new CustomEvent("pinchange", { detail: null }));
  document.getElementById("locate-btn").focus(); // the clear button is now disabled
}

document.getElementById("clear-pin-btn").addEventListener("click", clearPin);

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
