-- BiteRadius database (SQLite): schema + food spots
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

    -- No accidental duplicates at the same spot. test/same-place.test.js also fails on a repeated
    -- Google place ID, or on rows within 30 m whose names share a word. If two such rows really
    -- are different places, add a line anywhere in this file:
    --   -- not-a-duplicate: Name A | Name B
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
    l.price_level, l.visited,
    l.signature_dish, l.dish_image, l.rating, l.maps_url, l.notes, l.source
FROM locations l
JOIN cuisines c ON c.cuisine_id = l.cuisine_id;

-- ---------- Team picks imported from admin_data/spots.sql ----------
-- Location data (c) OpenStreetMap contributors, ODbL.
-- price_level '$$' is a PLACEHOLDER and cuisine 'Other' means unknown: check both by hand.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Ratelier', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64542, -79.41459, '9 Trinity Park Lane', 'Bellwoods',
     '$', 0, 'Matcha Cloud', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Ratelier/data=!4m2!3m1!1s0x882b355180825e2f:0xe062b8df1e57763e', 'TODO_NOTES', 'curated'),
    ('J San Sushi Bar', (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.65636, -79.37450, '186 Jarvis Street', 'Moss Park',
     '$$', 0, 'Torched Sushi Box', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/J+San+Sushi+Bar/data=!4m2!3m1!1s0x89d4cb1c82992d23:0x8cdb2a7033a3eee8', 'TODO_NOTES', 'curated'),
    ('Vero Italian Sandwich Co.', (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64832, -79.39773, '477 Queen Street West', 'Alexandra Park',
     '$$', 1, 'Smoke & Dolce', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Vero+Italian+Sandwich+Co./data=!4m2!3m1!1s0x882b3546da76024d:0x1372dd772f890ba0', 'TODO_NOTES', 'curated'),
    ('Kajiken', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65050, -79.38936, '214 Queen Street West', 'Entertainment District',
     '$$', 1, 'Unagi Aburasoba', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Kajiken/data=!4m2!3m1!1s0x882b35005987345b:0xa4df91a3d1aa47f0', 'TODO_NOTES', 'curated'),
    ('Bulldog Coffee', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66109, -79.37860, '89 Granby Street', 'Downtown',
     '$', 0, 'Seasame Bagel', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Bulldog+Coffee/data=!4m2!3m1!1s0x882b34cd973fffff:0xa1320c236ce28ffe', 'TODO_NOTES', 'curated'),
    ('Renso Pho-Potle', (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.64787, -79.40140, '506 Queen Street West', 'Alexandra Park',
     '$$', 0, 'Beef Dry Pho', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Renso+Pho-Potle/data=!4m2!3m1!1s0x882b3532db408c99:0x1ed1db21594ac9e6', 'TODO_NOTES', 'curated'),
    ('Dirty Laundry Bar', (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.64284, -79.42618, '1186 Queen Street West', 'Little Portugal',
     '$$', 0, 'Lithium', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Dirty+Laundry+Bar/data=!4m2!3m1!1s0x882b35a494263e79:0x3f488fa6278c67f0', 'TODO_NOTES', 'curated'),
    ('The Fish Store & YuNes'' Sandwiches', (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Cooked)'),
     43.65491, -79.41624, '657 College Street', 'Little Italy',
     '$$', 0, 'Catch of the Day', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/The+Fish+Store+%26+YuNes''+Sandwiches/data=!4m2!3m1!1s0x882b34f1ad9649a1:0x9b5118dd7919fcb6', 'TODO_NOTES', 'curated'),
    ('Track & Field', (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.65544, -79.41334, '582 College Street', 'Palmerston-Little Italy',
     '$$', 0, 'Fresh 2 Death', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Track+%26+Field/data=!4m2!3m1!1s0x882b34f7be36fb85:0xbdeacb83feaa61fc', 'TODO_NOTES', 'curated'),
    ('Peking Express', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65673, -79.36473, '217 Parliament Street', 'Regent Park',
     '$', 0, 'Mandarin Deluxe Special Fried Rice', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Peking+Express/data=!4m2!3m1!1s0x89d4cb38a18d8151:0x4c9f7bf8ca134701', 'TODO_NOTES', 'curated'),
    ('BIWON Korean Restaurant', (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.65307, -79.39684, '473 Dundas Street West', 'Discovery District',
     '$$', 0, 'Spicy Cheese Teokbokki', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/BIWON+Korean+Restaurant/data=!4m2!3m1!1s0x882b34c47e776789:0xef942b34918d33de', 'TODO_NOTES', 'curated'),
    ('Pokito', (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.64853, -79.39798, '420 Queen Street West', 'Alexandra Park',
     '$$', 0, 'Spam Musubi', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Pokito/data=!4m2!3m1!1s0x882b34dc88bb5e99:0x2a42ab6e41f1d638', 'TODO_NOTES', 'curated'),
    ('Heytea', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66339, -79.38366, '505 Yonge Street', 'Church-Wellesley',
     '$', 0, 'Cloud Jasmine Tea', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Heytea/data=!4m2!3m1!1s0x882b35007ade3781:0xd88ceefad9ab535f', 'TODO_NOTES', 'curated'),
    ('Elm Street Italian Deli', (SELECT cuisine_id FROM cuisines WHERE name = 'Italian'),
     43.65758, -79.38247, '15 Elm Street', 'Downtown',
     '$', 0, 'Tommy Gunn', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Elm+Street+Italian+Deli/data=!4m2!3m1!1s0x882b35803e24e143:0x92d694ad9df9649a', 'TODO_NOTES', 'curated'),
    ('NEW RETRO - BASEMENT BAR', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66354, -79.37072, '193 Carlton Street', 'Winchester Park',
     '$$', 0, 'Sashimi', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/NEW+RETRO+-+BASEMENT+BAR/data=!4m2!3m1!1s0x89d4cbdb0a49b339:0xe70789f57efb208', 'TODO_NOTES', 'curated'),
    ('Mapo Korean BBQ', (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.66382, -79.41774, '708 Bloor Street West', 'Koreatown',
     '$$', 0, 'Beef Ribeye', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Mapo+Korean+BBQ/data=!4m2!3m1!1s0x882b348d010a7065:0xff1577d7300f8754', 'TODO_NOTES', 'curated'),
    ('Tongdak', (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.65982, -79.37932, '50 Gerrard Street East', 'Downtown',
     '$$', 0, 'Tongdak', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Tongdak/data=!4m2!3m1!1s0x89d4cb63414f9e25:0x34f508d2909d5ada', 'TODO_NOTES', 'curated'),
    ('RAFFAELLA', (SELECT cuisine_id FROM cuisines WHERE name = 'Italian'),
     43.66551, -79.40749, '296 Brunswick Avenue', 'Harbord Village',
     '$$', 0, 'Vodka Rigatoni', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/RAFFAELLA/data=!4m2!3m1!1s0x882b35fca8f822c7:0xcb0b4674a8c17e9a', 'TODO_NOTES', 'curated'),
    ('Little Baba by Amal', (SELECT cuisine_id FROM cuisines WHERE name = 'Middle Eastern'),
     43.64390, -79.39948, '75 Portland Street', 'King West',
     '$$', 0, 'The Baba Box', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Little+Baba+by+Amal/data=!4m2!3m1!1s0x882b355ae9fdeea1:0xe704164a09bcd904', 'TODO_NOTES', 'curated'),
    ('Sammie’s', (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.66487, -79.41298, '594 Bloor Street West', 'Koreatown',
     '$', 0, 'Bourdain', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Sammie%E2%80%99s/data=!4m2!3m1!1s0x882b352d6824e7a9:0x210632ef1942c191', 'TODO_NOTES', 'curated'),
    ('555 Boat Noodles - Thai Mart', (SELECT cuisine_id FROM cuisines WHERE name = 'Thai'),
     43.66306, -79.38413, '2 Grosvenor Street', 'Bay-Cloverhill',
     '$$', 0, 'Boat Noodles', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/555+Boat+Noodles+-+Thai+Mart/data=!4m2!3m1!1s0x882b35e6df04af33:0x386c184c17929e12', 'TODO_NOTES', 'curated'),
    ('Beach Hill Smokehouse Downtown', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.66610, -79.38536, '620 Yonge Street', 'Church-Wellesley',
     '$$$', 0, 'Brisket', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Beach+Hill+Smokehouse+Downtown/data=!4m2!3m1!1s0x882b356580377ed1:0x54696c9209829563', 'TODO_NOTES', 'curated'),
    ('Mother''s Dumplings', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65712, -79.39943, '421 Spadina Avenue', 'Downtown',
     '$$', 0, 'Beef and Celery Steamed Dumplings', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Mother''s+Dumplings/data=!4m2!3m1!1s0x882b34c10e3f31d3:0xe36431ff024b1f2', 'TODO_NOTES', 'curated'),
    ('Dumpling House Restaurant', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65377, -79.39869, '328 Spadina Avenue', 'Kensington Market',
     '$$', 0, 'Pork and Chives Pan Fried Dumplings', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Dumpling+House+Restaurant/data=!4m2!3m1!1s0x882b34c396514419:0xd36007a96d7731be', 'TODO_NOTES', 'curated'),
    ('Hot Pork', (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.65093, -79.41337, '932 Dundas Street West', 'Bellwoods',
     '$$', 0, 'Jerk Smoked Pork Belly Sandwich', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Hot+Pork/data=!4m2!3m1!1s0x882b35e85b98c1c7:0x44694cc6bfdcdce6', 'TODO_NOTES', 'curated'),
    ('Ice Creamonology', (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     43.63930, -79.38491, 'Queens Quay West', 'Harbourfront-CityPlace',
     '$', 0, 'London Fog Ice Cream', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Ice+Creamonology/data=!4m2!3m1!1s0x882b35cbb5508e0d:0x262926fbbfd08041', 'TODO_NOTES', 'curated'),
    ('Mozy''s', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.63946, -79.42129, '114 Atlantic Avenue', 'Liberty Village',
     '$$$', 0, 'Full Chicken Meal', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Mozy''s/data=!4m2!3m1!1s0x882b350afd125a57:0xd70806ede883b48d', 'TODO_NOTES', 'curated'),
    ('I am a cake', (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     43.65480, -79.37598, '67 Shuter Street', 'Downtown',
     '$', 0, 'Coffee Madeleine', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/I+am+a+cake/data=!4m2!3m1!1s0x89d4cb99b1516a65:0x3ad41460d913a0bf', 'TODO_NOTES', 'curated'),
    ('New Ho King', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65614, -79.39960, '410 Spadina Avenue', 'Kensington Market',
     '$$', 0, 'Ho King Special Fried Rice', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/New+Ho+King/data=!4m2!3m1!1s0x882b34c170dc38b3:0xd6d2f0facf720cc1', 'TODO_NOTES', 'curated'),
    ('Patois', (SELECT cuisine_id FROM cuisines WHERE name = 'Caribbean'),
     43.65198, -79.40819, '794 Dundas Street West', 'Bellwoods',
     '$$', 0, 'Jerk Chicken Chow Mein', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Patois/data=!4m2!3m1!1s0x882b34e8ac01f0ff:0x901c76c06ed7ca44', 'TODO_NOTES', 'curated'),
    ('Bao House (Dundas)', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65509, -79.38618, '171 Dundas Street West', 'Downtown',
     '$$', 0, 'Chocolate Soup Dumplings', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Bao+House+(Dundas)/data=!4m2!3m1!1s0x882b351aaa0cc133:0x237e8e40041847a2', 'TODO_NOTES', 'curated'),
    ('Hokkaido Ramen Santouka', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65627, -79.37755, '91 Dundas Street East', 'Downtown',
     '$$', 0, 'Dipping Ramen', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Hokkaido+Ramen+Santouka/data=!4m2!3m1!1s0x89d4cb3507874299:0xd6ad3c341b8eb9b2', 'TODO_NOTES', 'curated'),
    ('The Carbon Snack Bar', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.64554, -79.39539, '460 King Street West', 'Fashion District',
     '$', 0, 'Iced Hojicha Latte', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/The+Carbon+Snack+Bar/data=!4m2!3m1!1s0x882b35c15383aff3:0xc29d92938425ddb4', 'TODO_NOTES', 'curated'),
    ('ramen RAIJIN', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66517, -79.38611, '24 Wellesley Street West', 'Bay-Cloverhill',
     '$', 0, 'Spicy Tonkotsu Ramen', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/ramen+RAIJIN/data=!4m2!3m1!1s0x882b34b3e03cb3e1:0x325dbee57d4a9f4f', 'TODO_NOTES', 'curated'),
    ('Mildred''s Temple Kitchen', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.64015, -79.42002, '85 Snooker Street', 'Fort York-Liberty Village',
     '$$', 0, 'Blueberry Buttermilk Pancakes', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Mildred''s+Temple+Kitchen/data=!4m2!3m1!1s0x882b350160ce8023:0x5202e621726a7bad', 'TODO_NOTES', 'curated'),
    ('Otto’s Berlin Döner', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.65635, -79.40296, 'Augusta Avenue', 'Kensington Market',
     '$$', 0, 'Doner Bowl', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Otto%E2%80%99s+Berlin+D%C3%B6ner/data=!4m2!3m1!1s0x882b35005bace9ab:0x88d87ded2cd897be', 'TODO_NOTES', 'curated'),
    ('Golden Diner', (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.66215, -79.37745, '105 Carlton Street', 'Downtown',
     '$', 0, 'Western Omelete', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Golden+Diner/data=!4m2!3m1!1s0x89d4cb4b9dafe277:0x5060157cb951fcc6', 'TODO_NOTES', 'curated'),
    ('Broken Rice', (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.66691, -79.38522, '613 Yonge Street', 'Church-Wellesley',
     '$', 1, 'Lemongrass Chicken Vermicelli Bowl', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Broken+Rice/data=!4m2!3m1!1s0x882b35a696a13a6b:0xfb76493a907b6b38', 'TODO_NOTES', 'curated'),
    ('Sleepy Pete''s', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65437, -79.40045, 'Kensington Avenue', 'Kensington Market',
     '$$', 0, 'Egg and Cheese Biscuit', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Sleepy+Pete''s/data=!4m2!3m1!1s0x882b350c24c32441:0xe18c7f5ce32549c3', 'TODO_NOTES', 'curated'),
    ('Okonomi House Restaurant', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66813, -79.38721, '23 Charles Street West', 'Bay-Cloverhill',
     '$', 0, 'Chicken Okonomiyaki', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Okonomi+House+Restaurant/data=!4m2!3m1!1s0x882b34b1de4616e7:0x306a34bf4e72adbc', 'TODO_NOTES', 'curated'),
    ('Richmond Station', (SELECT cuisine_id FROM cuisines WHERE name = 'Burgers'),
     43.65148, -79.37951, '1 Richmond Street West', 'Financial District',
     '$$', 0, 'Station Burger', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Richmond+Station/data=!4m2!3m1!1s0x89d4cb3323f69325:0xc9f504d1e5cc85a0', 'TODO_NOTES', 'curated'),
    ('The Fourth Man in the Fire Pizzeria', (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.65171, -79.40961, 'Dundas Street West', 'Bellwoods',
     '$$', 0, 'Pepperoni Mushroom Pizza', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/The+Fourth+Man+in+the+Fire+Pizzeria/data=!4m2!3m1!1s0x882b35b80fe171e1:0x5cb6aaf6be90f5c8', 'TODO_NOTES', 'curated'),
    ('Teddy Beer', (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.66171, -79.42736, '928 Bloor Street West', 'Dovercourt',
     '$$', 0, 'GreenTea Shot', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Teddy+Beer/data=!4m2!3m1!1s0x882b35f8eef33f67:0x979726dede04646a', 'TODO_NOTES', 'curated'),
    ('Three Dots Coffee Lab', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65403, -79.42375, '865 College Street', 'Trinity-Bellwoods',
     '$', 0, 'Flat White', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Three+Dots+Coffee+Lab/data=!4m2!3m1!1s0x882b35d72b9a00f7:0xa01b0587e1b29337', 'TODO_NOTES', 'curated'),
    ('Tokyo Kitchen', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66902, -79.38510, '20 Charles Street East', 'Church-Wellesley',
     '$$', 0, 'Chicken Katsu Bento', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Tokyo+Kitchen/data=!4m2!3m1!1s0x882b34adee2cb8d3:0x28121aec1b1ecc56', 'TODO_NOTES', 'curated'),
    ('Rustle & Still Café', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66462, -79.41303, 'Bloor Street West', 'Koreatown',
     '$', 0, 'Viet Iced Coffee', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Rustle+%26+Still+Caf%C3%A9/data=!4m2!3m1!1s0x882b34926f48e669:0xaad6d6b83c111fa9', 'TODO_NOTES', 'curated'),
    ('Hero Dumpling', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.66096, -79.38276, '437 Yonge Street', 'Downtown',
     '$', 1, 'Mini Pan Fried Pork Bun Cup', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Hero+Dumpling/data=!4m2!3m1!1s0x882b35e205eb506f:0xeae6953a967a9953', 'TODO_NOTES', 'curated'),
    ('The Daily Dumpling Wonton Co', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65481, -79.42124, '792 College Street', 'Trinity-Bellwoods',
     '$', 1, 'Classic Shangai Wontons', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/The+Daily+Dumpling+Wonton+Co/data=!4m2!3m1!1s0x882b35829c0293df:0x493f91b5da71ce93', 'TODO_NOTES', 'curated'),
    ('Project Seoul', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65546, -79.39871, '355A Spadina Avenue', 'Downtown',
     '$$', 0, 'Matcha Bingsu', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Project+Seoul/data=!4m2!3m1!1s0x882b35005c308bd7:0x868d80c4446db0e7', 'TODO_NOTES', 'curated'),
    ('Kyoto House', (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.65527, -79.38531, '143 Dundas Street West', 'Downtown',
     '$$', 0, 'Spider Roll', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Kyoto+House/data=!4m2!3m1!1s0x882b34cbe8783637:0x30de873d90c40f3', 'TODO_NOTES', 'curated'),
    ('Butter & Blue', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65607, -79.39258, '7 Baldwin Street', 'Discovery District',
     '$', 0, 'Bun of the Week', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Butter+%26+Blue/data=!4m2!3m1!1s0x882b35b849e5a4a7:0xd202f86a43b6dc5', 'TODO_NOTES', 'curated'),
    ('Bellwoods Brewery', (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.64703, -79.42018, '124 Ossington Avenue', 'Trinity-Bellwoods',
     '$$', 0, 'Paper Tiger', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Bellwoods+Brewery/data=!4m2!3m1!1s0x882b34fea0d39f7d:0x4d36cbff946bfd76', 'TODO_NOTES', 'curated'),
    ('Public Gardens Toronto', (SELECT cuisine_id FROM cuisines WHERE name = 'Italian'),
     43.64439, -79.39965, '579 King Street West', 'King West',
     '$$', 0, 'Chicken Parm', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Public+Gardens+Toronto/data=!4m2!3m1!1s0x882b35b77a62bcf1:0x6004c7507684505f', 'TODO_NOTES', 'curated'),
    ('Coffee Pocket', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66399, -79.41705, '688a Bloor Street West', 'Koreatown',
     '$$', 0, 'Iced Dalgona Latte', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Coffee+Pocket/data=!4m2!3m1!1s0x882b348cfe78bccf:0x8d0f64e413eb666f', 'TODO_NOTES', 'curated'),
    ('Lamhan Banh Mi', (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.66341, -79.41860, '733 Bloor Street West', 'Koreatown',
     '$', 0, 'Roast Pork Banh Mi', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Lamhan+Banh+Mi/data=!4m2!3m1!1s0x882b35e22ec7273b:0x646b5b8eecbabe86', 'TODO_NOTES', 'curated'),
    ('Juicy Dumpling', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.65265, -79.39843, '280 Spadina Avenue', 'Chinatown',
     '$', 1, 'Crab and Pork Soup Dumplings', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Juicy+Dumpling/data=!4m2!3m1!1s0x882b3500043c08ab:0xacd47b1c73955319', 'TODO_NOTES', 'curated'),
    ('MATCHA MATCHA', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65450, -79.39108, 'Dundas Street West', 'Discovery District',
     '$', 1, 'Matcha Canele', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/MATCHA+MATCHA/data=!4m2!3m1!1s0x89d4cb8e6034863b:0xb07fa1dc9d0d9d69', 'TODO_NOTES', 'curated'),
    ('Sang-Ji Fried Bao (DownTown)', (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.66863, -79.38567, 'Biscuit Lane', 'Church-Wellesley',
     '$', 1, 'Pork Sang Ji Bao', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Sang-Ji+Fried+Bao+(DownTown)/data=!4m2!3m1!1s0x882b3555fabc87a3:0x3e8572e9de9c2c1e', 'TODO_NOTES', 'curated'),
    ('Berkeley Cafe', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65001, -79.36386, '262 The Esplanade', 'East Bayfront Precinct',
     '$', 0, 'Egg and Cheese Croissant', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Berkeley+Cafe/data=!4m2!3m1!1s0x89d4cb3a95ee77e1:0xe37d9291a455895b', 'TODO_NOTES', 'curated'),
    ('Ohiru Cafe', (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65724, -79.40464, '370 College Street', 'Harbord Village',
     '$$', 0, 'Chicken Karrage and Waffles', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Ohiru+Cafe/data=!4m2!3m1!1s0x882b3597edf904df:0x5d1edf0c5785cbfa', 'TODO_NOTES', 'curated'),
    ('BOKU (Yonge St.)', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66399, -79.38441, '530 Yonge Street', 'Church-Wellesley',
     '$$', 0, 'Curry Udon', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/BOKU+(Yonge+St.)/data=!4m2!3m1!1s0x882b35d3d9035ead:0x6bdd2cb5e3f45333', 'TODO_NOTES', 'curated'),
    ('Kintaro Izakaya', (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66418, -79.38018, '459 Church Street', 'Church-Wellesley',
     '$$', 0, 'Beef Tataki', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/Kintaro+Izakaya/data=!4m2!3m1!1s0x89d4cb4cb460039d:0xdff5afaa7f58b212', 'TODO_NOTES', 'curated'),
    ('POCHA 1989', (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.66522, -79.38097, '542 Church Street', 'Church-Wellesley',
     '$$', 0, 'Pork Belly Kimchi Stew', 'TODO_DISH_IMAGE', NULL, 'https://www.google.com/maps/place/POCHA+1989/data=!4m2!3m1!1s0x882b3556c6fb319b:0xcd045375f8ee8e4f', 'TODO_NOTES', 'curated');

-- ---------- Team picks imported from admin_data/review.sql ----------
-- Location data (c) OpenStreetMap contributors, ODbL.
-- 'TODO_' text is a placeholder still to be filled in; rating is NULL (not entered yet). price_level '$' is a PLACEHOLDER; where a comment says
-- the cuisine is a guess from the name, check it by hand.

-- Vilda's
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Vilda''s',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64698, -79.42358, '209 Dovercourt Rd', 'Trinity-Bellwoods',
     '$', 0, 'Ceaseroni', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Vilda''s/data=!4m2!3m1!1s0x882b35ba67993397:0xbc9646e83059a6b4',
     'TODO_NOTES', 'curated');

-- Forno Cultura
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Forno Cultura',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64418, -79.40072, '609 King Street Wes', 'King West',
     '$', 0, 'Affogato', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Forno+Cultura/data=!4m2!3m1!1s0x882b3532f9fc0035:0x84be14c5d58219ce',
     'TODO_NOTES', 'curated');

-- Kafe Coffee Inc
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kafe Coffee Inc',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64414, -79.41969, '1024 Queen St W', 'West Queen West',
     '$', 0, 'Espresso Tonic', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Kafe+Coffee+Inc/data=!4m2!3m1!1s0x882b3500120d9597:0x235a4ffd7f0d17c6',
     'TODO_NOTES', 'curated');

-- Venerica Meats Grill
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Venerica Meats Grill',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     43.65571, -79.41221, '558 College St', 'Palmerston-Little Italy',
     '$', 0, 'Beef Steak Wrap', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Venerica+Meats+Grill/data=!4m2!3m1!1s0x882b351fe5fd1cfd:0x5bdec345689afc53',
     'TODO_NOTES', 'curated');

-- Side Piece Pizza
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Side Piece Pizza',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.64515, -79.38389, '146 Front St W', 'Entertainment District',
     '$', 0, 'Spicy Pineapple Soppressata', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Side+Piece+Pizza/data=!4m2!3m1!1s0x882b3500715373c5:0xba44672cc3026a10',
     'TODO_NOTES', 'curated');

-- NOWWA COFFEE(Yonge st)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('NOWWA COFFEE(Yonge st)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66851, -79.38572, '667 Yonge St', 'Church-Wellesley',
     '$', 0, 'Signature Gold Americano Mega Jug', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/NOWWA+COFFEE(Yonge+st)/data=!4m2!3m1!1s0x882b35003be3a3d7:0xcb4da5e13fef3072',
     'TODO_NOTES', 'curated');

-- SAKU (sushi & taco)
-- Cuisine 'Fish (Raw)' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('SAKU (sushi & taco)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.64807, -79.40030, '478 Queen Street West', 'Alxandra Park',
     '$$', 0, 'Lobster Taco', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/SAKU+(sushi+%26+taco)/data=!4m2!3m1!1s0x882b34ddac4f423d:0x57459786f8351bdf',
     'TODO_NOTES', 'curated');

-- CMT8
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('CMT8',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.65385, -79.39607, '81 Huron St', 'Chinatown',
     '$', 0, 'Cold Cut Banh Mi', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/CMT8/data=!4m2!3m1!1s0x882b3540ceeff7fd:0x142b52be9740c80b',
     'TODO_NOTES', 'curated');

-- Chester Fried Chicken Express
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Chester Fried Chicken Express',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.67111, -79.37513, '23 Howard St', 'Cabbagetown',
     '$', 0, 'Lunch Combo', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Chester+Fried+Chicken+Express/data=!4m2!3m1!1s0x89d4cb53e6e4e2b9:0xf8259ce351fd07a7',
     'TODO_NOTES', 'curated');

-- Kingyo Fisherman's Market
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kingyo Fisherman''s Market',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66586, -79.36817, '51B Winchester St', 'Cabbagetown',
     '$$', 0, 'Salmon Lover Don', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Kingyo+Fisherman''s+Market/data=!4m2!3m1!1s0x89d4cb4543751fc5:0x7182f34ffc4273ea',
     'TODO_NOTES', 'curated');

-- Imanishi Japanese Kitchen
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Imanishi Japanese Kitchen',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.64961, -79.42657, '1330 Dundas St W', 'Little Portugal',
     '$$', 0, 'Beef Tataki', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Imanishi+Japanese+Kitchen/data=!4m2!3m1!1s0x882b3456144ca611:0x67866430ec0a9851',
     'TODO_NOTES', 'curated');

-- BIGBELLY - GREEK STREET FOOD
--   (outside the map: 3111 Dufferin Street, Yorkdale-Glen Park)
-- Cuisine 'Greek' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('BIGBELLY - GREEK STREET FOOD',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Greek'),
     43.65497, -79.38677, '187 Dundas Street West', 'Downtown',
     '$', 0, 'Calamari Wrap', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/BIGBELLY+-+GREEK+STREET+FOOD/data=!4m2!3m1!1s0x882b35cf616d2289:0x695e60b789cf289c',
     'TODO_NOTES', 'curated');

-- Great Lakes Brewery
-- OpenStreetMap has a location inside the map: 43.6449, -79.3692, '11 Lower Jarvis Street' (check the neighbourhood).
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Great Lakes Brewery',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.6449, -79.3692, '11 Lower Jarvis Street', 'East Bayfront Precinct',
     '$$', 0, 'Detroit Style Margherita Pizza', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Great+Lakes+Brewery/data=!4m2!3m1!1s0x882b362fe24b1c37:0x4702ac8020de12de',
     'TODO_NOTES', 'curated');

-- Illstyl3 Sammies
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Illstyl3 Sammies',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64913, -79.39166, '300 Richmond St W', 'Entertainment District',
     '$', 0, 'Cheesesteak Hoagie', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Illstyl3+Sammies/data=!4m2!3m1!1s0x882b34d00a648bb1:0x2f730ad777701e87',
     'TODO_NOTES', 'curated');

-- KACHI
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('KACHI',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.65382, -79.39509, '414 Dundas St W', 'Discovery District',
     '$$', 0, 'Kimchi Jjigae', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/KACHI/data=!4m2!3m1!1s0x882b34c448b94155:0xa3cbf2656885be66',
     'TODO_NOTES', 'curated');

-- Fresca Pizza and Pasta
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Fresca Pizza and Pasta',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.65782, -79.40173, '302 College St', 'Kensington Market',
     '$', 0, 'House Garlic Oil', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Fresca+Pizza+and+Pasta/data=!4m2!3m1!1s0x882b34c1c936eb4d:0x7b7ce3dd6b266766',
     'TODO_NOTES', 'curated');

-- Blooms Cafe
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Blooms Cafe',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66550, -79.38496, '596 Yonge St', 'Church-Wellesley',
     '$', 0, 'Matcha/Sakura Mixed Cone', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Blooms+Cafe/data=!4m2!3m1!1s0x882b350009f1f043:0x47f7ac84fd6a8a81',
     'TODO_NOTES', 'curated');

-- And Banh Mi
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('And Banh Mi',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.65757, -79.38231, '13 Elm St', 'Downtown',
     '$', 0, 'BBQ Pork Banh Mi', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/And+Banh+Mi/data=!4m2!3m1!1s0x882b354ac9d79f2f:0x4b8f180729d5f179',
     'TODO_NOTES', 'curated');

-- Saku Edward Toronto
-- Matched to OpenStreetMap 'Saku'. Not the same place as 'SAKU (sushi & taco)' on Queen St W.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Saku Edward Toronto',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65692, -79.38229, '22 Edward Street', 'Downtown',
     '$$', 0, 'Tokujyo Rosu Katsu', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Saku+Edward+Toronto/data=!4m2!3m1!1s0x882b359ed0491ed1:0x344d01bb64841cd7',
     'TODO_NOTES', 'curated');

-- Gyoza&Go
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Gyoza&Go',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.66475, -79.38494, '3 Wellesleu St', 'Bay-Cloverhill',
     '$', 0, 'Chili Wonton Noodles', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Gyoza%26Go/data=!4m2!3m1!1s0x882b35216dff391f:0x445d7f226233c195',
     'TODO_NOTES', 'curated');

-- Molly Tea (Downtown)
-- Cuisine 'Boba' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Molly Tea (Downtown)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Boba'),
     43.66564, -79.38502, '604 Yonge St', 'Church-Wellesley',
     '$', 0, 'Premium Jasmine Milk Tea', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Molly+Tea+(Downtown)/data=!4m2!3m1!1s0x882b350000d27be9:0x4c3c0766358533da',
     'TODO_NOTES', 'curated');

-- RUDY
--   (outside the map: 168 Eglinton Avenue East, North Toronto)
--   (outside the map: 1466 The Queensway, Etobicoke City Centre)
--   (outside the map: 3397 Yonge Street, Lawrence Park)
--   (outside the map: Danforth Avenue, Danforth)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('RUDY',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Burgers'),
     43.65492, -79.41477, '619 College Street', 'Trinity-Bellwoods',
     '$', 0, 'Crudy Burger', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/RUDY/data=!4m2!3m1!1s0x882b37e474f8f07d:0xecc736b83a6ac37e',
     'TODO_NOTES', 'curated');

-- Snowday Bingsu & Dessert Cafe
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Snowday Bingsu & Dessert Cafe',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     43.66397, -79.37987, '449 Church St', 'Church-Wellesley',
     '$', 0, 'Coffee Bingsu', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Snowday+Bingsu+%26+Dessert+Cafe/data=!4m2!3m1!1s0x89d4cb005eafa32d:0xd4f0bbe17d8c95f3',
     'TODO_NOTES', 'curated');

-- North of Brooklyn Pizzeria
--   (outside the map: 1180 The Queensway, Etobicoke City Centre)
--   (outside the map: 229 Geary Avenue, Wallace Emerson)
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('North of Brooklyn Pizzeria',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.66442, -79.38026, '469 Church Street', 'Church-Wellesley',
     '$$', 0, 'NY Cheese Pizza', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/North+of+Brooklyn+Pizzeria/data=!4m2!3m1!1s0x882b34b34aaea229:0xccd4ec7a69aee207',
     'TODO_NOTES', 'curated');

-- Mico Italian Sandwiches
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Mico Italian Sandwiches',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64687, -79.40488, '679 Queen St W', 'West Queen West',
     '$$', 0, 'Prosciutto and Focaccia Sandwich', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Mico+Italian+Sandwiches/data=!4m2!3m1!1s0x882b350028b33385:0x915a0cd2ca983182',
     'TODO_NOTES', 'curated');

-- Mini Bar
--   (outside the map: 1118 Queen Street East, South Riverdale)
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Mini Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64716, -79.39602, 'Spadina Avenue', 'Fashion District',
     '$', 0, 'Bulgogi Kimchi Sandwich', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Mini+Bar/data=!4m2!3m1!1s0x882b34dbbe1dfe3f:0x80028008d65913c1',
     'TODO_NOTES', 'curated');

-- Matcha Haus
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Matcha Haus',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65155, -79.40587, '324 Bathurst St', 'Alexandra Park',
     '$', 0, 'Matcha Latte', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Matcha+Haus/data=!4m2!3m1!1s0x89d4cb00731f47e7:0xcc7671fc96bd8bd2',
     'TODO_NOTES', 'curated');

-- Kettlemans Bagel
--   (outside the map: 847 Brown's Line, Alderwood)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kettlemans Bagel',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64179, -79.40156, '33 Bathurst Street', 'King West',
     '$', 0, 'Everything Bagel with Cream Cheese', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Kettlemans+Bagel/data=!4m2!3m1!1s0x882b497dfc103a27:0x25491e9b65b26620',
     'TODO_NOTES', 'curated');

-- Dipped Donuts
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Dipped Donuts',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     43.65483, -79.40007, '161 Baldwin Street', 'Kensington Market',
     '$', 1, 'Brown Butter Sea Salt Donut', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Dipped+Donuts/data=!4m2!3m1!1s0x882b3535742e94d3:0x983e2491c6699be4',
     'TODO_NOTES', 'curated');

-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('8Mile Detroit Style Pizza',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.66848, -79.38682, '9 Charles St W', 'Bay-Cloverhill',
     '$$', 0, 'Sweet Heat', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/8Mile+Detroit+Style+Pizza/data=!4m2!3m1!1s0x882b356a8692bcaf:0x5531b97279e538f4',
     'TODO_NOTES', 'curated');

-- Maki Mart
--   (outside the map: 2103 Yonge Street, Yonge & Eglinton)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Maki Mart',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65485, -79.38735, '205 Dundas Street West', 'Downtown',
     '$$', 1, 'Unagi Roll', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Maki+Mart/data=!4m2!3m1!1s0x882b357e28ee03ab:0x491f022574a57c2c',
     'TODO_NOTES', 'curated');

-- Oroshi Fish Co.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Oroshi Fish Co.',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.65359, -79.42739, '962 College St', 'Dufferin Grove',
     '$$$', 0, 'Tuna Taku Maki', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Oroshi+Fish+Co./data=!4m2!3m1!1s0x882b3501a42674e1:0xcbffb394aee8c46d',
     'TODO_NOTES', 'curated');

-- The lobby bar at Ace Hotel Toronto
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('The lobby bar at Ace Hotel Toronto',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.64671, -79.39805, '51 Camden St', 'Queen West',
     '$', 0, 'Earl Grey Soda', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/The+lobby+bar+at+Ace+Hotel+Toronto/data=!4m2!3m1!1s0x882b3568f3e56dc3:0x1dff196af76194df',
     'TODO_NOTES', 'curated');

-- Forget Me Not Coffee
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Forget Me Not Coffee',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64577, -79.40081, '506 Adelaide St W', 'King West',
     '$', 0, 'Banana Bread Matcha', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Forget+Me+Not+Coffee/data=!4m2!3m1!1s0x882b34de70b46d67:0x3186f19a498ca8ab',
     'TODO_NOTES', 'curated');

-- Soul Made Cafe (DT)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Soul Made Cafe (DT)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65639, -79.39901, '385 Spadina Ave', 'Chinatown',
     '$', 0, 'Jasmine Tea Basque Cheesecake', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Soul+Made+Cafe+(DT)/data=!4m2!3m1!1s0x882b35e585d0fb9b:0xaf247d3a4142de9b',
     'TODO_NOTES', 'curated');

-- GOCHU LIBRE KANTINA
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('GOCHU LIBRE KANTINA',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.66263, -79.42213, '815 Bloor St W', 'Koreatown',
     '$$$', 0, 'Ramen Cup', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/GOCHU+LIBRE+KANTINA/data=!4m2!3m1!1s0x882b35cdf118e5a9:0xe851f0c280a964fa',
     'TODO_NOTES', 'curated');

-- Grandma loves you
--   (outside the map: St. Clair Avenue West, Summerhill)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Grandma loves you',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64202, -79.41136, 'King Street West', 'West Queen West',
     '$$', 0, 'Chef''s Choice Sandwich', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Grandma+loves+you/data=!4m2!3m1!1s0x882b3589e3aacd11:0xe12e1bf59d08744d',
     'TODO_NOTES', 'curated');

-- Blu shaak coffee
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Blu shaak coffee',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66748, -79.38579, '684 Yonge St', 'Church-Wellesley',
     '$', 1, 'Early Grey Vanilla Tea Latte', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Blu+shaak+coffee/data=!4m2!3m1!1s0x882b354c18792a97:0x612cac2d64128151',
     'TODO_NOTES', 'curated');

-- Marugame Udon
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Marugame Udon',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66260, -79.38378, '484 Yonge St', 'Church-Wellesley',
     '$$', 0, 'Chicekn Katsu Curry Udon', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Marugame+Udon/data=!4m2!3m1!1s0x882b3570bf2f8427:0xf9de31299167811d',
     'TODO_NOTES', 'curated');

-- MADE RITE COFFEE
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('MADE RITE COFFEE',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65295, -79.40409, '68 Wales Ave', 'Kensington Market',
     '$', 0, 'Cortado', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/MADE+RITE+COFFEE/data=!4m2!3m1!1s0x882b357c774761e9:0xeeccc8641cfaba7a',
     'TODO_NOTES', 'curated');

-- Bodega Burgers - Downtown Yonge St.
-- Cuisine 'Burgers' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bodega Burgers - Downtown Yonge St.',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Burgers'),
     43.65733, -79.38095, '335 Yonge St', 'Downtown',
     '$', 1, 'Double Smash Burger', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Bodega+Burgers+-+Downtown+Yonge+St./data=!4m2!3m1!1s0x882b352153322765:0x34909f452676a2e7',
     'TODO_NOTES', 'curated');

-- BOBO Bento Box
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('BOBO Bento Box',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.63985, -79.39739, '98 Fort York Blvd', 'Harbourfront-CityPlace',
     '$$', 0, 'Chicken Spice Bag', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/BOBO+Bento+Box/data=!4m2!3m1!1s0x882b3514a38d1ec5:0xa6c02c21ed636085',
     'TODO_NOTES', 'curated');

-- Michael Collins Irish Pub
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Michael Collins Irish Pub',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.66187, -79.42735, '926 Bloor St W', 'Dovercourt',
     '$$', 0, 'Spice Bag', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Michael+Collins+Irish+Pub/data=!4m2!3m1!1s0x882b35dc67a7416f:0x131a7ca81788bc1',
     'TODO_NOTES', 'curated');

-- Good Behaviour Ice Cream and Sub Sandwiches
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Good Behaviour Ice Cream and Sub Sandwiches',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64942, -79.39205, '335 Queen St W', 'Queen West',
     '$', 1, 'Matcha Oreo Ice Cream', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Good+Behaviour+Ice+Cream+and+Sub+Sandwiches/data=!4m2!3m1!1s0x89d4cd5903f9b3fb:0xb3c33cd2c7988e7f',
     'TODO_NOTES', 'curated');

-- 大柠制茶Sense Maker(DT)
-- Cuisine 'Boba' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('大柠制茶Sense Maker(DT)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Boba'),
     43.66630, -79.38489, '595 Yonge St #2', 'Church-Wellesley',
     '$', 1, 'Sticky Rice Scented Lemon Tea', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/%E5%A4%A7%E6%9F%A0%E5%88%B6%E8%8C%B6Sense+Maker(DT)/data=!4m2!3m1!1s0x882b352db337c09f:0x1199532efc0b4cc0',
     'TODO_NOTES', 'curated');

-- Rose's Viet Subs
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Rose''s Viet Subs',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.65285, -79.39754, '493A Dundas St W', 'Chinatown',
     '$', 0, 'Char Siu Banh Mi', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Rose''s+Viet+Subs/data=!4m2!3m1!1s0x882b35000148c5b1:0x2264cd674911d1dc',
     'TODO_NOTES', 'curated');

-- Hanoi Bites
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Hanoi Bites',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.64673, -79.39923, '50 Brant St K5', 'Queen West',
     '$', 0, 'sizzler Duo Banh Mi', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Hanoi+Bites/data=!4m2!3m1!1s0x882b35a2626fb9d3:0x6578aa5e92ec5d31',
     'TODO_NOTES', 'curated');

-- Tantxo Steak Bar
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Tantxo Steak Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.64673, -79.39923, 'Waterworks Food Hall, 50 Brant St', 'Queen West',
     '$$', 0, 'Steak Frites', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Tantxo+Steak+Bar/data=!4m2!3m1!1s0x882b35fea1ecef69:0x9f11e555eaf8887b',
     'TODO_NOTES', 'curated');

-- Onigiri Co.
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Onigiri Co.',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65037, -79.38051, 'Bay Adelaide Centre East Tower 333 Bay St Uni C06', 'Financial District',
     '$', 0, 'Spam Musubi Onigiri', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Onigiri+Co./data=!4m2!3m1!1s0x89d4cbfca76374a1:0x645a0cfb90ea7d59',
     'TODO_NOTES', 'curated');

-- Takoyaki6ix
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Takoyaki6ix',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65499, -79.40017, '160 Baldwin St #5', 'Kensington Market',
     '$', 0, 'Takoyaki', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Takoyaki6ix/data=!4m2!3m1!1s0x882b355501a47509:0x3a509cbaef41302c',
     'TODO_NOTES', 'curated');

-- Arisu Korean BBQ & Sushi
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Arisu Korean BBQ & Sushi',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.66495, -79.41260, '584 Bloor St W', 'Koreatown',
     '$$', 0, 'Marinated Briskey Short Rib', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Arisu+Korean+BBQ+%26+Sushi/data=!4m2!3m1!1s0x882b3492404f7b03:0x57924c2d0520ac5f',
     'TODO_NOTES', 'curated');

-- APO FOOD
-- Matched to OpenStreetMap 'APO Filipino Cuisine': check it is the right place.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('APO FOOD',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.67115, -79.37494, '29 Howard Street', 'Downtown',
     '$', 0, 'KareKare', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/APO+FOOD/data=!4m2!3m1!1s0x882b2f8457ecc915:0x3f3f89318bee6bab',
     'TODO_NOTES', 'curated');

-- Adega Restaurante
-- Matched to OpenStreetMap 'Adega'.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Adega Restaurante',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.65739, -79.38327, '33 Elm Street', 'Downtown',
     '$$', 0, 'Seafood Saffron Risotto', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Adega+Restaurante/data=!4m2!3m1!1s0x882b34ca5faee159:0x9767364296f32ad0',
     'TODO_NOTES', 'curated');

-- Pennies
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Pennies',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.65496, -79.41685, '667 College Street', 'Little Italy',
     '$$', 0, 'Elote Tater Tots', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Pennies/data=!4m2!3m1!1s0x882b350074ab1aef:0x1d70181b7568964',
     'TODO_NOTES', 'curated');

-- Cong Caphe (Downtown Toronto)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Cong Caphe (Downtown Toronto)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65770, -79.38196, '3 Elm St', 'Downtown',
     '$', 1, 'Brown Phin Coffee', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Cong+Caphe+(Downtown+Toronto)/data=!4m2!3m1!1s0x882b356ae1ab8cf9:0x41a8a3d74a6530e',
     'TODO_NOTES', 'curated');

-- Tibet Café and Bar
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Tibet Café and Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65390, -79.40010, '51 Kensington Ave', 'Kensington',
     '$', 0, 'Chicken Momo', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Tibet+Caf%C3%A9+and+Bar/data=!4m2!3m1!1s0x882b34c24da14117:0x97fdb71828e10b25',
     'TODO_NOTES', 'curated');

-- Pedaal Coffee + Bikes
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Pedaal Coffee + Bikes',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66213, -79.40613, '168 Brunswick Ave', 'Harbord Village',
     '$', 0, 'Cinnamon Knot', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Pedaal+Coffee+%2B+Bikes/data=!4m2!3m1!1s0x882b357d0e18d5c5:0xfb14d319416ee956',
     'TODO_NOTES', 'curated');

-- Nice Slice - Hot Pizza, Cold Drinks
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Nice Slice - Hot Pizza, Cold Drinks',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.66189, -79.40728, '196 Borden St', 'Harbord Village',
     '$', 0, 'Sausage + Long Hots', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Nice+Slice+-+Hot+Pizza,+Cold+Drinks/data=!4m2!3m1!1s0x882b35ff0aee063d:0x5f6460572b2f70c',
     'TODO_NOTES', 'curated');

-- BEAR Steak Sandwiches
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('BEAR Steak Sandwiches',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64309, -79.39495, 'Wellington Market, 486 Front St W', 'Fort York-Liberty Village',
     '$$', 1, 'Original Steak Sandwich', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/BEAR+Steak+Sandwiches/data=!4m2!3m1!1s0x882b350ddc183c83:0x44117f5d5dce9191',
     'TODO_NOTES', 'curated');

-- Casa Morales
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Casa Morales',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     43.65276, -79.40164, '152 Augusta Ave', 'Kensington Market',
     '$$', 0, 'Chilaquiles Verdes', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Casa+Morales/data=!4m2!3m1!1s0x882b35001a9e35a9:0xb26b3c416f36ea2d',
     'TODO_NOTES', 'curated');

-- Marq's Chicago Beef
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Marq''s Chicago Beef',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.65210, -79.40506, '707 Dundas St W', 'Kensington Market',
     '$', 0, 'Italian Beef Sandwich', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Marq''s+Chicago+Beef/data=!4m2!3m1!1s0x882b355b19478211:0xf77efce7dd7b546',
     'TODO_NOTES', 'curated');

-- Brown Donkatsu - DOWNTOWN
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Brown Donkatsu - DOWNTOWN',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65561, -79.38486, '138 Dundas Street West', 'Downtown',
     '$$', 1, 'Rose Garlic Katsu', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Brown+Donkatsu+-+DOWNTOWN/data=!4m2!3m1!1s0x882b351d3329983d:0xfe4e14bb90a3e3c6',
     'TODO_NOTES', 'curated');

-- Chungneon Cupbap 청년컵밥
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Chungneon Cupbap 청년컵밥',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.65566, -79.39943, '398 Spadina Ave. #2', 'Kensington Market',
     '$', 0, 'Rose Chicken Tteokbokki', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Chungneon+Cupbap+%EC%B2%AD%EB%85%84%EC%BB%B5%EB%B0%A5/data=!4m2!3m1!1s0x882b35d52870209f:0x50b2dc2504dc29a9',
     'TODO_NOTES', 'curated');

-- Susie's Rise & Dine
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Susie''s Rise & Dine',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Other'),
     43.65552, -79.41155, '539 College St', 'Trinity-Bellwoods',
     '$$', 0, 'Lemon Pancakes', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Susie''s+Rise+%26+Dine/data=!4m2!3m1!1s0x882b35b21ae2c47d:0x8cd687128fa22a1d',
     'TODO_NOTES', 'curated');

-- Sinjeon Topokki - Church
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Sinjeon Topokki - Church',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.65780, -79.37900, '337 Church St', 'Garden District',
     '$', 1, 'Carbonara Tteokbokki', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Sinjeon+Topokki+-+Church/data=!4m2!3m1!1s0x89d4cb48bc39076d:0xdfaf0f267832f72a',
     'TODO_NOTES', 'curated');

-- 'ONO Poké Bar
--   (outside the map: Annie Craig Drive, Humber Bay Shores)
-- Cuisine 'Fish (Raw)' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('''ONO Poké Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.63917, -79.41581, 'Lynn Williams Street', 'Fort York-Liberty Village',
     '$', 0, 'Spicy Tuna Bowl', 'TODO_DISH_IMAGE', NULL,
     'https://maps.app.goo.gl/SJvTx1cxrqjWUELs6',
     'TODO_NOTES', 'curated');

-- Taqueria el pastorcito
--   (outside the map: 988 Danforth Avenue, The Pocket)
--   (outside the map: 1160 Bloor Street West, Wallace Emerson)
-- Cuisine 'Mexican' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Taqueria el pastorcito',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     43.66446, -79.38463, '554 Yonge St', 'Church-Wellesley',
     '$', 0, 'Pastor Tacos', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Taqueria+el+pastorcito/data=!4m2!3m1!1s0x882b3500065af5b7:0x984d8686e6087926',
     'TODO_NOTES', 'curated');

-- Bake Code Croissanterie
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bake Code Croissanterie',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66623, -79.38527, '626 Yonge St', 'Church-Wellesley',
     '$', 1, 'Vietnamese Coffee Croissant', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Bake+Code+Croissanterie/data=!4m2!3m1!1s0x882b359814fce2b3:0x6a520bf762aaf235',
     'TODO_NOTES', 'curated');

-- Kream Dessert
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kream Dessert',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     43.66374, -79.38424, '526 Yonge St', 'Church-Wellesley',
     '$', 0, 'Tiramisu Kream Bomb', 'TODO_DISH_IMAGE', NULL,
     'https://www.google.com/maps/place/Kream+Dessert/data=!4m2!3m1!1s0x882b35537ce42401:0x6474b516f2935a65',
     'TODO_NOTES', 'curated');
