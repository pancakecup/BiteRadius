-- BiteRadius TEST database (SQLite): schema + 5 sample locations
-- Run with: sqlite3 biteradius.db < biteradius.sql

PRAGMA foreign_keys = ON;

-- ---------- Lookup table: allowed cuisines ----------
CREATE TABLE IF NOT EXISTS cuisines (
    cuisine_id  INTEGER PRIMARY KEY AUTOINCREMENT,
    name        TEXT NOT NULL UNIQUE
);

INSERT OR IGNORE INTO cuisines (name) VALUES
    ('Japanese'), ('Chinese'), ('Korean'), ('Thai'), ('Vietnamese'),
    ('Indian'), ('Italian'), ('Mexican'), ('Middle Eastern'), ('Caribbean'),
    ('Greek'), ('Burgers'), ('Pizza'), ('Cafe/Bakery'), ('Vegetarian/Vegan'),
    ('Bar'), ('Sandwich'), ('Dessert'), ('Fish (Cooked)'), ('Fish (Raw)'),
    ('Other');

-- ---------- Main table: one row per food spot ----------
CREATE TABLE IF NOT EXISTS locations (
    location_id     INTEGER PRIMARY KEY AUTOINCREMENT,

    name            TEXT    NOT NULL,
    cuisine_id      INTEGER NOT NULL REFERENCES cuisines(cuisine_id),

    -- Location (what the map uses). Bounds match the service area in boundary.js.
    latitude        REAL    NOT NULL CHECK (latitude  BETWEEN 43.6375 AND 43.6735),
    longitude       REAL    NOT NULL CHECK (longitude BETWEEN -79.4358 AND -79.3590),
    address         TEXT,
    neighbourhood   TEXT,

    -- General pricing, set manually: $, $$, or $$$
    price_level     TEXT    NOT NULL CHECK (price_level IN ('$', '$$', '$$$')),

    -- Visited tracking (0 = not yet, 1 = visited)
    visited         INTEGER NOT NULL DEFAULT 0 CHECK (visited IN (0, 1)),
    visited_on      TEXT,   -- ISO date, e.g. '2026-11-20' (optional)

    -- Signature dish + image of the dish (store a path or URL, not the file itself)
    signature_dish  TEXT,
    dish_image      TEXT,   -- e.g. 'images/dishes/tonkotsu-ramen.jpg'

    -- Optional extras
    rating          REAL    CHECK (rating IS NULL OR rating BETWEEN 0 AND 5),
    maps_url        TEXT,
    notes           TEXT,

    -- Who added the spot: 'curated' = the BiteRadius team, 'community' = submitted by a user
    -- (usually a map mark exported with Copy SQL and merged through a pull request)
    source          TEXT    NOT NULL DEFAULT 'curated' CHECK (source IN ('curated', 'community')),

    created_at      TEXT    NOT NULL DEFAULT (datetime('now')),

    -- A visit date only makes sense if the spot is marked visited
    CHECK (visited = 1 OR visited_on IS NULL),
    -- No accidental duplicates at the same spot
    UNIQUE (name, latitude, longitude)
);

CREATE INDEX IF NOT EXISTS idx_locations_cuisine ON locations(cuisine_id);
CREATE INDEX IF NOT EXISTS idx_locations_price   ON locations(price_level);
CREATE INDEX IF NOT EXISTS idx_locations_coords  ON locations(latitude, longitude);

-- ---------- Convenience view: cuisine shown by name ----------
CREATE VIEW IF NOT EXISTS v_locations AS
SELECT
    l.location_id, l.name, c.name AS cuisine,
    l.latitude, l.longitude, l.address, l.neighbourhood,
    l.price_level, l.visited, l.visited_on,
    l.signature_dish, l.dish_image, l.rating, l.maps_url, l.notes, l.source
FROM locations l
JOIN cuisines c ON c.cuisine_id = l.cuisine_id;

-- ---------- TEST DATA: 5 fictional spots (names are placeholders; coordinates are approximate neighbourhood locations inside the service area) ----------
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url)
VALUES
    ('Test Ramen House',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.6544, -79.4007, '1 Test St', 'Kensington Market',
     '$$', 1, '2026-11-20', 'Tonkotsu ramen', 'images/dishes/tonkotsu-ramen.jpg', 4.6,
     'https://www.google.com/maps/search/?api=1&query=Test+Ramen+House+Toronto'),

    ('Test Taqueria',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     43.6489, -79.3965, '2 Test Ave', 'Queen West',
     '$', 0, NULL, 'Al pastor tacos', 'images/dishes/al-pastor-tacos.jpg', 4.4,
     'https://www.google.com/maps/search/?api=1&query=Test+Taqueria+Toronto'),

    ('Test Trattoria',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Italian'),
     43.6650, -79.3920, '3 Test Rd', 'Yorkville',
     '$$$', 0, NULL, 'Cacio e pepe', 'images/dishes/cacio-e-pepe.jpg', 4.7,
     'https://www.google.com/maps/search/?api=1&query=Test+Trattoria+Toronto'),

    ('Test Pho Palace',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.6529, -79.3980, '4 Test Blvd', 'Chinatown',
     '$', 1, '2026-11-24', 'Beef pho', 'images/dishes/beef-pho.jpg', 4.5,
     'https://www.google.com/maps/search/?api=1&query=Test+Pho+Palace+Toronto'),

    ('Test Bakery',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.6490, -79.3700, '5 Test Lane', 'St. Lawrence',
     '$$', 0, NULL, 'Almond croissant', 'images/dishes/almond-croissant.jpg', 4.3,
     'https://www.google.com/maps/search/?api=1&query=Test+Bakery+Toronto');

-- ---------- TEST DATA: 1 fictional community submission (source = 'community') ----------
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Test Dumpling Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.6560, -79.3950, '6 Test Way', 'Grange Park',
     '$', 0, 'Pork and chive dumplings', NULL, NULL,
     'https://www.google.com/maps/search/?api=1&query=Test+Dumpling+Bar+Toronto',
     'Cash only. Submitted by a user, not yet visited by the BiteRadius team.', 'community');
