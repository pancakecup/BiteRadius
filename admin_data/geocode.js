// Usage (from the BiteRadius folder): node admin_data/geocode.js admin_data/numba2.csv [row limit]
// Looks up each place name on OpenStreetMap Nominatim (1 request/second, results cached),
// then writes spots.sql (one clear match inside the map) and review.csv (check by hand).
const fs = require("node:fs");
const path = require("node:path");
const { insideArea } = require("../site/js/boundary.js");
const distance = (a, b) => // metres, flat-earth approximation
  Math.hypot((a.lat - b.lat) * 111_200, (a.lng - b.lng) * 80_500);

const [csvPath, limit] = process.argv.slice(2);
const dir = __dirname;
const cacheFile = path.join(dir, "geocode-cache.json");
const cache = fs.existsSync(cacheFile) ? JSON.parse(fs.readFileSync(cacheFile, "utf8")) : {};

// Greater Toronto Area, so "found, but outside the map" differs from "not found"
const VIEWBOX = "-79.95,43.95,-79.05,43.45";

function parseCsv(text) {
  const rows = [];
  let row = [], field = "", quoted = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (quoted) {
      if (c !== '"') field += c;
      else if (text[i + 1] === '"') { field += '"'; i++; }
      else quoted = false;
    } else if (c === '"') quoted = true;
    else if (c === ",") { row.push(field); field = ""; }
    else if (c === "\n") { row.push(field); rows.push(row); row = []; field = ""; }
    else if (c !== "\r") field += c;
  }
  if (field || row.length) { row.push(field); rows.push(row); }
  return rows;
}

async function search(q) {
  if (cache[q]) return cache[q];
  await new Promise((r) => setTimeout(r, 1100));
  const params = new URLSearchParams({
    q, format: "jsonv2", limit: "20", bounded: "1", viewbox: VIEWBOX,
    addressdetails: "1", extratags: "1", namedetails: "1",
  });
  const res = await fetch(`https://nominatim.openstreetmap.org/search?${params}`, {
    headers: { "User-Agent": "place-lookup-script/1.0", "Accept-Language": "en" },
  });
  // Stop on any error (including rate limiting); rerunning resumes from the cache
  if (!res.ok) throw new Error(`Nominatim returned ${res.status}`);
  cache[q] = await res.json();
  fs.writeFileSync(cacheFile, JSON.stringify(cache));
  return cache[q];
}

const norm = (s) => s.normalize("NFD").replace(/\p{M}/gu, "").toLowerCase()
  .replace(/&/g, "and").replace(/['’]/g, "").replace(/[^\p{L}\p{N}]+/gu, " ").trim();
const GENERIC = /\b(restaurant|cafe|toronto|downtown|takeout only|the)\b/g;
const core = (s) => norm(s).replace(GENERIC, " ").replace(/\s+/g, " ").trim();

// The result must be a business whose name matches, as whole words
function sameName(query, result) {
  const a = ` ${core(query)} `;
  return Object.values(result.namedetails || {}).some((n) => {
    const b = ` ${core(n)} `;
    if (a.trim().length < 3 || b.trim().length < 3) return a === b;
    // A shorter OSM name must still cover most of the query
    return b.includes(a) || (a.includes(b) && b.length >= a.length * 0.6);
  });
}

const FOOD_AMENITY = /^(restaurant|cafe|fast_food|bar|pub|ice_cream|food_court|marketplace|biergarten)$/;
const FOOD_SHOP = /^(bakery|pastry|confectionery|chocolate|deli|butcher|seafood|supermarket|grocery|convenience|greengrocer|coffee|tea|beverages|food|farm|cheese)$/;
const isFood = (r) => (r.category === "amenity" && FOOD_AMENITY.test(r.type)) ||
  (r.category === "shop" && FOOD_SHOP.test(r.type));

// OSM cuisine tag -> the cuisines table in biteradius.sql
const CUISINES = [
  ["Boba", /bubble_tea/],
  ["Japanese", /japanese|sushi|ramen|udon/], ["Chinese", /chinese|dumpling|cantonese|sichuan/],
  ["Korean", /korean/], ["Thai", /thai/], ["Vietnamese", /vietnamese|pho|banh_mi/],
  ["Indian", /indian/], ["Italian", /italian|pasta/], ["Mexican", /mexican|taco/],
  ["Middle Eastern", /middle_eastern|lebanese|turkish|kebab|shawarma|persian|falafel/],
  ["Caribbean", /caribbean|jamaican|trinidad/], ["Greek", /greek/], ["Burgers", /burger/],
  ["Pizza", /pizza/], ["Cafe/Bakery", /coffee|cafe|bakery|pastry/], ["Vegetarian/Vegan", /vegan|vegetarian/],
];
function cuisineOf(r) {
  for (const tag of (r.extratags?.cuisine || "").split(";")) {
    const hit = CUISINES.find(([, re]) => re.test(tag.trim()));
    if (hit) return hit[0];
  }
  return r.type === "cafe" || r.type === "bakery" ? "Cafe/Bakery" : "Other";
}

const sql = (s) => (s ? `'${s.replace(/'/g, "''")}'` : "NULL");
const csv = (s) => `"${String(s).replace(/"/g, '""')}"`;
const addressOf = (a) => [a.house_number, a.road].filter(Boolean).join(" ");
const hoodOf = (a) => a.neighbourhood || a.quarter || a.suburb || "";

(async () => {
  const [header, ...data] = parseCsv(fs.readFileSync(csvPath, "utf8").replace(/^﻿/, ""));
  const col = (row, name) => (row[header.indexOf(name)] || "").trim();
  const rows = data.filter((r) => col(r, "URL")).slice(0, limit ? Number(limit) : undefined);
  const values = [], review = [], seen = new Set();
  let outside = 0, done = 0;

  for (const row of rows) {
    const name = col(row, "Title"), url = col(row, "URL");
    const flag = (reason, hits = []) => review.push([name, reason,
      hits.map((h) => `${addressOf(h.address)}, ${hoodOf(h.address)} (${h.lat.toFixed(5)} ${h.lng.toFixed(5)}${h.in ? ", inside" : ""})`).join("; "), url]);
    if (++done % 25 === 0) console.error(`${done}/${rows.length}`);
    if (!name) { flag("no name"); continue; }

    // A branch named after another city must not match a Toronto branch
    if (/\((mississauga|markham|north york|scarborough|etobicoke|vaughan|richmond hill|brampton)\)/i.test(name)) {
      outside++;
      continue;
    }

    // Try the full name, then without a trailing "(...)" or " - ..." suffix
    const short = name.replace(/\s*\(.*?\)\s*/g, " ").split(/\s+[-–|]\s+|-\s+/)[0].trim();
    let hits = [];
    for (const q of new Set([name, short])) {
      hits = (await search(q)).filter((r) => isFood(r) && sameName(q, r));
      if (hits.length) break;
    }
    // Collapse the same business mapped twice (node and building) within 75 m
    const places = [];
    for (const r of hits) {
      const p = { ...r, lat: Number(r.lat), lng: Number(r.lon) };
      p.in = insideArea(p.lat, p.lng);
      if (!places.some((o) => distance(o, p) < 75)) places.push(p);
    }
    const inside = places.filter((p) => p.in);
    if (!places.length) flag("not found");
    else if (!inside.length) outside++;
    else if (places.length > 1) flag("several branches", places);
    else {
      const p = inside[0];
      const key = `${p.osm_type}${p.osm_id}`;
      if (seen.has(key)) { flag("same place as an earlier row", places); continue; }
      seen.add(key);
      const notes = [col(row, "Note"), col(row, "Comment")].filter(Boolean).join(" | ");
      values.push(`    (${sql(name)}, (SELECT cuisine_id FROM cuisines WHERE name = ${sql(cuisineOf(p))}),
     ${p.lat.toFixed(5)}, ${p.lng.toFixed(5)}, ${sql(addressOf(p.address))}, ${sql(hoodOf(p.address))},
     '$$', ${sql(url)}, ${sql(notes)})`);
    }
  }

  fs.writeFileSync(path.join(dir, "spots.sql"), values.length ? `-- Location data (c) OpenStreetMap contributors, ODbL.
-- price_level '$$' is a PLACEHOLDER and cuisine 'Other' means unknown: check both by hand.
INSERT OR IGNORE INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood, price_level, maps_url, notes)
VALUES
${values.join(",\n")};
` : "");
  fs.writeFileSync(path.join(dir, "review.csv"), "﻿" +
    [["Title", "Reason", "Candidates", "URL"], ...review].map((r) => r.map(csv).join(",")).join("\n") + "\n");
  const count = (reason) => review.filter((r) => r[1] === reason).length;
  console.log({ rows: rows.length, inSql: values.length, outside,
    notFound: count("not found"), severalBranches: count("several branches"),
    duplicate: count("same place as an earlier row"), noName: count("no name") });
})().catch((e) => { console.error(e.message); process.exit(1); });
