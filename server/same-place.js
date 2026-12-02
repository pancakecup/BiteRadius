// Decides whether two spots are the same business entered twice.
// Used by server.js (hides other users' spots that repeat a curated spot) and by
// test/same-place.test.js (fails CI when biteradius.sql holds the same place twice).

const SAME_PLACE_RADIUS_M = 30;

// Words that say nothing about which business it is
const STOPWORDS = new Set([
  "the", "and", "of", "a", "an", "co", "inc", "ltd",
  "toronto", "downtown", "dt", "yonge", "queen", "bloor", "street", "st", "west", "east",
  "cafe", "coffee", "restaurant", "kitchen", "bar", "house", "shop", "food", "foods",
  "bakery", "eatery", "grill"
]);

// Straight-line distance in metres (same formula as distanceM in site/js/util.js)
function distanceM(lat1, lng1, lat2, lng2) {
  const R = 6371000, rad = Math.PI / 180;
  const dLat = (lat2 - lat1) * rad, dLng = (lng2 - lng1) * rad;
  const h = Math.sin(dLat / 2) ** 2 +
            Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}

// "Molly Tea (Downtown)" -> ["molly", "tea"]; "Café" -> "cafe"
function nameWords(name) {
  return String(name)
    .normalize("NFD").replace(/[̀-ͯ]/g, "")
    .toLowerCase()
    .replace(/\([^)]*\)/g, " ")
    .replace(/[’']/g, "")
    .split(/[^\p{L}\p{N}]+/u)
    .filter(w => w.length > 1 && !STOPWORDS.has(w));
}

function shareNameWord(a, b) {
  const words = new Set(nameWords(a));
  return nameWords(b).some(w => words.has(w));
}

// The Google place ID inside a maps_url ("...!1s0x882b...:0x3868..."), or null
function placeId(mapsUrl) {
  return (String(mapsUrl || "").match(/!1s(0x[0-9a-f]+:0x[0-9a-f]+)/i) || [])[1]?.toLowerCase() || null;
}

// a, b: { name, lat, lng, mapsUrl? }. Returns the reason they match, or null.
function samePlace(a, b) {
  const idA = placeId(a.mapsUrl), idB = placeId(b.mapsUrl);
  if (idA && idA === idB) return "same Google place ID";
  const d = distanceM(a.lat, a.lng, b.lat, b.lng);
  if (d <= SAME_PLACE_RADIUS_M && shareNameWord(a.name, b.name)) {
    return `${Math.round(d)} m apart with a shared name word`;
  }
  return null;
}

module.exports = { samePlace, placeId, nameWords, distanceM, SAME_PLACE_RADIUS_M };
