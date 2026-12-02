-- BiteRadius: places from review.csv that need details entered by hand.
-- One INSERT per place, using the columns of server/data/biteradius.sql.
--
-- Every TODO_ word marks a value that could not be determined:
--   TODO_NAME, TODO_ADDRESS, TODO_NEIGHBOURHOOD   quoted text, e.g. 'Kensington Market'
--   TODO_CUISINE                                  quoted name from the cuisines table, e.g. 'Japanese'
--   TODO_LATITUDE, TODO_LONGITUDE                 numbers inside the map (see boundary.js)
--   price (default '$$')                        '$', '$$' or '$$$'; checked by hand
--   TODO_DISH, TODO_DISH_IMAGE                    quoted text or NULL (image e.g. 'images/dishes/beef-pho.jpg')
--   TODO_RATING                                   number from 0 to 5, or NULL
-- visited is 0: for a visited place use 1.
-- TODO_ words are deliberately unquoted, so SQLite rejects any statement that is still unfinished.
-- Copy finished statements into biteradius.sql. Do not paste this whole file there.
-- Location data (c) OpenStreetMap contributors, ODbL.

-- Vilda's
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ("Vilda''s",
     (SELECT cuisine_id FROM cuisines WHERE name = "Sandwich"),
     43.64698, -79.42358, "209 Dovercourt Rd", 'Trinity-Bellwoods',
     "$", 0, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     "https://www.google.com/maps/place/Vilda's/data=!4m2!3m1!1s0x882b35ba67993397:0xbc9646e83059a6b4",
     NULL, 'curated');

-- Forno Cultura
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64418, -79.40072, '609 King Street West', 'King West',
--   43.64873, -79.38245, 'PATH Main Route', 'Financial District',
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Forno Cultura',
     (SELECT cuisine_id FROM cuisines WHERE name = "Cafe/Bakery"),
     43.64418, -79.40072, '609 King Street Wes', 'King West',
     "$", 0, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Forno+Cultura/data=!4m2!3m1!1s0x882b3532f9fc0035:0x84be14c5d58219ce',
     NULL, 'curated');

-- Kafe Coffee Inc
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kafe Coffee Inc',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64414, -79.41969, "1024 Queen St W", 'West Queen West',
     "$", 0, "Espresso Tonic", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Kafe+Coffee+Inc/data=!4m2!3m1!1s0x882b3500120d9597:0x235a4ffd7f0d17c6',
     NULL, 'curated');

-- Sinaloa Factory Kensington
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Sinaloa Factory Kensington',
     (SELECT cuisine_id FROM cuisines WHERE name = "Mexican"),
     43.65337, -79.40124, "181 Augusta Ave", "Kensington",
     "$$", 0, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Sinaloa+Factory+Kensington/data=!4m2!3m1!1s0x882b351c3c7fcd89:0xda6f5ae86153d9c2',
     NULL, 'curated');

-- Venerica Meats Grill
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Venerica Meats Grill',
     (SELECT cuisine_id FROM cuisines WHERE name = "Mexican"),
     43.65571, -79.41221, "558 College St", 'Palmerston-Little Italy',
     "$", 0, "Beef Steak Wrap", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Venerica+Meats+Grill/data=!4m2!3m1!1s0x882b351fe5fd1cfd:0x5bdec345689afc53',
     NULL, 'curated');

-- Side Piece Pizza
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Side Piece Pizza',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.64515, -79.38389, "146 Front St W", 'Entertainment District',
     "$", 0, "Spicy Pineapple Soppressata", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Side+Piece+Pizza/data=!4m2!3m1!1s0x882b3500715373c5:0xba44672cc3026a10',
     NULL, 'curated');

-- NOWWA COFFEE(Yonge st)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('NOWWA COFFEE(Yonge st)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66851, -79.38572, "667 Yonge St", 'Church-Wellesley',
     "$", 0, "Signature Gold Americano Mega Jug", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/NOWWA+COFFEE(Yonge+st)/data=!4m2!3m1!1s0x882b35003be3a3d7:0xcb4da5e13fef3072',
     NULL, 'curated');

-- SAKU (sushi & taco)
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64807, -79.40030, '478 Queen Street West', 'Alexandra Park',
--   43.65692, -79.38229, '22 Edward Street', 'Downtown',
-- Cuisine 'Fish (Raw)' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('SAKU (sushi & taco)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.64807, -79.40030, "478 Queen Street West", "Alxandra Park",
     "$$", 0, "Lobster Taco", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/SAKU+(sushi+%26+taco)/data=!4m2!3m1!1s0x882b34ddac4f423d:0x57459786f8351bdf',
     NULL, 'curated');

-- CMT8
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('CMT8',
     (SELECT cuisine_id FROM cuisines WHERE name = "Vietnamese"),
     43.65385, -79.39607, "81 Huron St", 'Chinatown',
     "$", 0, "Cold Cut Banh Mi", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/CMT8/data=!4m2!3m1!1s0x882b3540ceeff7fd:0x142b52be9740c80b',
     NULL, 'curated');


-- Chester Fried Chicken Express
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Chester Fried Chicken Express',
     (SELECT cuisine_id FROM cuisines WHERE name = "Other"),
     43.67111, -79.37513, "23 Howard St", 'Cabbagetown',
     "$", 0, "Lunch Combo", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Chester+Fried+Chicken+Express/data=!4m2!3m1!1s0x89d4cb53e6e4e2b9:0xf8259ce351fd07a7',
     NULL, 'curated');

-- Kingyo Fisherman's Market
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ("Kingyo Fisherman's Market",
     (SELECT cuisine_id FROM cuisines WHERE name = "Japanese"),
     43.66586, -79.36817, "51B Winchester St", 'Cabbagetown',
     "$$", 0, "Salmon Lover Don", TODO_DISH_IMAGE, TODO_RATING,
     "https://www.google.com/maps/place/Kingyo+Fisherman's+Market/data=!4m2!3m1!1s0x89d4cb4543751fc5:0x7182f34ffc4273ea",
     NULL, 'curated');

-- Imanishi Japanese Kitchen
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Imanishi Japanese Kitchen',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.64961, -79.42657, "1330 Dundas St W", 'Little Portugal',
     "$$", 0, "Beef Tataki", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Imanishi+Japanese+Kitchen/data=!4m2!3m1!1s0x882b3456144ca611:0x67866430ec0a9851',
     NULL, 'curated');

-- BIGBELLY - GREEK STREET FOOD
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.65497, -79.38677, '187 Dundas Street West', 'Downtown',
--   (outside the map: 3111 Dufferin Street, Yorkdale-Glen Park)
-- Cuisine 'Greek' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('BIGBELLY - GREEK STREET FOOD',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Greek'),
     43.65497, -79.38677, '187 Dundas Street West', 'Downtown',
     "$", 0, "Calamari Wrap", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/BIGBELLY+-+GREEK+STREET+FOOD/data=!4m2!3m1!1s0x882b35cf616d2289:0x695e60b789cf289c',
     NULL, 'curated');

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
     "$$", 0, "Detroit Style Margherita Pizza", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Great+Lakes+Brewery/data=!4m2!3m1!1s0x882b362fe24b1c37:0x4702ac8020de12de',
     NULL, 'curated');

-- Illstyl3 Sammies
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Illstyl3 Sammies',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64913, -79.39166, "300 Richmond St W", 'Entertainment District',
     "$", 0, "Cheesesteak Hoagie", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Illstyl3+Sammies/data=!4m2!3m1!1s0x882b34d00a648bb1:0x2f730ad777701e87',
     NULL, 'curated');

-- KACHI
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('KACHI',
     (SELECT cuisine_id FROM cuisines WHERE name = "Korean"),
     43.65382, -79.39509, "414 Dundas St W", 'Discovery District',
     "$$", 0, "Kimchi Jjigae", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/KACHI/data=!4m2!3m1!1s0x882b34c448b94155:0xa3cbf2656885be66',
     NULL, 'curated');

-- Fresca Pizza and Pasta
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Fresca Pizza and Pasta',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.65782, -79.40173, "302 College St", 'Kensington Market',
     "$", 0, "House Garlic Oil", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Fresca+Pizza+and+Pasta/data=!4m2!3m1!1s0x882b34c1c936eb4d:0x7b7ce3dd6b266766',
     NULL, 'curated');

-- Blooms Cafe
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Blooms Cafe',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66550, -79.38496, "596 Yonge St", 'Church-Wellesley',
     "$", 0, "Matcha/Sakura Mixed Cone", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Blooms+Cafe/data=!4m2!3m1!1s0x882b350009f1f043:0x47f7ac84fd6a8a81',
     NULL, 'curated');

-- And Banh Mi
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('And Banh Mi',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.65757, -79.38231, "13 Elm St", 'Downtown',
     "$", 0, "BBQ Pork Banh Mi", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/And+Banh+Mi/data=!4m2!3m1!1s0x882b354ac9d79f2f:0x4b8f180729d5f179',
     NULL, 'curated');

-- Saku Edward Toronto
-- Matched to OpenStreetMap 'Saku'. The 'SAKU (sushi & taco)' row may be this same branch.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Saku Edward Toronto',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.65692, -79.38229, '22 Edward Street', 'Downtown',
     "$$", 0, "Tokujyo Rosu Katsu", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Saku+Edward+Toronto/data=!4m2!3m1!1s0x882b359ed0491ed1:0x344d01bb64841cd7',
     NULL, 'curated');

-- Gyoza&Go
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Gyoza&Go',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Chinese'),
     43.66475, -79.38494, "3 Wellesleu St", 'Bay-Cloverhill',
     "$", 0, "Chili Wonton Noodles", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Gyoza%26Go/data=!4m2!3m1!1s0x882b35216dff391f:0x445d7f226233c195',
     NULL, 'curated');

-- Molly Tea (Downtown)
-- Cuisine 'Boba' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Molly Tea (Downtown)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Boba'),
     43.66564, -79.38502, "604 Yonge St", 'Church-Wellesley',
     "$", 0, "Premium Jasmine Milk Tea", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Molly+Tea+(Downtown)/data=!4m2!3m1!1s0x882b350000d27be9:0x4c3c0766358533da',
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
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('RUDY',
     (SELECT cuisine_id FROM cuisines WHERE name = "Burgers"),
     43.65492, -79.41477, '619 College Street', 'Trinity-Bellwoods'
     "$", 0, "Crudy Burger", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/RUDY/data=!4m2!3m1!1s0x882b37e474f8f07d:0xecc736b83a6ac37e',
     NULL, 'curated');

-- Snowday Bingsu & Dessert Cafe
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Snowday Bingsu & Dessert Cafe',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     43.66397, -79.37987, "449 Church St", 'Church-Wellesley',
     "$", 0, "Coffee Bingsu", TODO_DISH_IMAGE, TODO_RATING,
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
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('North of Brooklyn Pizzeria',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.66442, -79.38026, '469 Church Street', 'Church-Wellesley'
     "$$", 0, "NY Cheese Pizza", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/North+of+Brooklyn+Pizzeria/data=!4m2!3m1!1s0x882b34b34aaea229:0xccd4ec7a69aee207',
     NULL, 'curated');

-- Mico Italian Sandwiches
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Mico Italian Sandwiches',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64687, -79.40488, "679 Queen St W", 'West Queen West',
     "$$", 0, "Prosciutto and Focaccia Sandwich", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Mico+Italian+Sandwiches/data=!4m2!3m1!1s0x882b350028b33385:0x915a0cd2ca983182',
     NULL, 'curated');


-- Mini Bar
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   (outside the map: 1118 Queen Street East, South Riverdale)
--   43.64716, -79.39602, 'Spadina Avenue', 'Fashion District',
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Mini Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bakery/Cafe'),
     43.64716, -79.39602, 'Spadina Avenue', 'Fashion District',
     "$", 0, "Bulgogi Kimchi Sandwich", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Mini+Bar/data=!4m2!3m1!1s0x882b34dbbe1dfe3f:0x80028008d65913c1',
     NULL, 'curated');

-- Matcha Haus
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Matcha Haus',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65155, -79.40587, "324 Bathurst St", 'Alexandra Park',
     "$", 0, "Matcha Latte", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Matcha+Haus/data=!4m2!3m1!1s0x89d4cb00731f47e7:0xcc7671fc96bd8bd2',
     NULL, 'curated');

-- Kettlemans Bagel
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64179, -79.40156, '33 Bathurst Street', 'King West',
--   (outside the map: 847 Brown's Line, Alderwood)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kettlemans Bagel',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64179, -79.40156, '33 Bathurst Street', 'King West',
     "$", 0, "Everything Bagel with Cream Cheese", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Kettlemans+Bagel/data=!4m2!3m1!1s0x882b497dfc103a27:0x25491e9b65b26620',
     NULL, 'curated');

-- Dipped Donuts
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64910, -79.37174, '93 Front Street East', 'St. Lawrence',
--   43.65483, -79.40007, '161 Baldwin Street', 'Kensington Market',
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Dipped Donuts',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     43.65483, -79.40007, '161 Baldwin Street', 'Kensington Market',
     "$", 1, "Brown Butter Sea Salt Donut", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Dipped+Donuts/data=!4m2!3m1!1s0x882b3535742e94d3:0x983e2491c6699be4',
     NULL, 'curated');

-- 8Mile Detroit Style Pizza
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('8Mile Detroit Style Pizza',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.66848, -79.38682, "9 Charles St W", 'Bay-Cloverhill',
     "$$", 0, "Sweet Heat", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/8Mile+Detroit+Style+Pizza/data=!4m2!3m1!1s0x882b356a8692bcaf:0x5531b97279e538f4',
     NULL, 'curated');

-- Maki Mart
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.65485, -79.38735, '205 Dundas Street West', 'Downtown',
--   (outside the map: 2103 Yonge Street, Yonge & Eglinton)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Maki Mart',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.65485, -79.38735, '205 Dundas Street West', 'Downtown',
     "$$", 1, "Unagi Roll", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Maki+Mart/data=!4m2!3m1!1s0x882b357e28ee03ab:0x491f022574a57c2c',
     NULL, 'curated');

-- Oroshi Fish Co.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Oroshi Fish Co.',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.65359, -79.42739, "962 College St", 'Dufferin Grove',
     "$$$", 0, "Tuna Taku Maki", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Oroshi+Fish+Co./data=!4m2!3m1!1s0x882b3501a42674e1:0xcbffb394aee8c46d',
     NULL, 'curated');

-- The lobby bar at Ace Hotel Toronto
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('The lobby bar at Ace Hotel Toronto',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.64671, -79.39805, "51 Camden St", 'Queen West',
     "$", 0, "Earl Grey Soda", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/The+lobby+bar+at+Ace+Hotel+Toronto/data=!4m2!3m1!1s0x882b3568f3e56dc3:0x1dff196af76194df',
     NULL, 'curated');

-- Forget Me Not Coffee
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Forget Me Not Coffee',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.64577, -79.40081, "506 Adelaide St W", 'King West',
     "$", 0, "Banana Bread Matcha", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Forget+Me+Not+Coffee/data=!4m2!3m1!1s0x882b34de70b46d67:0x3186f19a498ca8ab',
     NULL, 'curated');

-- Soul Made Cafe (DT)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Soul Made Cafe (DT)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65639, -79.39901, "385 Spadina Ave", 'Chinatown',
     "$", 0, "Jasmine Tea Basque Cheesecake", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Soul+Made+Cafe+(DT)/data=!4m2!3m1!1s0x882b35e585d0fb9b:0xaf247d3a4142de9b',
     NULL, 'curated');

-- GOCHU LIBRE KANTINA
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('GOCHU LIBRE KANTINA',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.66263, -79.42213, "815 Bloor St W", 'Koreatown',
     "$$$", 0, "Ramen Cup", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/GOCHU+LIBRE+KANTINA/data=!4m2!3m1!1s0x882b35cdf118e5a9:0xe851f0c280a964fa',
     NULL, 'curated');


-- Grandma loves you
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64202, -79.41136, 'King Street West', 'West Queen West',
--   (outside the map: St. Clair Avenue West, Summerhill)
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Grandma loves you',
     (SELECT cuisine_id FROM cuisines WHERE name = "Sandwich"),
     43.64202, -79.41136, 'King Street West', 'West Queen West',
     "$$", 0, "Chef's Choice Sandwich", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Grandma+loves+you/data=!4m2!3m1!1s0x882b3589e3aacd11:0xe12e1bf59d08744d',
     NULL, 'curated');

-- Blu shaak coffee
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Blu shaak coffee',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66748, -79.38579, "684 Yonge St", 'Church-Wellesley',
     "$", 1, "Early Grey Vanilla Tea Latte", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Blu+shaak+coffee/data=!4m2!3m1!1s0x882b354c18792a97:0x612cac2d64128151',
     NULL, 'curated');

-- Marugame Udon
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Marugame Udon',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.66260, -79.38378, "484 Yonge St", 'Church-Wellesley',
     "$$", 0, "Chicekn Katsu Curry Udon", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Marugame+Udon/data=!4m2!3m1!1s0x882b3570bf2f8427:0xf9de31299167811d',
     NULL, 'curated');

-- MADE RITE COFFEE
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('MADE RITE COFFEE',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65295, -79.40409, "68 Wales Ave", 'Kensington Market',
     "$", 0, "Cortado", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/MADE+RITE+COFFEE/data=!4m2!3m1!1s0x882b357c774761e9:0xeeccc8641cfaba7a',
     NULL, 'curated');

-- Bodega Burgers - Downtown Yonge St.
-- Cuisine 'Burgers' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bodega Burgers - Downtown Yonge St.',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Burgers'),
     43.65733, -79.38095, "335 Yonge St", 'Downtown',
     "$", 1, "Double Smash Burger", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Bodega+Burgers+-+Downtown+Yonge+St./data=!4m2!3m1!1s0x882b352153322765:0x34909f452676a2e7',
     NULL, 'curated');

-- BOBO Bento Box
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('BOBO Bento Box',
     (SELECT cuisine_id FROM cuisines WHERE name = "Chinese"),
     43.63985, -79.39739, "98 Fort York Blvd", 'Harbourfront-CityPlace',
     "$$", 0, "Chicken Spice Bag", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/BOBO+Bento+Box/data=!4m2!3m1!1s0x882b3514a38d1ec5:0xa6c02c21ed636085',
     NULL, 'curated');

-- Michael Collins Irish Pub
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Michael Collins Irish Pub',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     43.66187, -79.42735, "926 Bloor St W", 'Dovercourt',
     "$$", 0, "Spice Bag", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Michael+Collins+Irish+Pub/data=!4m2!3m1!1s0x882b35dc67a7416f:0x131a7ca81788bc1',
     NULL, 'curated');

-- Good Behaviour Ice Cream and Sub Sandwiches
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Good Behaviour Ice Cream and Sub Sandwiches',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64942, -79.39205, "335 Queen St W", 'Queen West',
     "$", 1, "Matcha Oreo Ice Cream", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Good+Behaviour+Ice+Cream+and+Sub+Sandwiches/data=!4m2!3m1!1s0x89d4cd5903f9b3fb:0xb3c33cd2c7988e7f',
     NULL, 'curated');

-- 大柠制茶Sense Maker(DT)
-- Cuisine 'Boba' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('大柠制茶Sense Maker(DT)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Boba'),
     43.66630, -79.38489, "595 Yonge St #2", 'Church-Wellesley',
     "$", 1, "Sticky Rice Scented Lemon Tea", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/%E5%A4%A7%E6%9F%A0%E5%88%B6%E8%8C%B6Sense+Maker(DT)/data=!4m2!3m1!1s0x882b352db337c09f:0x1199532efc0b4cc0',
     NULL, 'curated');
-- Bakerrae - Modern Filipino Bakery
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bakerrae - Modern Filipino Bakery',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, "326 Broadview Ave", TODO_NEIGHBOURHOOD,
     "$", 0, "Calamansi Espresso Tonic", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Bakerrae+-+Modern+Filipino+Bakery/data=!4m2!3m1!1s0x89d4cb00755e82a3:0x7265c6c01758ee93',
     NULL, 'curated');

-- Trinacria Espresso Italiano
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Trinacria Espresso Italiano',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     TODO_LATITUDE, TODO_LONGITUDE, "374 Danforth Ave", TODO_NEIGHBOURHOOD,
     "$", 0, "Canolli", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Trinacria+Espresso+Italiano/data=!4m2!3m1!1s0x89d4cd7fe31491bf:0x4b0e7b5726f96dd0',
     NULL, 'curated');

-- Rose's Viet Subs
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ("Rose's Viet Subs",
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.65285, -79.39754, "493A Dundas St W", 'Chinatown',
     "$", 0, "Char Siu Banh Mi", TODO_DISH_IMAGE, TODO_RATING,
     "https://www.google.com/maps/place/Rose's+Viet+Subs/data=!4m2!3m1!1s0x882b35000148c5b1:0x2264cd674911d1dc",
     NULL, 'curated');

-- Hanoi Bites
-- Cuisine 'Vietnamese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Hanoi Bites',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Vietnamese'),
     43.64673, -79.39923, "50 Brant St K5", 'Queen West',
     "$", 0, "sizzler Duo Banh Mi", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Hanoi+Bites/data=!4m2!3m1!1s0x882b35a2626fb9d3:0x6578aa5e92ec5d31',
     NULL, 'curated');

-- Tantxo Steak Bar
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Tantxo Steak Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = "Other"),
     43.64673, -79.39923, "Waterworks Food Hall, 50 Brant St", 'Queen West',
     "$$", 0, "Steak Frites", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Tantxo+Steak+Bar/data=!4m2!3m1!1s0x882b35fea1ecef69:0x9f11e555eaf8887b',
     NULL, 'curated');

-- Onigiri Co.
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Onigiri Co.',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65037, -79.38051, "Bay Adelaide Centre East Tower 333 Bay St Uni C06", 'Financial District',
     "$", 0, "Spam Musubi Onigiri", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Onigiri+Co./data=!4m2!3m1!1s0x89d4cbfca76374a1:0x645a0cfb90ea7d59',
     NULL, 'curated');

-- Takoyaki6ix
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Takoyaki6ix',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65499, -79.40017, "160 Baldwin St #5", 'Kensington Market',
     "$", 0, "Takoyaki", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Takoyaki6ix/data=!4m2!3m1!1s0x882b355501a47509:0x3a509cbaef41302c',
     NULL, 'curated');

-- Arisu Korean BBQ & Sushi
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Arisu Korean BBQ & Sushi',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.66495, -79.41260, "584 Bloor St W", 'Koreatown',
     "$$", 0, "Marinated Briskey Short Rib", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Arisu+Korean+BBQ+%26+Sushi/data=!4m2!3m1!1s0x882b3492404f7b03:0x57924c2d0520ac5f',
     NULL, 'curated');

-- APO FOOD
-- Matched to OpenStreetMap 'APO Filipino Cuisine': check it is the right place.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('APO FOOD',
     (SELECT cuisine_id FROM cuisines WHERE name = "Other"),
     43.67115, -79.37494, '29 Howard Street', 'Downtown',
     "$$", 0, TODO_DISH, TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/APO+FOOD/data=!4m2!3m1!1s0x882b2f8457ecc915:0x3f3f89318bee6bab',
     NULL, 'curated');

-- Adega Restaurante
-- Matched to OpenStreetMap 'Adega'.
-- Location from the cached OpenStreetMap results.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Adega Restaurante',
     (SELECT cuisine_id FROM cuisines WHERE name = "Other"),
     43.65739, -79.38327, '33 Elm Street', 'Downtown',
     "$$", 0, "Seafood Saffron Risotto", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Adega+Restaurante/data=!4m2!3m1!1s0x882b34ca5faee159:0x9767364296f32ad0',
     NULL, 'curated');

-- Aisle 3 Bar
-- Cuisine 'Bar' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Aisle 3 Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Bar'),
     TODO_LATITUDE, TODO_LONGITUDE, "2535 Dundas St W", TODO_NEIGHBOURHOOD,
     "$$", 0, "Hamachi Ceviche", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Aisle+3+Bar/data=!4m2!3m1!1s0x882b359719740533:0x959b735db740b6a2',
     NULL, 'curated');

-- Pennies
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.64328, -79.41211, '127 Strachan Avenue', 'West Queen West',
--   43.65496, -79.41685, '667 College Street', 'Little Italy',
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Pennies',
     (SELECT cuisine_id FROM cuisines WHERE name = TODO_CUISINE),
     43.65496, -79.41685, '667 College Street', 'Little Italy',
     "$$", 0, "Elote Tater Tots", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Pennies/data=!4m2!3m1!1s0x882b350074ab1aef:0x1d70181b7568964',
     NULL, 'curated');

-- Cong Caphe (Downtown Toronto)
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Cong Caphe (Downtown Toronto)',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65770, -79.38196, "3 Elm St", 'Downtown',
     "$", 1, "Brown Phin Coffee", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Cong+Caphe+(Downtown+Toronto)/data=!4m2!3m1!1s0x882b356ae1ab8cf9:0x41a8a3d74a6530e',
     NULL, 'curated');

-- Tibet Café and Bar
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Tibet Café and Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.65390, -79.40010, "51 Kensington Ave", "Kensington",
     "$", 0, "Chicken Momo", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Tibet+Caf%C3%A9+and+Bar/data=!4m2!3m1!1s0x882b34c24da14117:0x97fdb71828e10b25',
     NULL, 'curated');

-- Pedaal Coffee + Bikes
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Pedaal Coffee + Bikes',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66213, -79.40613, "168 Brunswick Ave", 'Harbord Village',
     "$", 0, "Cinnamon Knot", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Pedaal+Coffee+%2B+Bikes/data=!4m2!3m1!1s0x882b357d0e18d5c5:0xfb14d319416ee956',
     NULL, 'curated');

-- Nice Slice - Hot Pizza, Cold Drinks
-- Cuisine 'Pizza' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Nice Slice - Hot Pizza, Cold Drinks',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Pizza'),
     43.66189, -79.40728, "196 Borden St", 'Harbord Village',
     "$", 0, "Sausage + Long Hots", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Nice+Slice+-+Hot+Pizza,+Cold+Drinks/data=!4m2!3m1!1s0x882b35ff0aee063d:0x5f6460572b2f70c',
     NULL, 'curated');

-- BEAR Steak Sandwiches
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('BEAR Steak Sandwiches',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.64309, -79.39495, "Wellington Market, 486 Front St W", 'Fort York-Liberty Village',
     "$$", 1, "Original Steak Sandwich", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/BEAR+Steak+Sandwiches/data=!4m2!3m1!1s0x882b350ddc183c83:0x44117f5d5dce9191',
     NULL, 'curated');

-- Casa Morales
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Casa Morales',
     (SELECT cuisine_id FROM cuisines WHERE name = "Mexican"),
     43.65276, -79.40164, "152 Augusta Ave", 'Kensington Market',
     "$$", 0, "Chilaquiles Verdes", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Casa+Morales/data=!4m2!3m1!1s0x882b35001a9e35a9:0xb26b3c416f36ea2d',
     NULL, 'curated');

-- La Salumeria
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('La Salumeria',
     (SELECT cuisine_id FROM cuisines WHERE name = "Sandwich"),
     TODO_LATITUDE, TODO_LONGITUDE, "2021 Yonge St", TODO_NEIGHBOURHOOD,
     "$", 0, "House Special", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/La+Salumeria/data=!4m2!3m1!1s0x882b333934582933:0xb56a81d36397070a',
     NULL, 'curated');

-- Marq's Chicago Beef
-- Cuisine 'Sandwich' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Marq''s Chicago Beef',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Sandwich'),
     43.65210, -79.40506, "707 Dundas St W", 'Kensington Market',
     "$", 0, "Italian Beef Sandwich", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Marq''s+Chicago+Beef/data=!4m2!3m1!1s0x882b355b19478211:0xf77efce7dd7b546',
     NULL, 'curated');


-- Brown Donkatsu - DOWNTOWN
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   43.65561, -79.38486, '138 Dundas Street West', 'Downtown',
--   43.66574, -79.40772, '487 Bloor Street West', 'Harbord Village',
-- Cuisine 'Japanese' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Brown Donkatsu - DOWNTOWN',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Japanese'),
     43.65561, -79.38486, '138 Dundas Street West', 'Downtown',
     "$$", 1, "Rose Garlic Katsu", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Brown+Donkatsu+-+DOWNTOWN/data=!4m2!3m1!1s0x882b351d3329983d:0xfe4e14bb90a3e3c6',
     NULL, 'curated');

-- Chungneon Cupbap 청년컵밥
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Chungneon Cupbap 청년컵밥',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.65566, -79.39943, "398 Spadina Ave. #2", 'Kensington Market',
     "$", 0, "Rose Chicken Tteokbokki", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Chungneon+Cupbap+%EC%B2%AD%EB%85%84%EC%BB%B5%EB%B0%A5/data=!4m2!3m1!1s0x882b35d52870209f:0x50b2dc2504dc29a9',
     NULL, 'curated');

-- Susie's Rise & Dine
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ("Susie's Rise & Dine",
     (SELECT cuisine_id FROM cuisines WHERE name = "Other"),
     43.65552, -79.41155, "539 College St", 'Trinity-Bellwoods',
     "$$", 0, "Lemon Pancakes", TODO_DISH_IMAGE, TODO_RATING,
     "https://www.google.com/maps/place/Susie's+Rise+%26+Dine/data=!4m2!3m1!1s0x882b35b21ae2c47d:0x8cd687128fa22a1d",
     NULL, 'curated');

-- Sinjeon Topokki - Church
-- Cuisine 'Korean' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Sinjeon Topokki - Church',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Korean'),
     43.65780, -79.37900, "337 Church St", 'Garden District',
     "$", 1, "Carbonara Tteokbokki", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Sinjeon+Topokki+-+Church/data=!4m2!3m1!1s0x89d4cb48bc39076d:0xdfaf0f267832f72a',
     NULL, 'curated');

-- 'ONO Poké Bar
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   (outside the map: Annie Craig Drive, Humber Bay Shores)
--   43.63917, -79.41581, 'Lynn Williams Street', 'Fort York-Liberty Village',
-- Cuisine 'Fish (Raw)' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('''ONO Poké Bar',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Fish (Raw)'),
     43.63917, -79.41581, 'Lynn Williams Street', 'Fort York-Liberty Village',
     "$", 0, "Spicy Tuna Bowl", TODO_DISH_IMAGE, TODO_RATING,
     "https://maps.app.goo.gl/SJvTx1cxrqjWUELs6",
     NULL, 'curated');

-- Taqueria el pastorcito
-- Several branches: pick the one you saved and copy its latitude, longitude, address, neighbourhood.
--   (outside the map: 988 Danforth Avenue, The Pocket)
--   (outside the map: 1160 Bloor Street West, Wallace Emerson)
--   43.65533, -79.41880, '718 College Street', 'Little Italy',
-- Cuisine 'Mexican' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Taqueria el pastorcito',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Mexican'),
     43.66446, -79.38463, "554 Yonge St", 'Church-Wellesley',
     "$", 0, "Pastor Tacos", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Taqueria+el+pastorcito/data=!4m2!3m1!1s0x882b3500065af5b7:0x984d8686e6087926',
     NULL, 'curated');

-- Bake Code Croissanterie
-- Cuisine 'Cafe/Bakery' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Bake Code Croissanterie',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Cafe/Bakery'),
     43.66623, -79.38527, "626 Yonge St", 'Church-Wellesley',
     "$", 1, "Vietnamese Coffee Croissant", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Bake+Code+Croissanterie/data=!4m2!3m1!1s0x882b359814fce2b3:0x6a520bf762aaf235',
     NULL, 'curated');

-- Kream Dessert
-- Cuisine 'Dessert' is a guess from the name.
INSERT INTO locations
    (name, cuisine_id, latitude, longitude, address, neighbourhood,
     price_level, visited, signature_dish, dish_image, rating, maps_url, notes, source)
VALUES
    ('Kream Dessert',
     (SELECT cuisine_id FROM cuisines WHERE name = 'Dessert'),
     43.66374, -79.38424, "526 Yonge St", 'Church-Wellesley',
     "$", 0, "Tiramisu Kream Bomb", TODO_DISH_IMAGE, TODO_RATING,
     'https://www.google.com/maps/place/Kream+Dessert/data=!4m2!3m1!1s0x882b35537ce42401:0x6474b516f2935a65',
     NULL, 'curated');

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
