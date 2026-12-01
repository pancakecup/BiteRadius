// Start-up. Loaded last, so every function it needs already exists.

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
