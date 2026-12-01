-- BiteRadius: places from review.csv that need details entered by hand.
-- One INSERT per place, using the columns of server/data/biteradius.sql.
--
-- Every TODO_ word marks a value that could not be determined:
--   TODO_NAME, TODO_ADDRESS, TODO_NEIGHBOURHOOD   quoted text, e.g. 'Kensington Market'
--   TODO_CUISINE                                  quoted name from the cuisines table, e.g. 'Japanese'
--   TODO_LATITUDE, TODO_LONGITUDE                 numbers inside the map (see boundary.js)
--   TODO_PRICE                                    '$', '$$' or '$$$'
--   TODO_DISH, TODO_DISH_IMAGE                    quoted text or NULL (image e.g. 'images/dishes/beef-pho.jpg')
--   TODO_RATING                                   number from 0 to 5, or NULL
-- visited is 0: for a visited place use 1 and optionally a date such as '2026-11-20'.
-- TODO_ words are deliberately unquoted, so SQLite rejects any statement that is still unfinished.
-- Copy finished statements into biteradius.sql. Do not paste this whole file there.
-- Location data (c) OpenStreetMap contributors, ODbL.

-- Vilda's
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Vilda''s',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Vilda''s/data=!4m2!3m1!1s0x882b35ba67993397:0xbc9646e83059a6b4',
     NULL, 'curated');

-- Forno Cultura
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64418, -79.40072, '609 King Street West', 'King West',
--   43.64873, -79.38245, 'PATH Main Route', 'Financial District',
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Forno Cultura',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Forno+Cultura/data=!4m2!3m1!1s0x882b3532f9fc0035:0x84be14c5d58219ce',
     NULL, 'curated');

-- Kafe Coffee Inc
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kafe Coffee Inc',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Kafe+Coffee+Inc/data=!4m2!3m1!1s0x882b3500120d9597:0x235a4ffd7f0d17c6',
     NULL, 'curated');

-- Pueblo México
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Pueblo México',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Pueblo+M%C3%A9xico/data=!4m2!3m1!1s0x882b2f10e9651a51:0x3a794c2a1feeec44',
     NULL, 'curated');

-- Sinaloa Factory Kensington
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Sinaloa Factory Kensington',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Sinaloa+Factory+Kensington/data=!4m2!3m1!1s0x882b351c3c7fcd89:0xda6f5ae86153d9c2',
     NULL, 'curated');

-- Lychuu Baldwin
-- OpenStreetMap lists this as an interior decoration shop: check it is the right place.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Lychuu Baldwin',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.65580, -79.39365, '41-43 Baldwin Street', 'Discovery District',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Lychuu+Baldwin/data=!4m2!3m1!1s0x882b358249493807:0x5a6c747af0b0e29a',
     NULL, 'curated');

-- Venerica Meats Grill
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Venerica Meats Grill',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Venerica+Meats+Grill/data=!4m2!3m1!1s0x882b351fe5fd1cfd:0x5bdec345689afc53',
     NULL, 'curated');

-- Venerica Meats
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Venerica Meats',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Venerica+Meats/data=!4m2!3m1!1s0x882b36982a81bf9d:0xd0a0fe7103704908',
     NULL, 'curated');

-- Side Piece Pizza
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Side Piece Pizza',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Side+Piece+Pizza/data=!4m2!3m1!1s0x882b3500715373c5:0xba44672cc3026a10',
     NULL, 'curated');

-- Los Panchos Restaurant Toronto
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Los Panchos Restaurant Toronto',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Los+Panchos+Restaurant+Toronto/data=!4m2!3m1!1s0x882b31b4eb088d75:0x69ab4a6d995235c1',
     NULL, 'curated');

-- Samara Kitchen
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Samara Kitchen',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Samara+Kitchen/data=!4m2!3m1!1s0x882b3f34208683b1:0xf64a30ce086d113c',
     NULL, 'curated');

-- Chente's Taqueria
-- Cuisine 'Mexican' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Chente''s Taqueria',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Chente''s+Taqueria/data=!4m2!3m1!1s0x882b31000cb32cb1:0x3effce0f0c9b7861',
     NULL, 'curated');

-- CheeseOra Bakery
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('CheeseOra Bakery',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/CheeseOra+Bakery/data=!4m2!3m1!1s0x882b330cede221ad:0xd8022dbd8bede8e',
     NULL, 'curated');

-- Blooming Garden Dessert House
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Blooming Garden Dessert House',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Blooming+Garden+Dessert+House/data=!4m2!3m1!1s0x882b410002c0903d:0x73896775660e22a4',
     NULL, 'curated');

-- OFFSET BAR / Café
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('OFFSET BAR / Café',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/OFFSET+BAR+%2F+Caf%C3%A9/data=!4m2!3m1!1s0x882b35e6f43bb4f7:0x47f35d72f3f09999',
     NULL, 'curated');

-- La Única Restaurant
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('La Única Restaurant',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/La+%C3%9Anica+Restaurant/data=!4m2!3m1!1s0x882b310040d9acd5:0xc439c69609778bfe',
     NULL, 'curated');

-- NOWWA COFFEE(Yonge st)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('NOWWA COFFEE(Yonge st)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/NOWWA+COFFEE(Yonge+st)/data=!4m2!3m1!1s0x882b35003be3a3d7:0xcb4da5e13fef3072',
     NULL, 'curated');

-- Sombrero Express
-- Cuisine 'Mexican' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Sombrero Express',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Sombrero+Express/data=!4m2!3m1!1s0x882b3f263f3644b5:0xde7c8f83c31f9474',
     NULL, 'curated');

-- SAKU (sushi & taco)
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64807, -79.40030, '478 Queen Street West', 'Alexandra Park',
--   43.65692, -79.38229, '22 Edward Street', 'Downtown',
-- Cuisine 'Fish (Raw)' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('SAKU (sushi & taco)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/SAKU+(sushi+%26+taco)/data=!4m2!3m1!1s0x882b34ddac4f423d:0x57459786f8351bdf',
     NULL, 'curated');

-- Gigil Taqueria
-- Cuisine 'Mexican' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Gigil Taqueria',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Gigil+Taqueria/data=!4m2!3m1!1s0x882b3765f4fd3899:0xe6271e4ed1a27587',
     NULL, 'curated');

-- 100 Dundas St W
-- Saved in Google Maps as the address "100 Dundas St W": enter the business name.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    (TODO_NAME,
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.65580, -79.38395, '100 Dundas Street West', 'Downtown',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/100+Dundas+St+W/data=!4m2!3m1!1s0x882b34cbbab77539:0x64718089a298ec65',
     NULL, 'curated');

-- PRI'S SMOKE BBQ
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('PRI''S SMOKE BBQ',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/PRI''S+SMOKE+BBQ/data=!4m2!3m1!1s0x89d4cbcbeacfd133:0xde86fa4c72811d5e',
     NULL, 'curated');

-- The Nutrition Bar...protein shakes, smoothies, Juices
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('The Nutrition Bar...protein shakes, smoothies, Juices',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/The+Nutrition+Bar...protein+shakes,+smoothies,+Juices/data=!4m2!3m1!1s0x882b34b210ca4b3d:0x4161da17a1c4e430',
     NULL, 'curated');

-- CMT8
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('CMT8',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/CMT8/data=!4m2!3m1!1s0x882b3540ceeff7fd:0x142b52be9740c80b',
     NULL, 'curated');

-- Mexican Food Truck "El Ilegal"
-- Cuisine 'Mexican' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Mexican Food Truck "El Ilegal"',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Mexican+Food+Truck+%22El+Ilegal%22/data=!4m2!3m1!1s0x882b31007c549bcf:0x3a57a601f7e6b779',
     NULL, 'curated');

-- Bunmi
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bunmi',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Bunmi/data=!4m2!3m1!1s0x882b372facf21245:0x9614a9961e1c5950',
     NULL, 'curated');

-- Habanero
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Habanero',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Habanero/data=!4m2!3m1!1s0x882b4940bd5d1751:0xa273188ce456b88c',
     NULL, 'curated');

-- Chester Fried Chicken Express
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Chester Fried Chicken Express',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Chester+Fried+Chicken+Express/data=!4m2!3m1!1s0x89d4cb53e6e4e2b9:0xf8259ce351fd07a7',
     NULL, 'curated');

-- Kingyo Fisherman's Market
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kingyo Fisherman''s Market',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Kingyo+Fisherman''s+Market/data=!4m2!3m1!1s0x89d4cb4543751fc5:0x7182f34ffc4273ea',
     NULL, 'curated');

-- Imanishi Japanese Kitchen
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Imanishi Japanese Kitchen',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Imanishi+Japanese+Kitchen/data=!4m2!3m1!1s0x882b3456144ca611:0x67866430ec0a9851',
     NULL, 'curated');

-- BIGBELLY - GREEK STREET FOOD
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.65497, -79.38677, '187 Dundas Street West', 'Downtown',
--   (outside the map: 3111 Dufferin Street, Yorkdale-Glen Park)
-- Cuisine 'Greek' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('BIGBELLY - GREEK STREET FOOD',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Greek'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/BIGBELLY+-+GREEK+STREET+FOOD/data=!4m2!3m1!1s0x882b35cf616d2289:0x695e60b789cf289c',
     NULL, 'curated');

-- Great Lakes Brewery
-- OpenStreetMap has a location inside the map: 43.6449, -79.3692, '11 Lower Jarvis Street' (check the neighbourhood).
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Great Lakes Brewery',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Great+Lakes+Brewery/data=!4m2!3m1!1s0x882b362fe24b1c37:0x4702ac8020de12de',
     NULL, 'curated');

-- Good Gang Ice Cream
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Good Gang Ice Cream',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Good+Gang+Ice+Cream/data=!4m2!3m1!1s0x882b3576fc4b6a6d:0x16d3ac8ace45c98a',
     NULL, 'curated');

-- Del Alba Christie Pits
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Del Alba Christie Pits',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Del+Alba+Christie+Pits/data=!4m2!3m1!1s0x882b35003034ae4d:0x2876f895be25433b',
     NULL, 'curated');

-- Illstyl3 Sammies
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Illstyl3 Sammies',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Illstyl3+Sammies/data=!4m2!3m1!1s0x882b34d00a648bb1:0x2f730ad777701e87',
     NULL, 'curated');

-- Istanbul Doner House
-- Cuisine 'Middle Eastern' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Istanbul Doner House',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Middle Eastern'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Istanbul+Doner+House/data=!4m2!3m1!1s0x882b41ee3c92dda5:0x60d4b61b424ee8e6',
     NULL, 'curated');

-- Island Grill Take out & Catering
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Island Grill Take out & Catering',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Island+Grill+Take+out+%26+Catering/data=!4m2!3m1!1s0x882b3f2bcdd1cb2d:0xebe5f7c4d97d77eb',
     NULL, 'curated');

-- KACHI
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('KACHI',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/KACHI/data=!4m2!3m1!1s0x882b34c448b94155:0xa3cbf2656885be66',
     NULL, 'curated');

-- Back Road Coffee Roasters
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Back Road Coffee Roasters',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Back+Road+Coffee+Roasters/data=!4m2!3m1!1s0x882b4723a6791a6f:0x44f2133c977e905d',
     NULL, 'curated');

-- Mars Diner
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Mars Diner',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Mars+Diner/data=!4m2!3m1!1s0x882b33231380efd9:0x6b4f4d1ad3da740b',
     NULL, 'curated');

-- Sammi 森記
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Sammi 森記',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Sammi+%E6%A3%AE%E8%A8%98/data=!4m2!3m1!1s0x89d4cd7714c57a47:0x17117b0645f6995d',
     NULL, 'curated');

-- Fresca Pizza and Pasta
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Fresca Pizza and Pasta',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Fresca+Pizza+and+Pasta/data=!4m2!3m1!1s0x882b34c1c936eb4d:0x7b7ce3dd6b266766',
     NULL, 'curated');

-- Blooms Cafe
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Blooms Cafe',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Blooms+Cafe/data=!4m2!3m1!1s0x882b350009f1f043:0x47f7ac84fd6a8a81',
     NULL, 'curated');

-- Mad Bird Hot Chicken
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Mad Bird Hot Chicken',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Mad+Bird+Hot+Chicken/data=!4m2!3m1!1s0x882b41d6fbb71857:0x70d22620051fe1cf',
     NULL, 'curated');

-- And Banh Mi
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('And Banh Mi',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/And+Banh+Mi/data=!4m2!3m1!1s0x882b354ac9d79f2f:0x4b8f180729d5f179',
     NULL, 'curated');

-- Saku Edward Toronto
-- Matched to OpenStreetMap 'Saku'. The 'SAKU (sushi & taco)' row may be this same branch.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Saku Edward Toronto',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.65692, -79.38229, '22 Edward Street', 'Downtown',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Saku+Edward+Toronto/data=!4m2!3m1!1s0x882b359ed0491ed1:0x344d01bb64841cd7',
     NULL, 'curated');

-- Gyoza&Go
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Gyoza&Go',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Gyoza%26Go/data=!4m2!3m1!1s0x882b35216dff391f:0x445d7f226233c195',
     NULL, 'curated');

-- Molly Tea (Downtown)
-- Cuisine 'Boba' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Molly Tea (Downtown)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Boba'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Molly+Tea+(Downtown)/data=!4m2!3m1!1s0x882b350000d27be9:0x4c3c0766358533da',
     NULL, 'curated');

-- Taco Love
-- Cuisine 'Mexican' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Taco Love',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Taco+Love/data=!4m2!3m1!1s0x882b339f6c466335:0xfd4393c03a07ae4d',
     NULL, 'curated');

-- RUDY
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.65492, -79.41477, '619 College Street', 'Trinity-Bellwoods',
--   (outside the map: 168 Eglinton Avenue East, North Toronto)
--   (outside the map: 1466 The Queensway, Etobicoke City Centre)
--   43.65003, -79.38921, '69 Duncan Street', 'Entertainment District',
--   (outside the map: 3397 Yonge Street, Lawrence Park)
--   (outside the map: Danforth Avenue, Danforth)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('RUDY',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/RUDY/data=!4m2!3m1!1s0x882b37e474f8f07d:0xecc736b83a6ac37e',
     NULL, 'curated');

-- Snowday Bingsu & Dessert Cafe
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Snowday Bingsu & Dessert Cafe',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Snowday+Bingsu+%26+Dessert+Cafe/data=!4m2!3m1!1s0x89d4cb005eafa32d:0xd4f0bbe17d8c95f3',
     NULL, 'curated');

-- North of Brooklyn Pizzeria
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64926, -79.42196, '1181 Dundas Street West', 'Ossington',
--   43.64708, -79.40659, '650.5 Queen Street West', 'West Queen West',
--   (outside the map: 1180 The Queensway, Etobicoke City Centre)
--   43.66442, -79.38026, '469 Church Street', 'Church-Wellesley',
--   (outside the map: 229 Geary Avenue, Wallace Emerson)
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('North of Brooklyn Pizzeria',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/North+of+Brooklyn+Pizzeria/data=!4m2!3m1!1s0x882b34b34aaea229:0xccd4ec7a69aee207',
     NULL, 'curated');

-- Mico Italian Sandwiches
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Mico Italian Sandwiches',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Mico+Italian+Sandwiches/data=!4m2!3m1!1s0x882b350028b33385:0x915a0cd2ca983182',
     NULL, 'curated');

-- Vamos Por Tacos
-- Cuisine 'Mexican' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Vamos Por Tacos',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Vamos+Por+Tacos/data=!4m2!3m1!1s0x882b39db49166775:0x97c7849c68bf713a',
     NULL, 'curated');

-- Mini Bar
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   (outside the map: 1118 Queen Street East, South Riverdale)
--   43.64716, -79.39602, 'Spadina Avenue', 'Fashion District',
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Mini Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Mini+Bar/data=!4m2!3m1!1s0x882b34dbbe1dfe3f:0x80028008d65913c1',
     NULL, 'curated');

-- Pilot Coffee Roasters
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   (outside the map: 983 Queen Street East, South Riverdale)
--   43.64663, -79.41956, '117 Ossington Avenue', 'Trinity-Bellwoods',
--   43.64512, -79.38106, 'West Wing', 'South Core',
--   (outside the map: 1 Airport Tunnel, Fort York-Liberty Village)
--   43.64928, -79.38076, 'PATH Main Route', 'Financial District',
--   (outside the map: Yonge Street, Deer Park)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Pilot Coffee Roasters',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Pilot+Coffee+Roasters/data=!4m2!3m1!1s0x89d4cc7f497b16f7:0x4fe21095538c71f',
     NULL, 'curated');

-- JP FOOD MART
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('JP FOOD MART',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/JP+FOOD+MART/data=!4m2!3m1!1s0x882b35beab50216f:0x4c86878d2c0195dd',
     NULL, 'curated');

-- Matcha Haus
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Matcha Haus',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Matcha+Haus/data=!4m2!3m1!1s0x89d4cb00731f47e7:0xcc7671fc96bd8bd2',
     NULL, 'curated');

-- Insadong Korean Restaurant
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Insadong Korean Restaurant',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Insadong+Korean+Restaurant/data=!4m2!3m1!1s0x882b37a5cd0d6415:0x4ed0db8840cbaeb3',
     NULL, 'curated');

-- iHalo Krunch
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64596, -79.40955, '831 Queen Street West', 'West Queen West',
--   43.63893, -79.38524, 'Waterfront Recreational Trail', 'Harbourfront-CityPlace',
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('iHalo Krunch',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/iHalo+Krunch/data=!4m2!3m1!1s0x882b37aacdd55631:0x971951e13bd7bda2',
     NULL, 'curated');

-- Haroo Korean Restaurant 하루
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Haroo Korean Restaurant 하루',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Haroo+Korean+Restaurant+%ED%95%98%EB%A3%A8/data=!4m2!3m1!1s0x882b3721eedfc4cb:0xc5c5c19ab39f331e',
     NULL, 'curated');

-- Ikkoi Sushi & Ramen Japanese Cuisine
-- Cuisine 'Fish (Raw)' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Ikkoi Sushi & Ramen Japanese Cuisine',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Ikkoi+Sushi+%26+Ramen+Japanese+Cuisine/data=!4m2!3m1!1s0x882b371904899bdd:0x2125907549828f65',
     NULL, 'curated');

-- Kettlemans Bagel
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64179, -79.40156, '33 Bathurst Street', 'King West',
--   (outside the map: 847 Brown's Line, Alderwood)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kettlemans Bagel',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Kettlemans+Bagel/data=!4m2!3m1!1s0x882b497dfc103a27:0x25491e9b65b26620',
     NULL, 'curated');

-- Dipped Donuts
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64910, -79.37174, '93 Front Street East', 'St. Lawrence',
--   43.65483, -79.40007, '161 Baldwin Street', 'Kensington Market',
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Dipped Donuts',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Dipped+Donuts/data=!4m2!3m1!1s0x882b3535742e94d3:0x983e2491c6699be4',
     NULL, 'curated');

-- 8Mile Detroit Style Pizza
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('8Mile Detroit Style Pizza',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/8Mile+Detroit+Style+Pizza/data=!4m2!3m1!1s0x882b356a8692bcaf:0x5531b97279e538f4',
     NULL, 'curated');

-- Maki Mart
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.65485, -79.38735, '205 Dundas Street West', 'Downtown',
--   (outside the map: 2103 Yonge Street, Yonge & Eglinton)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Maki Mart',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Maki+Mart/data=!4m2!3m1!1s0x882b357e28ee03ab:0x491f022574a57c2c',
     NULL, 'curated');

-- Rolltation - Asian Eatery
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64784, -79.38444, '150 King Street West', 'Financial District',
--   43.66123, -79.38258, '3 Carlton Street', 'Downtown',
--   43.66474, -79.38757, '960 Bay Street', 'Bay-Cloverhill',
--   43.66942, -79.38662, '758 Yonge Street', 'Church-Wellesley',
--   43.65483, -79.38740, '207 Dundas Street West', 'Downtown',
--   43.64189, -79.37890, '1 York Street', 'Harbourfront',
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Rolltation - Asian Eatery',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Rolltation+-+Asian+Eatery/data=!4m2!3m1!1s0x882b35000209315f:0xd81177a395e04593',
     NULL, 'curated');

-- Oroshi Fish Co.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Oroshi Fish Co.',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Oroshi+Fish+Co./data=!4m2!3m1!1s0x882b3501a42674e1:0xcbffb394aee8c46d',
     NULL, 'curated');

-- The lobby bar at Ace Hotel Toronto
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('The lobby bar at Ace Hotel Toronto',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/The+lobby+bar+at+Ace+Hotel+Toronto/data=!4m2!3m1!1s0x882b3568f3e56dc3:0x1dff196af76194df',
     NULL, 'curated');

-- Rorschach Brewing Co.
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Rorschach Brewing Co.',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Rorschach+Brewing+Co./data=!4m2!3m1!1s0x89d4cb8e3fc66cbb:0x6784a862446350ee',
     NULL, 'curated');

-- 501 Queen St W
-- Saved in Google Maps as the address "501 Queen St W": enter the business name.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    (TODO_NAME,
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.64815, -79.39861, '501 Queen Street West', 'Alexandra Park',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/501+Queen+St+W/data=!4m2!3m1!1s0x882b34dc60d2b81d:0x9207c6102faa6462',
     'Mar 11 vintage popup', 'curated');

-- Forget Me Not Coffee
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Forget Me Not Coffee',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Forget+Me+Not+Coffee/data=!4m2!3m1!1s0x882b34de70b46d67:0x3186f19a498ca8ab',
     NULL, 'curated');

-- Soul Made Cafe (DT)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Soul Made Cafe (DT)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Soul+Made+Cafe+(DT)/data=!4m2!3m1!1s0x882b35e585d0fb9b:0xaf247d3a4142de9b',
     NULL, 'curated');

-- GOCHU LIBRE KANTINA
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('GOCHU LIBRE KANTINA',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/GOCHU+LIBRE+KANTINA/data=!4m2!3m1!1s0x882b35cdf118e5a9:0xe851f0c280a964fa',
     NULL, 'curated');

-- Uncle Pete's Bread Co.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Uncle Pete''s Bread Co.',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Uncle+Pete''s+Bread+Co./data=!4m2!3m1!1s0x882b35b9e315bf05:0xa2aede2b26425bf4',
     NULL, 'curated');

-- Grandma loves you
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64202, -79.41136, 'King Street West', 'West Queen West',
--   (outside the map: St. Clair Avenue West, Summerhill)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Grandma loves you',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Grandma+loves+you/data=!4m2!3m1!1s0x882b3589e3aacd11:0xe12e1bf59d08744d',
     NULL, 'curated');

-- Dada Gimbap
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Dada Gimbap',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Dada+Gimbap/data=!4m2!3m1!1s0x882b358b317a796d:0xdf2eec5ecfc7b069',
     NULL, 'curated');

-- Dua's Coffee
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Dua''s Coffee',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Dua''s+Coffee/data=!4m2!3m1!1s0x882b33eed7cd2937:0x8ca25fb804f3d450',
     NULL, 'curated');

-- Yuzu No Ki Cafe & Patisserie
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Yuzu No Ki Cafe & Patisserie',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Yuzu+No+Ki+Cafe+%26+Patisserie/data=!4m2!3m1!1s0x89d4d38712204ae9:0xd374f873e065da6b',
     NULL, 'curated');

-- Matcha Haus
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Matcha Haus',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Matcha+Haus/data=!4m2!3m1!1s0x882b35004e991721:0x8a3a025edf801169',
     NULL, 'curated');

-- TonTon Matcha + Coffee
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('TonTon Matcha + Coffee',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/TonTon+Matcha+%2B+Coffee/data=!4m2!3m1!1s0x882b35003cf18267:0xf4915e87e3c6c44',
     NULL, 'curated');

-- Forno Cultura x East Room
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Forno Cultura x East Room',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Forno+Cultura+x+East+Room/data=!4m2!3m1!1s0x89d4cb2294eb7d19:0xbb44d780aaf9d05',
     NULL, 'curated');

-- Blu shaak coffee
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Blu shaak coffee',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Blu+shaak+coffee/data=!4m2!3m1!1s0x882b354c18792a97:0x612cac2d64128151',
     NULL, 'curated');

-- Marugame Udon
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Marugame Udon',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Marugame+Udon/data=!4m2!3m1!1s0x882b3570bf2f8427:0xf9de31299167811d',
     NULL, 'curated');

-- 9Sips Tea Shoppe
-- Cuisine 'Boba' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('9Sips Tea Shoppe',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Boba'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/9Sips+Tea+Shoppe/data=!4m2!3m1!1s0x882b35efc84b214b:0xf122916656325977',
     NULL, 'curated');

-- MADE RITE COFFEE
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('MADE RITE COFFEE',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/MADE+RITE+COFFEE/data=!4m2!3m1!1s0x882b357c774761e9:0xeeccc8641cfaba7a',
     NULL, 'curated');

-- Ringo's Filipino Bubble Tea
-- Cuisine 'Boba' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Ringo''s Filipino Bubble Tea',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Boba'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Ringo''s+Filipino+Bubble+Tea/data=!4m2!3m1!1s0x882b33904bd9e107:0xe112daaa0d8dc6c6',
     NULL, 'curated');

-- Bodega Burgers - Downtown Yonge St.
-- Cuisine 'Burgers' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bodega Burgers - Downtown Yonge St.',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Burgers'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Bodega+Burgers+-+Downtown+Yonge+St./data=!4m2!3m1!1s0x882b352153322765:0x34909f452676a2e7',
     NULL, 'curated');

-- BRICKYARD BBQ & BAR
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('BRICKYARD BBQ & BAR',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/BRICKYARD+BBQ+%26+BAR/data=!4m2!3m1!1s0x882b37fcb0db171b:0x6daf084313b1cecf',
     NULL, 'curated');

-- Smashed Patty
-- Cuisine 'Burgers' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Smashed Patty',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Burgers'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Smashed+Patty/data=!4m2!3m1!1s0x882b418f4d971aa7:0xbf064fa8c971e270',
     NULL, 'curated');

-- BOBO Bento Box
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('BOBO Bento Box',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/BOBO+Bento+Box/data=!4m2!3m1!1s0x882b3514a38d1ec5:0xa6c02c21ed636085',
     'spice bag', 'curated');

-- Michael Collins Irish Pub
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Michael Collins Irish Pub',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Michael+Collins+Irish+Pub/data=!4m2!3m1!1s0x882b35dc67a7416f:0x131a7ca81788bc1',
     'spice bag', 'curated');

-- Good Behaviour Ice Cream and Sub Sandwiches
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Good Behaviour Ice Cream and Sub Sandwiches',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Good+Behaviour+Ice+Cream+and+Sub+Sandwiches/data=!4m2!3m1!1s0x89d4cd5903f9b3fb:0xb3c33cd2c7988e7f',
     NULL, 'curated');

-- 大柠制茶Sense Maker(DT)
-- Cuisine 'Boba' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('大柠制茶Sense Maker(DT)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Boba'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/%E5%A4%A7%E6%9F%A0%E5%88%B6%E8%8C%B6Sense+Maker(DT)/data=!4m2!3m1!1s0x882b352db337c09f:0x1199532efc0b4cc0',
     NULL, 'curated');

-- Brasas Churrasqueira Rotisserie & Grill
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Brasas Churrasqueira Rotisserie & Grill',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Brasas+Churrasqueira+Rotisserie+%26+Grill/data=!4m2!3m1!1s0x882b43cda41d210f:0xfebc4e1a6bfeb2cf',
     NULL, 'curated');

-- Bakerrae - Modern Filipino Bakery
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bakerrae - Modern Filipino Bakery',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Bakerrae+-+Modern+Filipino+Bakery/data=!4m2!3m1!1s0x89d4cb00755e82a3:0x7265c6c01758ee93',
     NULL, 'curated');

-- Lezzet Shawarma Falafel House
-- Cuisine 'Middle Eastern' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Lezzet Shawarma Falafel House',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Middle Eastern'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Lezzet+Shawarma+Falafel+House/data=!4m2!3m1!1s0x882b388061bc2fc7:0x149cd887591b6fd',
     NULL, 'curated');

-- Yaseen’s Shawarma
-- Cuisine 'Middle Eastern' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Yaseen’s Shawarma',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Middle Eastern'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Yaseen%E2%80%99s+Shawarma/data=!4m2!3m1!1s0x882b39b99a6b9b3b:0xe665fcfb50323c3c',
     NULL, 'curated');

-- The Bell & The Beacon
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('The Bell & The Beacon',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/The+Bell+%26+The+Beacon/data=!4m2!3m1!1s0x882b3514a287252b:0xe8239bc0488206f4',
     NULL, 'curated');

-- Trinacria Espresso Italiano
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Trinacria Espresso Italiano',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Trinacria+Espresso+Italiano/data=!4m2!3m1!1s0x89d4cd7fe31491bf:0x4b0e7b5726f96dd0',
     NULL, 'curated');

-- Kettlemans Bagel
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64179, -79.40156, '33 Bathurst Street', 'King West',
--   (outside the map: 847 Brown's Line, Alderwood)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kettlemans Bagel',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Kettlemans+Bagel/data=!4m2!3m1!1s0x882b3565d2bfecb9:0x7999edf9bff99275',
     NULL, 'curated');

-- Soul Smash Burgers
-- Cuisine 'Burgers' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Soul Smash Burgers',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Burgers'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Soul+Smash+Burgers/data=!4m2!3m1!1s0x882b437f5706bf21:0xcf24001dc49946c0',
     NULL, 'curated');

-- Crudo Pizza & Panuozzo
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Crudo Pizza & Panuozzo',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Crudo+Pizza+%26+Panuozzo/data=!4m2!3m1!1s0x882b3731624be35d:0x48d20e5234b3efdf',
     NULL, 'curated');

-- Rose's Viet Subs
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Rose''s Viet Subs',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Rose''s+Viet+Subs/data=!4m2!3m1!1s0x882b35000148c5b1:0x2264cd674911d1dc',
     NULL, 'curated');

-- Hanoi Bites
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Hanoi Bites',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Hanoi+Bites/data=!4m2!3m1!1s0x882b35a2626fb9d3:0x6578aa5e92ec5d31',
     NULL, 'curated');

-- THECOMET
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('THECOMET',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/THECOMET/data=!4m2!3m1!1s0x882b35001a00f957:0x7b790a02e990891',
     NULL, 'curated');

-- Carnicero's
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Carnicero''s',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Carnicero''s/data=!4m2!3m1!1s0x89d4cb303364eef1:0xa9be01356e747cbe',
     NULL, 'curated');

-- Alfie’s Sandwiches+Market
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Alfie’s Sandwiches+Market',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Alfie%E2%80%99s+Sandwiches%2BMarket/data=!4m2!3m1!1s0x882b35bf00d49759:0xa4d212b3127867e3',
     NULL, 'curated');

-- Tantxo Steak Bar
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Tantxo Steak Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Tantxo+Steak+Bar/data=!4m2!3m1!1s0x882b35fea1ecef69:0x9f11e555eaf8887b',
     NULL, 'curated');

-- TwelveFoodTruck
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('TwelveFoodTruck',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/TwelveFoodTruck/data=!4m2!3m1!1s0x882b35852d27fd7d:0x334e93cfdfa9dc95',
     NULL, 'curated');

-- Onigiri Co.
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Onigiri Co.',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Onigiri+Co./data=!4m2!3m1!1s0x89d4cbfca76374a1:0x645a0cfb90ea7d59',
     NULL, 'curated');

-- Takoyaki6ix
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Takoyaki6ix',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Takoyaki6ix/data=!4m2!3m1!1s0x882b355501a47509:0x3a509cbaef41302c',
     NULL, 'curated');

-- Arisu Korean BBQ & Sushi
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Arisu Korean BBQ & Sushi',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Arisu+Korean+BBQ+%26+Sushi/data=!4m2!3m1!1s0x882b3492404f7b03:0x57924c2d0520ac5f',
     NULL, 'curated');

-- TOGO COFFEE 土狗咖啡 （Midtown)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
-- The name says Midtown, which may be outside the map.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('TOGO COFFEE 土狗咖啡 （Midtown)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/TOGO+COFFEE+%E5%9C%9F%E7%8B%97%E5%92%96%E5%95%A1+%EF%BC%88Midtown)/data=!4m2!3m1!1s0x882b332dc1844beb:0x40ac47f2b1888636',
     NULL, 'curated');

-- Lee's Stonemill Rice Roll
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Lee''s Stonemill Rice Roll',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Lee''s+Stonemill+Rice+Roll/data=!4m2!3m1!1s0x882b416ba632a1d1:0x31a77738ccf14d20',
     NULL, 'curated');

-- APO FOOD
-- Matched to OpenStreetMap 'APO Filipino Cuisine': check it is the right place.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('APO FOOD',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.67115, -79.37494, '29 Howard Street', 'Downtown',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/APO+FOOD/data=!4m2!3m1!1s0x882b2f8457ecc915:0x3f3f89318bee6bab',
     NULL, 'curated');

-- Banh Mi Tan Đinh Bakery
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Banh Mi Tan Đinh Bakery',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Banh+Mi+Tan+%C4%90inh+Bakery/data=!4m2!3m1!1s0x882b478612181373:0xb44711ed3ad7bf44',
     NULL, 'curated');

-- Peter's on Eglinton Restaurant
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Peter''s on Eglinton Restaurant',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Peter''s+on+Eglinton+Restaurant/data=!4m2!3m1!1s0x882b3898a34b2c25:0x1c5dff3a9f6706b1',
     NULL, 'curated');

-- Adega Restaurante
-- Matched to OpenStreetMap 'Adega'.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Adega Restaurante',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.65739, -79.38327, '33 Elm Street', 'Downtown',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Adega+Restaurante/data=!4m2!3m1!1s0x882b34ca5faee159:0x9767364296f32ad0',
     NULL, 'curated');

-- Aisle 3 Bar
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Aisle 3 Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Aisle+3+Bar/data=!4m2!3m1!1s0x882b359719740533:0x959b735db740b6a2',
     NULL, 'curated');

-- Pennies
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64328, -79.41211, '127 Strachan Avenue', 'West Queen West',
--   43.65496, -79.41685, '667 College Street', 'Little Italy',
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Pennies',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Pennies/data=!4m2!3m1!1s0x882b350074ab1aef:0x1d70181b7568964',
     NULL, 'curated');

-- Pennies
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64328, -79.41211, '127 Strachan Avenue', 'West Queen West',
--   43.65496, -79.41685, '667 College Street', 'Little Italy',
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Pennies',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Pennies/data=!4m2!3m1!1s0x882b34e291be0d29:0xda22c63ab30aae14',
     NULL, 'curated');

-- JAPADOG
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.66346, -79.38370, '509 Yonge Street', 'Church-Wellesley',
--   (outside the map: 100 City Centre Drive, City Centre)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('JAPADOG',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/JAPADOG/data=!4m2!3m1!1s0x882b352f8069cd59:0xfb9aee9b07841cb',
     NULL, 'curated');

-- JAPADOG
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.66346, -79.38370, '509 Yonge Street', 'Church-Wellesley',
--   (outside the map: 100 City Centre Drive, City Centre)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('JAPADOG',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/JAPADOG/data=!4m2!3m1!1s0x882b350af79bac15:0xab160a5e7f0b349',
     NULL, 'curated');

-- Cong Caphe (Downtown Toronto)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Cong Caphe (Downtown Toronto)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Cong+Caphe+(Downtown+Toronto)/data=!4m2!3m1!1s0x882b356ae1ab8cf9:0x41a8a3d74a6530e',
     NULL, 'curated');

-- Cong Caphe (Annex)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Cong Caphe (Annex)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Cong+Caphe+(Annex)/data=!4m2!3m1!1s0x882b35bbddd1b69f:0xd2b7a52ca054dd4a',
     NULL, 'curated');

-- Tibet Café and Bar
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Tibet Café and Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Tibet+Caf%C3%A9+and+Bar/data=!4m2!3m1!1s0x882b34c24da14117:0x97fdb71828e10b25',
     NULL, 'curated');

-- Wu Wei Coffee | 无为
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Wu Wei Coffee | 无为',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Wu+Wei+Coffee+%7C+%E6%97%A0%E4%B8%BA/data=!4m2!3m1!1s0x882b35004898ee0b:0xa955a7f886763118',
     NULL, 'curated');

-- Pedaal Coffee + Bikes
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Pedaal Coffee + Bikes',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Pedaal+Coffee+%2B+Bikes/data=!4m2!3m1!1s0x882b357d0e18d5c5:0xfb14d319416ee956',
     NULL, 'curated');

-- Nice Slice - Hot Pizza, Cold Drinks
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Nice Slice - Hot Pizza, Cold Drinks',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Nice+Slice+-+Hot+Pizza,+Cold+Drinks/data=!4m2!3m1!1s0x882b35ff0aee063d:0x5f6460572b2f70c',
     NULL, 'curated');

-- POPCORE
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('POPCORE',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/POPCORE/data=!4m2!3m1!1s0x882b358daf0a6c93:0x39a686f5fde61b2f',
     NULL, 'curated');

-- 111 Ramyun
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('111 Ramyun',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/111+Ramyun/data=!4m2!3m1!1s0x882b33007c3e5273:0x44853b9d01cc43a',
     NULL, 'curated');

-- Butter Baker Market Café
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Butter Baker Market Café',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Butter+Baker+Market+Caf%C3%A9/data=!4m2!3m1!1s0x882b34cbb8393229:0x307dfb689d218034',
     NULL, 'curated');

-- BEAR Steak Sandwiches
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('BEAR Steak Sandwiches',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/BEAR+Steak+Sandwiches/data=!4m2!3m1!1s0x882b350ddc183c83:0x44117f5d5dce9191',
     NULL, 'curated');

-- Cơm Nước
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Cơm Nước',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/C%C6%A1m+N%C6%B0%E1%BB%9Bc/data=!4m2!3m1!1s0x89d4cb3cb4646d19:0x1f16ccaeac28213b',
     NULL, 'curated');

-- Honey Chinese
-- Cuisine 'Chinese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Honey Chinese',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Honey+Chinese/data=!4m2!3m1!1s0x882b35dfb67d563b:0xc3ba28edf99dedc4',
     NULL, 'curated');

-- 665 Yonge St
-- Saved in Google Maps as the address "665 Yonge St": enter the business name.
-- Location from the cached OpenStreetMap results.
-- OpenStreetMap businesses at this address (may not be the one you saved): Artist Alley Shop
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    (TODO_NAME,
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.66841, -79.38583, '665 Yonge Street', 'Church-Wellesley',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/665+Yonge+St/data=!4m2!3m1!1s0x882b34b200700001:0x150b796ed6f6fc68',
     NULL, 'curated');

-- Tre Rose Bakery
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Tre Rose Bakery',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Tre+Rose+Bakery/data=!4m2!3m1!1s0x882b3a72542d3c35:0x4e111c6f9f8f47f7',
     NULL, 'curated');

-- Bot Chien Saigon
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bot Chien Saigon',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Bot+Chien+Saigon/data=!4m2!3m1!1s0x882b47a357267475:0xc4acde939ec54959',
     NULL, 'curated');

-- Casa Morales
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Casa Morales',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Casa+Morales/data=!4m2!3m1!1s0x882b35001a9e35a9:0xb26b3c416f36ea2d',
     NULL, 'curated');

-- Kaminari Ramen Bar
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kaminari Ramen Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Kaminari+Ramen+Bar/data=!4m2!3m1!1s0x882b3555a3a7b6eb:0x74c98a86278bcef3',
     NULL, 'curated');

-- Yellow Mellow
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Yellow Mellow',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Yellow+Mellow/data=!4m2!3m1!1s0x882b35feae846709:0x7f34a6e3b7cc6713',
     NULL, 'curated');

-- La Salumeria
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('La Salumeria',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/La+Salumeria/data=!4m2!3m1!1s0x882b333934582933:0xb56a81d36397070a',
     NULL, 'curated');

-- Bestco Fresh Foods Downtown Store
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bestco Fresh Foods Downtown Store',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Bestco+Fresh+Foods+Downtown+Store/data=!4m2!3m1!1s0x882b3500693b2a03:0xed43aedc75710e03',
     NULL, 'curated');

-- Starving Artist
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   (outside the map: 833 Runnymede Road, Junction Area)
--   43.65468, -79.42188, '810 College Street', 'Trinity-Bellwoods',
--   (outside the map: 2141 Kipling Avenue, Etobicoke)
--   (outside the map: St. Clair Avenue West, Corso Italia-Davenport)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Starving Artist',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Starving+Artist/data=!4m2!3m1!1s0x882b3b72b3398d41:0x519a4f54f121fa5c',
     NULL, 'curated');

-- Wakame Sushi + Bubble Tea
-- Cuisine 'Boba' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Wakame Sushi + Bubble Tea',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Boba'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Wakame+Sushi+%2B+Bubble+Tea/data=!4m2!3m1!1s0x882b30ea8bd0b9b1:0xce6ff5ecc113a2ca',
     NULL, 'curated');

-- The Hut Smoothie and Juice Bar
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('The Hut Smoothie and Juice Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/The+Hut+Smoothie+and+Juice+Bar/data=!4m2!3m1!1s0x882b339ac8138437:0x8e03b55b6ab6f4bf',
     NULL, 'curated');

-- Marq's Chicago Beef
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Marq''s Chicago Beef',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Marq''s+Chicago+Beef/data=!4m2!3m1!1s0x882b355b19478211:0xf77efce7dd7b546',
     NULL, 'curated');

-- 93 Ossington Ave
-- Saved in Google Maps as the address "93 Ossington Ave": enter the business name.
-- Location from the cached OpenStreetMap results.
-- OpenStreetMap businesses at this address (may not be the one you saved): The Lunch Lady of Saigon
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    (TODO_NAME,
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.64630, -79.41944, '93 Ossington Avenue', 'Trinity-Bellwoods',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/93+Ossington+Ave/data=!4m2!3m1!1s0x882b34fc268b82f7:0x2edaccb5770fb55c',
     NULL, 'curated');

-- Brown Donkatsu - DOWNTOWN
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.65561, -79.38486, '138 Dundas Street West', 'Downtown',
--   43.66574, -79.40772, '487 Bloor Street West', 'Harbord Village',
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Brown Donkatsu - DOWNTOWN',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Brown+Donkatsu+-+DOWNTOWN/data=!4m2!3m1!1s0x882b351d3329983d:0xfe4e14bb90a3e3c6',
     NULL, 'curated');

-- Cha Cheng Tealato
-- Cuisine 'Boba' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Cha Cheng Tealato',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Boba'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Cha+Cheng+Tealato/data=!4m2!3m1!1s0x882b35a513614941:0xb08d83aab45a19b0',
     NULL, 'curated');

-- Bonito's
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bonito''s',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Bonito''s/data=!4m2!3m1!1s0x882b357ec2487af9:0x114d8915fc10253b',
     NULL, 'curated');

-- Chungneon Cupbap 청년컵밥
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Chungneon Cupbap 청년컵밥',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Chungneon+Cupbap+%EC%B2%AD%EB%85%84%EC%BB%B5%EB%B0%A5/data=!4m2!3m1!1s0x882b35d52870209f:0x50b2dc2504dc29a9',
     NULL, 'curated');

-- Susie's Rise & Dine
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Susie''s Rise & Dine',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Susie''s+Rise+%26+Dine/data=!4m2!3m1!1s0x882b35b21ae2c47d:0x8cd687128fa22a1d',
     NULL, 'curated');

-- koi ː japan sushi
-- Cuisine 'Fish (Raw)' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('koi ː japan sushi',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/koi+%CB%90+japan+sushi/data=!4m2!3m1!1s0x882b35e482037c83:0xacac6efb900f565a',
     NULL, 'curated');

-- Sinjeon Topokki - Church
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Sinjeon Topokki - Church',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Sinjeon+Topokki+-+Church/data=!4m2!3m1!1s0x89d4cb48bc39076d:0xdfaf0f267832f72a',
     NULL, 'curated');

-- 199 Baldwin St
-- Saved in Google Maps as the address "199 Baldwin St": enter the business name.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    (TODO_NAME,
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.65448, -79.40164, '199 Baldwin Street', 'Kensington Market',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/199+Baldwin+St/data=!4m2!3m1!1s0x882b34c26b6e372f:0x872044f43ad30ea4',
     NULL, 'curated');

-- 'ONO Poké Bar
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   (outside the map: Annie Craig Drive, Humber Bay Shores)
--   43.63917, -79.41581, 'Lynn Williams Street', 'Fort York-Liberty Village',
-- Cuisine 'Fish (Raw)' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('''ONO Poké Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/''''ONO+Pok%C3%A9+Bar''/data=!4m2!3m1!1s0x882b350e698e34bf:0x8423fcd7818d03a5',
     NULL, 'curated');

-- The Oats Kafe
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('The Oats Kafe',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/The+Oats+Kafe/data=!4m2!3m1!1s0x882b35898debe989:0x611aa45b5f15605e',
     NULL, 'curated');

-- Industry Snack Bar
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Industry Snack Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Industry+Snack+Bar/data=!4m2!3m1!1s0x882b35d95d8678e1:0x724f66dfba16007',
     NULL, 'curated');

-- Taqueria el pastorcito
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   (outside the map: 988 Danforth Avenue, The Pocket)
--   (outside the map: 1160 Bloor Street West, Wallace Emerson)
--   43.65533, -79.41880, '718 College Street', 'Little Italy',
-- Cuisine 'Mexican' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Taqueria el pastorcito',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Taqueria+el+pastorcito/data=!4m2!3m1!1s0x882b3500065af5b7:0x984d8686e6087926',
     NULL, 'curated');

-- Amanecer Latino Restaurante Mexicano
-- Cuisine 'Mexican' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Amanecer Latino Restaurante Mexicano',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Amanecer+Latino+Restaurante+Mexicano/data=!4m2!3m1!1s0x882b3398c2874061:0xf62cd0693e894423',
     NULL, 'curated');

-- Thanh Son TOFU
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Thanh Son TOFU',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Thanh+Son+TOFU/data=!4m2!3m1!1s0x882b47a33a2ad057:0x1c493c4ea5a9f42b',
     NULL, 'curated');

-- Juicy Dumpling in Midtown
-- Cuisine 'Chinese' is a guess from the name.
-- The name says Midtown, which may be outside the map.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Juicy Dumpling in Midtown',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Juicy+Dumpling+in+Midtown/data=!4m2!3m1!1s0x882b33f5e1c20baf:0xf06c20debcebfc26',
     NULL, 'curated');

-- 564 Classic Ave
-- Saved in Google Maps as the address "564 Classic Ave": enter the business name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    (TODO_NAME,
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, '564 Classic Ave', TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/564+Classic+Ave/data=!4m2!3m1!1s0x882b34bfb1758d7b:0x5ecf379c78fd5ea7',
     'shuttle dropoff', 'curated');

-- Green Box
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.65125, -79.37856, '151 Yonge Street', 'Downtown',
--   43.64958, -79.38652, '200 University Avenue', 'Entertainment District',
--   43.65081, -79.38776, 'Simcoe Street', 'Downtown',
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Green Box',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Green+Box/data=!4m2!3m1!1s0x89d4cb0027fbb7a3:0xe9b38ee80cd0bf52',
     NULL, 'curated');

-- Barburu
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Barburu',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Barburu/data=!4m2!3m1!1s0x882b41fa6a93d069:0xef6a9b2c9987a54e',
     NULL, 'curated');

-- ONNURI 감자탕 (Korean Restaurant)
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('ONNURI 감자탕 (Korean Restaurant)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/ONNURI+%EA%B0%90%EC%9E%90%ED%83%95+(Korean+Restaurant)/data=!4m2!3m1!1s0x882b41cade8fe379:0x6c941abf159a8580',
     NULL, 'curated');

-- Primrose Bagel Co
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Primrose Bagel Co',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Primrose+Bagel+Co/data=!4m2!3m1!1s0x882b334c4c3c5513:0xde88ee362cbc70a2',
     NULL, 'curated');

-- Dave's Hot Chicken
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.65725, -79.38149, '228 Yonge Street', 'Downtown',
--   (outside the map: 1130 Queen Street East, South Riverdale)
--   43.64717, -79.37825, 'PATH Main Route', 'Financial District',
--   (outside the map: 1582 Queen Street West, Parkdale)
--   (outside the map: 2066 Yonge Street, Yonge & Eglinton)
--   (outside the map: Upper Level, Liverpool)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Dave''s Hot Chicken',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Dave''s+Hot+Chicken/data=!4m2!3m1!1s0x882b3363b4e196e9:0xb706c73c27e17888',
     NULL, 'curated');

-- 620 Yonge St
-- Saved in Google Maps as the address "620 Yonge St": enter the business name.
-- Location from the cached OpenStreetMap results.
-- OpenStreetMap businesses at this address (may not be the one you saved): Beach Hill Smokehouse, Vava Designer Cakes & Gelato
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    (TODO_NAME,
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.66613, -79.38520, '620 Yonge Street', 'Church-Wellesley',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/620+Yonge+St/data=!4m2!3m1!1s0x882b34b22d449c7d:0xa16c3ce6846845f',
     NULL, 'curated');

-- 656 Bloor St W
-- Saved in Google Maps as the address "656 Bloor St W": enter the business name.
-- Location from the cached OpenStreetMap results.
-- OpenStreetMap businesses at this address (may not be the one you saved): Hodo Kwaja
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    (TODO_NAME,
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.66430, -79.41557, '656 Bloor Street West', 'Mirvish Village',
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/656+Bloor+St+W/data=!4m2!3m1!1s0x882b348da1c4ce6f:0x973b3bf3f7d3e7d6',
     NULL, 'curated');

-- Moretti Caffe
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Moretti Caffe',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Moretti+Caffe/data=!4m2!3m1!1s0x882b353423d85e4d:0x7a66bc1fefa3918',
     NULL, 'curated');

-- Bake Code Croissanterie
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bake Code Croissanterie',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Bake+Code+Croissanterie/data=!4m2!3m1!1s0x882b359814fce2b3:0x6a520bf762aaf235',
     NULL, 'curated');

-- Kream Dessert
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kream Dessert',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Kream+Dessert/data=!4m2!3m1!1s0x882b35537ce42401:0x6474b516f2935a65',
     NULL, 'curated');

-- Takumi Ramen
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Takumi Ramen',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Takumi+Ramen/data=!4m2!3m1!1s0x882b410ab87946b9:0xcaa19a814b9b4c67',
     '"mid"', 'curated');

-- Chi's Congee & Noodle House
-- Cuisine 'Chinese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, visited_on, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Chi''s Congee & Noodle House',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     TODO_LATITUDE, TODO_LONGITUDE, TODO_ADDRESS, TODO_NEIGHBOURHOOD,
     TODO_PRICE, 0, NULL, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Chi''s+Congee+%26+Noodle+House/data=!4m2!3m1!1s0x882b41464e3f6843:0x6f5eb6f46f0a584a',
     'congee queen portioning', 'curated');


-- ========== Left out: 50 rows. Check these in case any was judged wrongly. ==========

-- ---------- Outside the map (the database rejects these coordinates): 9 ----------
-- Chiang Mai Mississauga (the name says it is outside central Toronto)
--   https://www.google.com/maps/place/Chiang+Mai+Mississauga/data=!4m2!3m1!1s0x882b47b591594531:0xcce8219d46e8af23
-- Brown Donkatsu Mississauga (the name says it is outside central Toronto)
--   https://www.google.com/maps/place/Brown+Donkatsu+Mississauga/data=!4m2!3m1!1s0x882b4163b98c9287:0xc0435b66ac8ed7ad
-- Kenzo Ramen Etobicoke (the name says it is outside central Toronto)
--   https://www.google.com/maps/place/Kenzo+Ramen+Etobicoke/data=!4m2!3m1!1s0x882b3769ed643499:0xfa8be996d694a88a
-- Thai Barn Na Mississauga (the name says it is outside central Toronto)
--   https://www.google.com/maps/place/Thai+Barn+Na+Mississauga/data=!4m2!3m1!1s0x882b470e9c440cdb:0x7f5e8da7a948cfe3
-- 116 Ryding Ave (OpenStreetMap: 116 Ryding Avenue, 43.66950 -79.47647)
--   https://www.google.com/maps/place/116+Ryding+Ave/data=!4m2!3m1!1s0x882b36a17e63d29b:0xae5fca43f99c6207
-- Katsuya - Mississauga (the name says it is outside central Toronto)
--   https://www.google.com/maps/place/Katsuya+-+Mississauga/data=!4m2!3m1!1s0x882b477e1485320d:0x8346297762e3efbb
-- 1274 St Clair Ave W (OpenStreetMap: 1274 St. Clair Avenue West, 43.67718 -79.44716)
--   https://www.google.com/maps/place/1274+St+Clair+Ave+W/data=!4m2!3m1!1s0x882b34733a61148f:0x7a922e7add73faea
-- 1075 Yonge St (OpenStreetMap: 1075 Yonge Street, 43.67900 -79.39016)
--   https://www.google.com/maps/place/1075+Yonge+St/data=!4m2!3m1!1s0x882b3357dd53eaeb:0x5d04f6e5c48df3f0
-- Mabu Generation（Mississauga）麻布 (the name says it is outside central Toronto)
--   https://www.google.com/maps/place/Mabu+Generation%EF%BC%88Mississauga%EF%BC%89%E9%BA%BB%E5%B8%83/data=!4m2!3m1!1s0x882b41fe92522ce3:0x7b81f2531fd94a92

-- ---------- Not a food spot (judged from the name or OpenStreetMap type): 39 ----------
-- Sheridan Centre
--   https://www.google.com/maps/place/Sheridan+Centre/data=!4m2!3m1!1s0x882b438bbcbb1dc9:0xbef7e713449f9a41
-- Berczy Square - 33 Yonge Street
--   https://www.google.com/maps/place/Berczy+Square+-+33+Yonge+Street/data=!4m2!3m1!1s0x89d4cbc57c07e76f:0x38e9f3c4416dc5f3
-- East Don Trail
--   https://www.google.com/maps/place/East+Don+Trail/data=!4m2!3m1!1s0x89d4cd197219cb27:0x10ab32781a39134
-- Go For Game
--   https://www.google.com/maps/place/Go+For+Game/data=!4m2!3m1!1s0x882b35def27177a9:0x55ee1520b6177738
-- ARMED Jewelry Trinity Bellwoods
--   https://www.google.com/maps/place/ARMED+Jewelry+Trinity+Bellwoods/data=!4m2!3m1!1s0x882b3566f288aad3:0x645ca931a130c252
-- Kariya Park
--   https://www.google.com/maps/place/Kariya+Park/data=!4m2!3m1!1s0x882b4726ff1132a5:0x4d1abae7db0467f8
-- Daniel Jewellers & Vendors Market
--   https://www.google.com/maps/place/Daniel+Jewellers+%26+Vendors+Market/data=!4m2!3m1!1s0x89d4cb76e6bf8839:0x37de9383a3388620
-- High Park Zoo
--   https://www.google.com/maps/place/High+Park+Zoo/data=!4m2!3m1!1s0x882b35d219ac7ac3:0xd30dc6c35d444b7c
-- Salmon Run Ladder
--   https://www.google.com/maps/place/Salmon+Run+Ladder/data=!4m2!3m1!1s0x882b371bc71a7681:0x375408cea3638003
-- Second Voyage Vintage (inside The Vintage Hall)
--   https://www.google.com/maps/place/Second+Voyage+Vintage+(inside+The+Vintage+Hall)/data=!4m2!3m1!1s0x89d4cb75ac66fff1:0x9aa05df387879133
-- Mes Amis Barbershop
--   https://www.google.com/maps/place/Mes+Amis+Barbershop/data=!4m2!3m1!1s0x882b453690fc6e93:0xa2cc566654eeb37
-- Rans closet - Queen St East
--   https://www.google.com/maps/place/Rans+closet+-+Queen+St+East/data=!4m2!3m1!1s0x89d4cb94d6829bab:0x9dc41f1e37c71e80
-- Value Village
--   https://www.google.com/maps/place/Value+Village/data=!4m2!3m1!1s0x882b35003d44bb43:0x97e7a809aff74720
-- Sanko Trading Co.
--   https://www.google.com/maps/place/Sanko+Trading+Co./data=!4m2!3m1!1s0x882b34e3eeed4abd:0xedf5aef87296ae91
-- Toronto Public Library - North York Central Library
--   https://www.google.com/maps/place/Toronto+Public+Library+-+North+York+Central+Library/data=!4m2!3m1!1s0x882b2d71ddc19853:0xccf7328e0862abc2
-- Downtown Camera Ltd
--   https://www.google.com/maps/place/Downtown+Camera+Ltd/data=!4m2!3m1!1s0x89d4cb338559e645:0x162cb1711931f4d7
-- Perfect Leather Goods Ltd.
--   https://www.google.com/maps/place/Perfect+Leather+Goods+Ltd./data=!4m2!3m1!1s0x882b34deee9e3385:0xca291368f19f7b87
-- Mystiq Parc
--   https://www.google.com/maps/place/Mystiq+Parc/data=!4m2!3m1!1s0x882b3500275bd385:0xf26c8d4e0e5b0a12
-- Midnight Arcade
--   https://www.google.com/maps/place/Midnight+Arcade/data=!4m2!3m1!1s0x882b358852b35981:0x110df284c95dccaf
-- Evergreen Brick Works
--   https://www.google.com/maps/place/Evergreen+Brick+Works/data=!4m2!3m1!1s0x89d4cca4bfce4727:0x9024396b8b3daf91
-- Midoco Art & Office Supplies
--   https://www.google.com/maps/place/Midoco+Art+%26+Office+Supplies/data=!4m2!3m1!1s0x882b3493c677b627:0xd887699082c46dd3
-- Wonder Pens
--   https://www.google.com/maps/place/Wonder+Pens/data=!4m2!3m1!1s0x882b34e56b8d4bf3:0xc5fd86563258995
-- Paper Plus Cloth - Japanese Stationery, Paper and Pen Store
--   https://www.google.com/maps/place/Paper+Plus+Cloth+-+Japanese+Stationery,+Paper+and+Pen+Store/data=!4m2!3m1!1s0x882b35ac6377c2cf:0x5a1b92a587d4640d
-- Biidaasige Park
--   https://www.google.com/maps/place/Biidaasige+Park/data=!4m2!3m1!1s0x89d4cb19046657fb:0x3e5c8238342855a7
-- High Notes Vinyl Shop
--   https://www.google.com/maps/place/High+Notes+Vinyl+Shop/data=!4m2!3m1!1s0x882b21e0030bff19:0x7b79c2772a80909a
-- Wahoo Arcade & Claw Machine 弹珠机娃娃机电玩城
--   https://www.google.com/maps/place/Wahoo+Arcade+%26+Claw+Machine+%E5%BC%B9%E7%8F%A0%E6%9C%BA%E5%A8%83%E5%A8%83%E6%9C%BA%E7%94%B5%E7%8E%A9%E5%9F%8E/data=!4m2!3m1!1s0x882b35199facc6c5:0x8c73cf3f6c7ac748
-- Love Park
--   https://www.google.com/maps/place/Love+Park/data=!4m2!3m1!1s0x89d4cbf83b96c921:0x957d14059efb18ca
-- Meeplemart
--   https://www.google.com/maps/place/Meeplemart/data=!4m2!3m1!1s0x89d4cb70b2370d39:0xdab1ea4ecfff7767
-- 43°37'56.8"N 79°44'06.8"W
--   https://www.google.com/maps/search/43.6324444,-79.7352222
-- Camouflage Military Surplus and Supplies
--   https://www.google.com/maps/place/Camouflage+Military+Surplus+and+Supplies/data=!4m2!3m1!1s0x882b356a0b7604df:0x26aa6575e3887632
-- Sonic Boom
--   https://www.google.com/maps/place/Sonic+Boom/data=!4m2!3m1!1s0x882b3493cbfa391b:0x43642a10f0c179ca
-- Banana Games & Hobby
--   https://www.google.com/maps/place/Banana+Games+%26+Hobby/data=!4m2!3m1!1s0x882b354b0eec22cd:0x9b373be6a520feeb
-- QB HOUSE Yorkville
--   https://www.google.com/maps/place/QB+HOUSE+Yorkville/data=!4m2!3m1!1s0x882b35bce56af7c9:0x3c35b8218c8e7c78
-- Interesting Things
--   https://www.google.com/maps/place/Interesting+Things/data=!4m2!3m1!1s0x882b3535b75f9df7:0x1d165d57d0f82248
-- Hobbiesville Toronto
--   https://www.google.com/maps/place/Hobbiesville+Toronto/data=!4m2!3m1!1s0x882b35fa599be05d:0x5a2ed0947c111f48
-- Studio Brillantine
--   https://www.google.com/maps/place/Studio+Brillantine/data=!4m2!3m1!1s0x882b35b22636de37:0x5f9c72334ccdd79e
-- Raccoon Park
--   https://www.google.com/maps/place/Raccoon+Park/data=!4m2!3m1!1s0x882b33003e3e9873:0xfbe2f15f3bbcb8d4
-- Shops on Yonge
--   https://www.google.com/maps/place/Shops+on+Yonge/data=!4m2!3m1!1s0x882b2cf9f37e6b49:0x690eb85115f47989
-- Mavis Rd & Avonwick Ave
--   https://www.google.com/maps/place/Mavis+Rd+%26+Avonwick+Ave/data=!4m2!3m1!1s0x882b40f3df3d10b9:0xdda93156dd200528

-- ---------- Already in spots.sql: 2 ----------
-- Pokito - Chefs Hall (420 Queen Street West, Alexandra Park (43.64853 -79.39798, inside))
--   https://www.google.com/maps/place/Pokito+-+Chefs+Hall/data=!4m2!3m1!1s0x882b35d989d9fa49:0xf4a3fde1783c09a2
-- The Daily Dumpling Wonton Co (792 College Street, Trinity-Bellwoods (43.65481 -79.42124, inside))
--   https://www.google.com/maps/place/The+Daily+Dumpling+Wonton+Co/data=!4m2!3m1!1s0x882b35a6d18bff37:0x31e4f3e7f254eac
