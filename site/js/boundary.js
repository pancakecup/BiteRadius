// Service area for BiteRadius (approximate; tune the points below if needed)
//   North edge: Bloor St (west to east)      West edge: Dufferin St
//   East edge:  Bayview Ave                   South edge: Toronto waterfront (assumed)
// Points are [lat, lng], listed clockwise starting at Dufferin & Bloor.
const BOUNDARY = [
  // North edge, following Bloor St
  [43.6600, -79.4358], // Dufferin
  [43.6665, -79.4112], // Bathurst
  [43.6672, -79.4037], // Spadina
  [43.6700, -79.3900], // Bay
  [43.6709, -79.3860], // Yonge
  [43.6722, -79.3765], // Sherbourne
  [43.6735, -79.3665], // Bayview
  // East edge, following Bayview Ave south
  [43.6575, -79.3610], // Queen St E
  [43.6500, -79.3590], // Front/Mill St
  [43.6375, -79.3590], // waterfront
  // South edge, along the waterfront
  [43.6375, -79.4240],
  // West edge, following Dufferin St north
  [43.6425, -79.4315], // Queen St W
];

// Ray-casting point-in-polygon test. Returns true if (lat, lng) is inside the area.
function insideArea(lat, lng, poly = BOUNDARY) {
  let inside = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const [yi, xi] = poly[i];
    const [yj, xj] = poly[j];
    const crosses = (yi > lat) !== (yj > lat) &&
      lng < ((xj - xi) * (lat - yi)) / (yj - yi) + xi;
    if (crosses) inside = !inside;
  }
  return inside;
}

if (typeof module !== "undefined") module.exports = { BOUNDARY, insideArea };
