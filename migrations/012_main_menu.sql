-- 012_main_menu.sql
-- Replaces Main's menu with the new printed menu.
--
-- Category names are unique across branches and Imperial already owns this
-- menu's section names (የፍስክ ቁርስና ምሳ, የበሶ ምርጫዎች, ቀዝቃዛ መጠጦች…), so
-- Main's food is grouped by the menu's sub-headings and its drinks get short
-- names of their own. As in 008, Main shares no catalog rows with Imperial,
-- so the admin Items page always shows the price a branch actually charges.
--
-- The old menu's rows are deleted where no order references them and
-- archived where one does, so order history keeps its item names. The old
-- categories stay for the same reason.
--
-- Safe to re-run.

BEGIN;

-- ============================================================
-- 0. CLEAR MAIN'S CURRENT OFFERING
-- ============================================================
DELETE FROM branch_menu_items
WHERE branch_id = (SELECT id FROM branches WHERE slug = 'main');

-- ============================================================
-- 1. CATEGORIES
-- ============================================================
INSERT INTO categories (name) VALUES
    ('የእንቁላል ዓይነቶች'),
    ('መደበኛ የቁርስ ዓይነቶች'),
    ('የፍርፍር ዓይነቶች'),
    ('ጥብስና ሌሎች የሥጋ ምግቦች'),
    ('ከሥጋ የተጣመሩ ምግቦች'),
    ('የጾም ቁርስና ቀላል ምግቦች'),
    ('የሚያቀዘቅዙ ምግቦች'),
    ('ወጦችና የሽሮ ዓይነቶች'),
    ('ፓስታ፣ ሩዝ እና ሰላጣዎች'),
    ('ተጨማሪ በትዕዛዝ'),
    ('በሶ'),
    ('ተልባ'),
    ('አብሽ'),
    ('ትኩስ መጠጦች'),
    ('ለስላሳ መጠጦች')
ON CONFLICT (name) DO NOTHING;

-- ============================================================
-- 2. ITEMS AND OFFERING
-- ============================================================
CREATE TEMP TABLE main_menu (cat TEXT, item TEXT, price NUMERIC(10,2))
ON COMMIT DROP;

INSERT INTO main_menu (cat, item, price) VALUES
-- ሀ. የፍስክ ቁርስና ምሳ
('የእንቁላል ዓይነቶች', 'እንቁላል ሳንደዊች', 150),
('የእንቁላል ዓይነቶች', 'እንቁላል ፍርፍር',   230),
('የእንቁላል ዓይነቶች', 'እንቁላል በሥጋ',    250),
('የእንቁላል ዓይነቶች', 'እንቁላል ስልስ',    230),

('መደበኛ የቁርስ ዓይነቶች', 'ፊታ',          270),
('መደበኛ የቁርስ ዓይነቶች', 'ጨጨብሳ ስፔሻል',  270),
('መደበኛ የቁርስ ዓይነቶች', 'ቅንጬ በቅቤ',     250),
('መደበኛ የቁርስ ዓይነቶች', 'ዱለት መደበኛ',    300),
('መደበኛ የቁርስ ዓይነቶች', 'ዱለት ስፔሻል',    350),
('መደበኛ የቁርስ ዓይነቶች', 'ፋል',          200),
('መደበኛ የቁርስ ዓይነቶች', 'ፋል ስፔሻል',     280),

('የፍርፍር ዓይነቶች', 'ሥጋ ፍርፍር',      280),
('የፍርፍር ዓይነቶች', 'ሥጋ ፍርፍር ሙሉ',   330),
('የፍርፍር ዓይነቶች', 'ጥብስ ፍርፍር',     300),
('የፍርፍር ዓይነቶች', 'ጥብስ ፍርፍር ሙሉ',  350),

('ጥብስና ሌሎች የሥጋ ምግቦች', 'ጥብስ የበሬ', 400),
('ጥብስና ሌሎች የሥጋ ምግቦች', 'ጥብስ የበግ', 450),
('ጥብስና ሌሎች የሥጋ ምግቦች', 'ቅቅል',     500),
('ጥብስና ሌሎች የሥጋ ምግቦች', 'ቀይ ወጥ',   350),
('ጥብስና ሌሎች የሥጋ ምግቦች', 'ምንቼት',    330),
('ጥብስና ሌሎች የሥጋ ምግቦች', 'ቦዘና',     300),

('ከሥጋ የተጣመሩ ምግቦች', 'ድንች በሥጋ',    300),
('ከሥጋ የተጣመሩ ምግቦች', 'ምስር በሥጋ',    300),
('ከሥጋ የተጣመሩ ምግቦች', 'ጎመን በሥጋ',    350),
('ከሥጋ የተጣመሩ ምግቦች', 'ሩዝ በሥጋ',     280),
('ከሥጋ የተጣመሩ ምግቦች', 'ፓስታ በሥጋ',    280),
('ከሥጋ የተጣመሩ ምግቦች', 'ማካሮኒ በሥጋ',   280),

-- ለ. የጾም ቁርስና ምሳ
('የጾም ቁርስና ቀላል ምግቦች', 'ጨጨብሳ',        230),
('የጾም ቁርስና ቀላል ምግቦች', 'ቅንጬ',         200),
('የጾም ቁርስና ቀላል ምግቦች', 'ዳቦ ፍርፍር',     230),
('የጾም ቁርስና ቀላል ምግቦች', 'ፍርፍር',        200),
('የጾም ቁርስና ቀላል ምግቦች', 'መደበኛ ፍርፍር ሙሉ', 270),

('የሚያቀዘቅዙ ምግቦች', 'ተልባ ፍትፍት በበረዶ', 250),
('የሚያቀዘቅዙ ምግቦች', 'ሱፍ ፍትፍት በበረዶ',  250),
('የሚያቀዘቅዙ ምግቦች', 'ሽሮ ፍትፍት በበረዶ',  230),

('ወጦችና የሽሮ ዓይነቶች', 'ሽሮ ፈሰስ',       230),
('ወጦችና የሽሮ ዓይነቶች', 'ተጋቢኖ',         280),
('ወጦችና የሽሮ ዓይነቶች', 'ምስር በቀይ/በልጫ',  230),
('ወጦችና የሽሮ ዓይነቶች', 'ጎመን',          250),
('ወጦችና የሽሮ ዓይነቶች', 'በየአይነቱ',       280),
('ወጦችና የሽሮ ዓይነቶች', 'ግማሽ ግማሽ',      300),
('ወጦችና የሽሮ ዓይነቶች', 'ግማሽ ግማሽ በሱፍ',  300),

('ፓስታ፣ ሩዝ እና ሰላጣዎች', 'ፓስታ በሶስ',      230),
('ፓስታ፣ ሩዝ እና ሰላጣዎች', 'ማካሮኒ በሶስ',     230),
('ፓስታ፣ ሩዝ እና ሰላጣዎች', 'ፓስታ በአትክልት',   250),
('ፓስታ፣ ሩዝ እና ሰላጣዎች', 'ማካሮኒ በአትክልት',  250),
('ፓስታ፣ ሩዝ እና ሰላጣዎች', 'ሩዝ በአትክልት',    250),
('ፓስታ፣ ሩዝ እና ሰላጣዎች', 'ቲማቲም ለብለብ',    230),
('ፓስታ፣ ሩዝ እና ሰላጣዎች', 'ቲማቲም ቁርጥ',     230),

-- ሐ. በትዕዛዝ የሚጨመሩ
('ተጨማሪ በትዕዛዝ', 'እንጀራ ሙሉ',  50),
('ተጨማሪ በትዕዛዝ', 'እንጀራ ግማሽ', 25),
('ተጨማሪ በትዕዛዝ', 'ዳቦ',       15),
('ተጨማሪ በትዕዛዝ', 'ማር',       50),
('ተጨማሪ በትዕዛዝ', 'እርጎ',      50),
('ተጨማሪ በትዕዛዝ', 'አይብ',      50),

-- ባህላዊና የጤና መጠጦች
('በሶ', 'መደበኛ በሶ',                         60),
('በሶ', 'በሶ በተልባ',                         70),
('በሶ', 'በሶ በወተት',                         80),
('በሶ', 'በሶ በአብሽ',                         80),
('በሶ', 'በሶ በማር',                          80),
('በሶ', 'በሶ ልዩ (በወተት፣ በማር፣ በተልባ)',        130),
('በሶ', 'በሶ ልዩ 2 (አብሽ፣ ተልባ፣ ማርና ወተት)',     160),

('ተልባ', 'ንጹሕ ተልባ',                 100),
('ተልባ', 'ተልባ በወተት',                130),
('ተልባ', 'ተልባ በማር',                 130),
('ተልባ', 'ተልባ ልዩ (በማር እና በወተት)',     160),

('አብሽ', 'ንጹሕ አብሽ ብቻ',              100),
('አብሽ', 'አብሽ በተልባ',                130),
('አብሽ', 'አብሽ በማር',                 130),
('አብሽ', 'አብሽ ልዩ (በማር፣ በወተት)',       150),

-- 2. ትኩስ መጠጦች
('ትኩስ መጠጦች', 'ቡና የጀበና',  40),
('ትኩስ መጠጦች', 'ሻይ',       25),
('ትኩስ መጠጦች', 'ሻይ አስፕሪስ', 30),
('ትኩስ መጠጦች', 'ለዉዝ ሻይ',   70),
('ትኩስ መጠጦች', 'ወተት',      70),
('ትኩስ መጠጦች', 'ቀሽር',      30),

-- 3. ቀዝቃዛ መጠጦች
('ለስላሳ መጠጦች', 'ውሃ (ግማሽ ሊትር)', 30),
('ለስላሳ መጠጦች', 'ውሃ (1 ሊትር)',   50),
('ለስላሳ መጠጦች', 'ውሃ (2 ሊትር)',   60),
('ለስላሳ መጠጦች', 'የለስላሳ መጠጦች',   50),
('ለስላሳ መጠጦች', 'አምቦ ውሃ',       50),
('ለስላሳ መጠጦች', 'ንጉስ ማልት',      70);

-- Catalog rows at Main's prices. A re-run brings back a row an admin
-- archived and resets its price to the menu's.
INSERT INTO menu_items (category_id, name, price)
SELECT c.id, mm.item, mm.price
FROM main_menu mm
JOIN categories c ON c.name = mm.cat
ON CONFLICT (category_id, name)
    DO UPDATE SET price = EXCLUDED.price, archived_at = NULL;

INSERT INTO branch_menu_items (branch_id, menu_item_id)
SELECT (SELECT id FROM branches WHERE slug = 'main'), m.id
FROM main_menu mm
JOIN categories c ON c.name = mm.cat
JOIN menu_items m ON m.category_id = c.id AND m.name = mm.item
ON CONFLICT (branch_id, menu_item_id)
    DO UPDATE SET price_override = NULL, is_active = TRUE;

-- ============================================================
-- 3. CLEAN UP THE OLD MENU
-- ============================================================
-- Rows no branch offers any more and no order references.
DELETE FROM menu_items m
WHERE NOT EXISTS (
        SELECT 1 FROM branch_menu_items b WHERE b.menu_item_id = m.id
      )
  AND NOT EXISTS (
        SELECT 1 FROM order_items oi WHERE oi.menu_item_id = m.id
      );

-- The rest are in order history: archive them (see 009).
UPDATE menu_items m
SET archived_at = NOW()
WHERE m.archived_at IS NULL
  AND NOT EXISTS (
        SELECT 1 FROM branch_menu_items b WHERE b.menu_item_id = m.id
      );

-- Categories left with no items at all.
DELETE FROM categories c
WHERE NOT EXISTS (
    SELECT 1 FROM menu_items m WHERE m.category_id = c.id
);

COMMIT;
