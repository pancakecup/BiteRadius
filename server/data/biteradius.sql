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
    ('Bar'), ('Sandwich'), ('Dessert'), ('Boba'), ('Fish (Cooked)'), ('Fish (Raw)'),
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

-- ---------- Team picks imported from admin_data/spots.sql ----------
-- Location data (c) OpenStreetMap contributors, ODbL.
-- price_level '$$' is a PLACEHOLDER and cuisine 'Other' means unknown: check both by hand.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood, price_level, maps_url, notes)
VALUES
    ('Ratelier', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64542, -79.41459, '9 Trinity Park Lane', 'Bellwoods',
     '$$', 'https://www.google.com/maps/place/Ratelier/data=!4m2!3m1!1s0x882b355180825e2f:0xe062b8df1e57763e', NULL),
    ('J San Sushi Bar', (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.65636, -79.37450, '186 Jarvis Street', 'Moss Park',
     '$$', 'https://www.google.com/maps/place/J+San+Sushi+Bar/data=!4m2!3m1!1s0x89d4cb1c82992d23:0x8cdb2a7033a3eee8', NULL),
    ('Vero Italian Sandwich Co.', (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64832, -79.39773, '477 Queen Street West', 'Alexandra Park',
     '$$', 'https://www.google.com/maps/place/Vero+Italian+Sandwich+Co./data=!4m2!3m1!1s0x882b3546da76024d:0x1372dd772f890ba0', NULL),
    ('Kajiken', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65050, -79.38936, '214 Queen Street West', 'Entertainment District',
     '$$', 'https://www.google.com/maps/place/Kajiken/data=!4m2!3m1!1s0x882b35005987345b:0xa4df91a3d1aa47f0', NULL),
    ('Bulldog Coffee', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66109, -79.37860, '89 Granby Street', 'Downtown',
     '$$', 'https://www.google.com/maps/place/Bulldog+Coffee/data=!4m2!3m1!1s0x882b34cd973fffff:0xa1320c236ce28ffe', NULL),
    ('Renso Pho-Potle', (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.64787, -79.40140, '506 Queen Street West', 'Alexandra Park',
     '$$', 'https://www.google.com/maps/place/Renso+Pho-Potle/data=!4m2!3m1!1s0x882b3532db408c99:0x1ed1db21594ac9e6', NULL),
    ('Dirty Laundry Bar', (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.64284, -79.42618, '1186 Queen Street West', 'Little Portugal',
     '$$', 'https://www.google.com/maps/place/Dirty+Laundry+Bar/data=!4m2!3m1!1s0x882b35a494263e79:0x3f488fa6278c67f0', NULL),
    ('The Fish Store & YuNes'' Sandwiches', (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.65491, -79.41624, '657 College Street', 'Little Italy',
     '$$', 'https://www.google.com/maps/place/The+Fish+Store+%26+YuNes''+Sandwiches/data=!4m2!3m1!1s0x882b34f1ad9649a1:0x9b5118dd7919fcb6', NULL),
    ('Track & Field', (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.65544, -79.41334, '582 College Street', 'Palmerston-Little Italy',
     '$$', 'https://www.google.com/maps/place/Track+%26+Field/data=!4m2!3m1!1s0x882b34f7be36fb85:0xbdeacb83feaa61fc', NULL),
    ('Peking Express', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65673, -79.36473, '217 Parliament Street', 'Regent Park',
     '$$', 'https://www.google.com/maps/place/Peking+Express/data=!4m2!3m1!1s0x89d4cb38a18d8151:0x4c9f7bf8ca134701', NULL),
    ('BIWON Korean Restaurant', (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.65307, -79.39684, '473 Dundas Street West', 'Discovery District',
     '$$', 'https://www.google.com/maps/place/BIWON+Korean+Restaurant/data=!4m2!3m1!1s0x882b34c47e776789:0xef942b34918d33de', NULL),
    ('Pokito', (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.64853, -79.39798, '420 Queen Street West', 'Alexandra Park',
     '$$', 'https://www.google.com/maps/place/Pokito/data=!4m2!3m1!1s0x882b34dc88bb5e99:0x2a42ab6e41f1d638', NULL),
    ('Heytea', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66339, -79.38366, '505 Yonge Street', 'Church-Wellesley',
     '$$', 'https://www.google.com/maps/place/Heytea/data=!4m2!3m1!1s0x882b35007ade3781:0xd88ceefad9ab535f', NULL),
    ('Elm Street Italian Deli', (SELECT cuisine_id FROM cuisines WHERE name = 'Italian'),
     43.65758, -79.38247, '15 Elm Street', 'Downtown',
     '$$', 'https://www.google.com/maps/place/Elm+Street+Italian+Deli/data=!4m2!3m1!1s0x882b35803e24e143:0x92d694ad9df9649a', NULL),
    ('NEW RETRO - BASEMENT BAR', (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.66354, -79.37072, '193 Carlton Street', 'Winchester Park',
     '$$', 'https://www.google.com/maps/place/NEW+RETRO+-+BASEMENT+BAR/data=!4m2!3m1!1s0x89d4cbdb0a49b339:0xe70789f57efb208', NULL),
    ('Mapo Korean BBQ', (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.66382, -79.41774, '708 Bloor Street West', 'Koreatown',
     '$$', 'https://www.google.com/maps/place/Mapo+Korean+BBQ/data=!4m2!3m1!1s0x882b348d010a7065:0xff1577d7300f8754', NULL),
    ('Tongdak', (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.65982, -79.37932, '50 Gerrard Street East', 'Downtown',
     '$$', 'https://www.google.com/maps/place/Tongdak/data=!4m2!3m1!1s0x89d4cb63414f9e25:0x34f508d2909d5ada', NULL),
    ('RAFFAELLA', (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.66551, -79.40749, '296 Brunswick Avenue', 'Harbord Village',
     '$$', 'https://www.google.com/maps/place/RAFFAELLA/data=!4m2!3m1!1s0x882b35fca8f822c7:0xcb0b4674a8c17e9a', NULL),
    ('Little Baba by Amal', (SELECT cuisine_id FROM cuisines WHERE name = 'Middle Eastern'),
     43.64390, -79.39948, '75 Portland Street', 'King West',
     '$$', 'https://www.google.com/maps/place/Little+Baba+by+Amal/data=!4m2!3m1!1s0x882b355ae9fdeea1:0xe704164a09bcd904', NULL),
    ('Sammie’s', (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.66487, -79.41298, '594 Bloor Street West', 'Koreatown',
     '$$', 'https://www.google.com/maps/place/Sammie%E2%80%99s/data=!4m2!3m1!1s0x882b352d6824e7a9:0x210632ef1942c191', NULL),
    ('555 Boat Noodles - Thai Mart', (SELECT cuisine_id FROM cuisines WHERE name = 'Thai'),
     43.66306, -79.38413, '2 Grosvenor Street', 'Bay-Cloverhill',
     '$$', 'https://www.google.com/maps/place/555+Boat+Noodles+-+Thai+Mart/data=!4m2!3m1!1s0x882b35e6df04af33:0x386c184c17929e12', NULL),
    ('Thai Mart Toronto', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.66312, -79.38400, 'Grosvenor Street', 'Bay-Cloverhill',
     '$$', 'https://www.google.com/maps/place/Thai+Mart+Toronto/data=!4m2!3m1!1s0x882b35befaea2ee1:0xe9406cc0ef4a4d7b', NULL),
    ('Beach Hill Smokehouse Downtown', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.66610, -79.38536, '620 Yonge Street', 'Church-Wellesley',
     '$$', 'https://www.google.com/maps/place/Beach+Hill+Smokehouse+Downtown/data=!4m2!3m1!1s0x882b356580377ed1:0x54696c9209829563', NULL),
    ('Au Pain Doré Bakery', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64871, -79.37271, '81 Front Street East', 'St. Lawrence',
     '$$', 'https://www.google.com/maps/place/Au+Pain+Dor%C3%A9+Bakery/data=!4m2!3m1!1s0x882b370e15b2e757:0x18e10307c4d3a1f3', NULL),
    ('Mother''s Dumplings', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65712, -79.39943, '421 Spadina Avenue', 'Downtown',
     '$$', 'https://www.google.com/maps/place/Mother''s+Dumplings/data=!4m2!3m1!1s0x882b34c10e3f31d3:0xe36431ff024b1f2', NULL),
    ('Dumpling House Restaurant', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65377, -79.39869, '328 Spadina Avenue', 'Kensington Market',
     '$$', 'https://www.google.com/maps/place/Dumpling+House+Restaurant/data=!4m2!3m1!1s0x882b34c396514419:0xd36007a96d7731be', NULL),
    ('Hot Pork', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.65093, -79.41337, '932 Dundas Street West', 'Bellwoods',
     '$$', 'https://www.google.com/maps/place/Hot+Pork/data=!4m2!3m1!1s0x882b35e85b98c1c7:0x44694cc6bfdcdce6', NULL),
    ('Ice Creamonology', (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     43.63930, -79.38491, 'Queens Quay West', 'Harbourfront-CityPlace',
     '$$', 'https://www.google.com/maps/place/Ice+Creamonology/data=!4m2!3m1!1s0x882b35cbb5508e0d:0x262926fbbfd08041', NULL),
    ('Mozy''s', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.63946, -79.42129, '114 Atlantic Avenue', 'Liberty Village',
     '$$', 'https://www.google.com/maps/place/Mozy''s/data=!4m2!3m1!1s0x882b350afd125a57:0xd70806ede883b48d', NULL),
    ('I am a cake', (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     43.65480, -79.37598, '67 Shuter Street', 'Downtown',
     '$$', 'https://www.google.com/maps/place/I+am+a+cake/data=!4m2!3m1!1s0x89d4cb99b1516a65:0x3ad41460d913a0bf', NULL),
    ('New Ho King', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65614, -79.39960, '410 Spadina Avenue', 'Kensington Market',
     '$$', 'https://www.google.com/maps/place/New+Ho+King/data=!4m2!3m1!1s0x882b34c170dc38b3:0xd6d2f0facf720cc1', NULL),
    ('Patois', (SELECT cuisine_id FROM cuisines WHERE name = 'Caribbean'),
     43.65198, -79.40819, '794 Dundas Street West', 'Bellwoods',
     '$$', 'https://www.google.com/maps/place/Patois/data=!4m2!3m1!1s0x882b34e8ac01f0ff:0x901c76c06ed7ca44', NULL),
    ('Bao House (Dundas)', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65509, -79.38618, '171 Dundas Street West', 'Downtown',
     '$$', 'https://www.google.com/maps/place/Bao+House+(Dundas)/data=!4m2!3m1!1s0x882b351aaa0cc133:0x237e8e40041847a2', NULL),
    ('Hokkaido Ramen Santouka', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65627, -79.37755, '91 Dundas Street East', 'Downtown',
     '$$', 'https://www.google.com/maps/place/Hokkaido+Ramen+Santouka/data=!4m2!3m1!1s0x89d4cb3507874299:0xd6ad3c341b8eb9b2', NULL),
    ('The Carbon Snack Bar', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.64554, -79.39539, '460 King Street West', 'Fashion District',
     '$$', 'https://www.google.com/maps/place/The+Carbon+Snack+Bar/data=!4m2!3m1!1s0x882b35c15383aff3:0xc29d92938425ddb4', NULL),
    ('ramen RAIJIN', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66517, -79.38611, '24 Wellesley Street West', 'Bay-Cloverhill',
     '$$', 'https://www.google.com/maps/place/ramen+RAIJIN/data=!4m2!3m1!1s0x882b34b3e03cb3e1:0x325dbee57d4a9f4f', NULL),
    ('Mildred''s Temple Kitchen', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.64015, -79.42002, '85 Snooker Street', 'Fort York-Liberty Village',
     '$$', 'https://www.google.com/maps/place/Mildred''s+Temple+Kitchen/data=!4m2!3m1!1s0x882b350160ce8023:0x5202e621726a7bad', NULL),
    ('Otto’s Berlin Döner', (SELECT cuisine_id FROM cuisines WHERE name = 'Middle Eastern'),
     43.65635, -79.40296, 'Augusta Avenue', 'Kensington Market',
     '$$', 'https://www.google.com/maps/place/Otto%E2%80%99s+Berlin+D%C3%B6ner/data=!4m2!3m1!1s0x882b35005bace9ab:0x88d87ded2cd897be', NULL),
    ('Golden Diner', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.66215, -79.37745, '105 Carlton Street', 'Downtown',
     '$$', 'https://www.google.com/maps/place/Golden+Diner/data=!4m2!3m1!1s0x89d4cb4b9dafe277:0x5060157cb951fcc6', NULL),
    ('Broken Rice', (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.66691, -79.38522, '613 Yonge Street', 'Church-Wellesley',
     '$$', 'https://www.google.com/maps/place/Broken+Rice/data=!4m2!3m1!1s0x882b35a696a13a6b:0xfb76493a907b6b38', NULL),
    ('Sleepy Pete''s', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65437, -79.40045, 'Kensington Avenue', 'Kensington Market',
     '$$', 'https://www.google.com/maps/place/Sleepy+Pete''s/data=!4m2!3m1!1s0x882b350c24c32441:0xe18c7f5ce32549c3', NULL),
    ('Okonomi House Restaurant', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66813, -79.38721, '23 Charles Street West', 'Bay-Cloverhill',
     '$$', 'https://www.google.com/maps/place/Okonomi+House+Restaurant/data=!4m2!3m1!1s0x882b34b1de4616e7:0x306a34bf4e72adbc', NULL),
    ('Richmond Station', (SELECT cuisine_id FROM cuisines WHERE name = 'Burgers'),
     43.65148, -79.37951, '1 Richmond Street West', 'Financial District',
     '$$', 'https://www.google.com/maps/place/Richmond+Station/data=!4m2!3m1!1s0x89d4cb3323f69325:0xc9f504d1e5cc85a0', NULL),
    ('The Fourth Man in the Fire Pizzeria', (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.65171, -79.40961, 'Dundas Street West', 'Bellwoods',
     '$$', 'https://www.google.com/maps/place/The+Fourth+Man+in+the+Fire+Pizzeria/data=!4m2!3m1!1s0x882b35b80fe171e1:0x5cb6aaf6be90f5c8', NULL),
    ('Teddy Beer', (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.66171, -79.42736, '928 Bloor Street West', 'Dovercourt',
     '$$', 'https://www.google.com/maps/place/Teddy+Beer/data=!4m2!3m1!1s0x882b35f8eef33f67:0x979726dede04646a', NULL),
    ('Three Dots Coffee Lab', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65403, -79.42375, '865 College Street', 'Trinity-Bellwoods',
     '$$', 'https://www.google.com/maps/place/Three+Dots+Coffee+Lab/data=!4m2!3m1!1s0x882b35d72b9a00f7:0xa01b0587e1b29337', NULL),
    ('Tokyo Kitchen', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66902, -79.38510, '20 Charles Street East', 'Church-Wellesley',
     '$$', 'https://www.google.com/maps/place/Tokyo+Kitchen/data=!4m2!3m1!1s0x882b34adee2cb8d3:0x28121aec1b1ecc56', NULL),
    ('Rustle & Still Café', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66462, -79.41303, 'Bloor Street West', 'Koreatown',
     '$$', 'https://www.google.com/maps/place/Rustle+%26+Still+Caf%C3%A9/data=!4m2!3m1!1s0x882b34926f48e669:0xaad6d6b83c111fa9', NULL),
    ('Hero Dumpling', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.66096, -79.38276, '437 Yonge Street', 'Downtown',
     '$$', 'https://www.google.com/maps/place/Hero+Dumpling/data=!4m2!3m1!1s0x882b35e205eb506f:0xeae6953a967a9953', NULL),
    ('The Daily Dumpling Wonton Co', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65481, -79.42124, '792 College Street', 'Trinity-Bellwoods',
     '$$', 'https://www.google.com/maps/place/The+Daily+Dumpling+Wonton+Co/data=!4m2!3m1!1s0x882b35829c0293df:0x493f91b5da71ce93', NULL),
    ('Project Seoul', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65546, -79.39871, '355A Spadina Avenue', 'Downtown',
     '$$', 'https://www.google.com/maps/place/Project+Seoul/data=!4m2!3m1!1s0x882b35005c308bd7:0x868d80c4446db0e7', NULL),
    ('Kyoto House', (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.65527, -79.38531, '143 Dundas Street West', 'Downtown',
     '$$', 'https://www.google.com/maps/place/Kyoto+House/data=!4m2!3m1!1s0x882b34cbe8783637:0x30de873d90c40f3', NULL),
    ('Butter & Blue', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65607, -79.39258, '7 Baldwin Street', 'Discovery District',
     '$$', 'https://www.google.com/maps/place/Butter+%26+Blue/data=!4m2!3m1!1s0x882b35b849e5a4a7:0xd202f86a43b6dc5', NULL),
    ('Bellwoods Brewery', (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.64703, -79.42018, '124 Ossington Avenue', 'Trinity-Bellwoods',
     '$$', 'https://www.google.com/maps/place/Bellwoods+Brewery/data=!4m2!3m1!1s0x882b34fea0d39f7d:0x4d36cbff946bfd76', NULL),
    ('Public Gardens Toronto', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.64439, -79.39965, '579 King Street West', 'King West',
     '$$', 'https://www.google.com/maps/place/Public+Gardens+Toronto/data=!4m2!3m1!1s0x882b35b77a62bcf1:0x6004c7507684505f', NULL),
    ('Coffee Pocket', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66399, -79.41705, '688a Bloor Street West', 'Koreatown',
     '$$', 'https://www.google.com/maps/place/Coffee+Pocket/data=!4m2!3m1!1s0x882b348cfe78bccf:0x8d0f64e413eb666f', NULL),
    ('Lamhan Banh Mi', (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.66341, -79.41860, '733 Bloor Street West', 'Koreatown',
     '$$', 'https://www.google.com/maps/place/Lamhan+Banh+Mi/data=!4m2!3m1!1s0x882b35e22ec7273b:0x646b5b8eecbabe86', NULL),
    ('Juicy Dumpling', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65265, -79.39843, '280 Spadina Avenue', 'Chinatown',
     '$$', 'https://www.google.com/maps/place/Juicy+Dumpling/data=!4m2!3m1!1s0x882b3500043c08ab:0xacd47b1c73955319', NULL),
    ('Banh Mi Nguyen Huong', (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.65366, -79.39864, '322 Spadina Avenue', 'Kensington Market',
     '$$', 'https://www.google.com/maps/place/Banh+Mi+Nguyen+Huong/data=!4m2!3m1!1s0x882b34c397f07a9b:0x90ef99828c7beb33', NULL),
    ('MATCHA MATCHA', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65450, -79.39108, 'Dundas Street West', 'Discovery District',
     '$$', 'https://www.google.com/maps/place/MATCHA+MATCHA/data=!4m2!3m1!1s0x89d4cb8e6034863b:0xb07fa1dc9d0d9d69', NULL),
    ('Hangout Street', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.65600, -79.36436, '181 Parliament Street', 'Regent Park',
     '$$', 'https://www.google.com/maps/place/Hangout+Street/data=!4m2!3m1!1s0x89d4cb5453b15895:0xeb0d45f2ff16bcc3', NULL),
    ('Sang-Ji Fried Bao (DownTown)', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.66863, -79.38567, 'Biscuit Lane', 'Church-Wellesley',
     '$$', 'https://www.google.com/maps/place/Sang-Ji+Fried+Bao+(DownTown)/data=!4m2!3m1!1s0x882b3555fabc87a3:0x3e8572e9de9c2c1e', NULL),
    ('Berkeley Cafe', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65001, -79.36386, '262 The Esplanade', 'East Bayfront Precinct',
     '$$', 'https://www.google.com/maps/place/Berkeley+Cafe/data=!4m2!3m1!1s0x89d4cb3a95ee77e1:0xe37d9291a455895b', NULL),
    ('Ohiru Cafe', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65724, -79.40464, '370 College Street', 'Harbord Village',
     '$$', 'https://www.google.com/maps/place/Ohiru+Cafe/data=!4m2!3m1!1s0x882b3597edf904df:0x5d1edf0c5785cbfa', NULL),
    ('Sarah & Tom', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66405, -79.41681, '682 Bloor Street West', 'Koreatown',
     '$$', 'https://www.google.com/maps/place/Sarah+%26+Tom/data=!4m2!3m1!1s0x882b348d8436478b:0x86ec4ae74c60d2cd', NULL),
    ('BOKU (Yonge St.)', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66399, -79.38441, '530 Yonge Street', 'Church-Wellesley',
     '$$', 'https://www.google.com/maps/place/BOKU+(Yonge+St.)/data=!4m2!3m1!1s0x882b35d3d9035ead:0x6bdd2cb5e3f45333', NULL),
    ('Kintaro Izakaya', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66418, -79.38018, '459 Church Street', 'Church-Wellesley',
     '$$', 'https://www.google.com/maps/place/Kintaro+Izakaya/data=!4m2!3m1!1s0x89d4cb4cb460039d:0xdff5afaa7f58b212', NULL),
    ('POCHA 1989', (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.66522, -79.38097, '542 Church Street', 'Church-Wellesley',
     '$$', 'https://www.google.com/maps/place/POCHA+1989/data=!4m2!3m1!1s0x882b3556c6fb319b:0xcd045375f8ee8e4f', NULL);
