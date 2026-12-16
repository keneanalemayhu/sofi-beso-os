-- 014_main_menu_v2.sql
-- Main's menu in eight categories, and Imperial's menu removed for now.
--
-- 012 split Main's menu into fifteen sub-heading categories, because Imperial
-- owned the section names. Imperial has no tablet and no orders on this
-- server, and the admin, which has no branch filter, showed both menus mixed
-- together. So Imperial's offering is cleared (the branch itself stays; 008
-- has its menu if it comes back) and Main takes the eight section names.
--
-- Main's existing catalog rows are moved, not recreated: they keep their ids,
-- so orders already placed (and their totals) are untouched. Only the three
-- new items get new rows.
--
-- Safe to re-run.

BEGIN;

-- ============================================================
-- 0. CLEAR IMPERIAL'S OFFERING
-- ============================================================
DELETE FROM branch_menu_items
WHERE branch_id = (SELECT id FROM branches WHERE slug = 'imperial');

-- Catalog rows no branch offers now and no order references: Imperial's
-- whole menu. Done first so Main's rows can take the same names.
DELETE FROM menu_items m
WHERE NOT EXISTS (SELECT 1 FROM branch_menu_items b WHERE b.menu_item_id = m.id)
  AND NOT EXISTS (SELECT 1 FROM order_items oi WHERE oi.menu_item_id = m.id);

-- ============================================================
-- 1. CATEGORIES
-- ============================================================
INSERT INTO categories (name) VALUES
    ('የፍስክ ቁርስና ምሳ'),
    ('የጾም ቁርስና ምሳ'),
    ('በትዕዛዝ የሚጨመሩ'),
    ('የበሶ ምርጫዎች'),
    ('የተልባ ምርጫዎች'),
    ('የአብሽ ምርጫዎች'),
    ('ትኩስ መጠጦች'),
    ('ቀዝቃዛ መጠጦች')
ON CONFLICT (name) DO NOTHING;

-- Rows left in those categories that only order history needs (none today)
-- move to a category of their own, so they can't block Main's names. The
-- admin lists only categories with sellable items, so it stays hidden.
INSERT INTO categories (name)
SELECT 'የቆዩ ምግቦች'
WHERE EXISTS (
    SELECT 1 FROM menu_items m
    JOIN categories c ON c.id = m.category_id
    WHERE c.name IN ('የፍስክ ቁርስና ምሳ', 'የጾም ቁርስና ምሳ', 'በትዕዛዝ የሚጨመሩ',
                     'የበሶ ምርጫዎች', 'የተልባ ምርጫዎች', 'የአብሽ ምርጫዎች',
                     'ትኩስ መጠጦች', 'ቀዝቃዛ መጠጦች')
      AND NOT EXISTS (SELECT 1 FROM branch_menu_items b WHERE b.menu_item_id = m.id)
)
ON CONFLICT (name) DO NOTHING;

UPDATE menu_items m
SET category_id = (SELECT id FROM categories WHERE name = 'የቆዩ ምግቦች'),
    archived_at = COALESCE(m.archived_at, NOW())
FROM categories c
WHERE c.id = m.category_id
  AND c.name IN ('የፍስክ ቁርስና ምሳ', 'የጾም ቁርስና ምሳ', 'በትዕዛዝ የሚጨመሩ',
                 'የበሶ ምርጫዎች', 'የተልባ ምርጫዎች', 'የአብሽ ምርጫዎች',
                 'ትኩስ መጠጦች', 'ቀዝቃዛ መጠጦች')
  AND NOT EXISTS (SELECT 1 FROM branch_menu_items b WHERE b.menu_item_id = m.id);

-- ============================================================
-- 2. THE MENU
-- ============================================================
CREATE TEMP TABLE main_menu (cat TEXT, item TEXT, price NUMERIC(10,2))
ON COMMIT DROP;

INSERT INTO main_menu (cat, item, price) VALUES
-- የፍስክ ቁርስና ምሳ
('የፍስክ ቁርስና ምሳ', 'እንቁላል ሳንደዊች', 150),
('የፍስክ ቁርስና ምሳ', 'እንቁላል ፍርፍር', 230),
('የፍስክ ቁርስና ምሳ', 'እንቁላል በሥጋ', 250),
('የፍስክ ቁርስና ምሳ', 'እንቁላል ስልስ', 250),
('የፍስክ ቁርስና ምሳ', 'ፊታ', 270),
('የፍስክ ቁርስና ምሳ', 'ጨጨብሳ ስፔሻል', 270),
('የፍስክ ቁርስና ምሳ', 'ቅንጬ በቅቤ', 250),
('የፍስክ ቁርስና ምሳ', 'ዱለት መደበኛ', 300),
('የፍስክ ቁርስና ምሳ', 'ዱለት ስፔሻል', 350),
('የፍስክ ቁርስና ምሳ', 'ፋል', 200),
('የፍስክ ቁርስና ምሳ', 'ፋል ስፔሻል', 280),
('የፍስክ ቁርስና ምሳ', 'ሥጋ ፍርፍር', 280),
('የፍስክ ቁርስና ምሳ', 'ሥጋ ፍርፍር ሙሉ', 330),
('የፍስክ ቁርስና ምሳ', 'ጥብስ ፍርፍር', 300),
('የፍስክ ቁርስና ምሳ', 'ጥብስ ፍርፍር ሙሉ', 350),
('የፍስክ ቁርስና ምሳ', 'ጥብስ የበሬ', 400),
('የፍስክ ቁርስና ምሳ', 'ጥብስ የበግ', 450),
('የፍስክ ቁርስና ምሳ', 'ቅቅል', 500),
('የፍስክ ቁርስና ምሳ', 'ቀይ ወጥ', 350),
('የፍስክ ቁርስና ምሳ', 'ምንቼት', 330),
('የፍስክ ቁርስና ምሳ', 'ቦዘና', 300),
('የፍስክ ቁርስና ምሳ', 'ድንች በሥጋ', 300),
('የፍስክ ቁርስና ምሳ', 'ምስር በሥጋ', 300),
('የፍስክ ቁርስና ምሳ', 'ጎመን በሥጋ', 350),
('የፍስክ ቁርስና ምሳ', 'ሩዝ በሥጋ', 280),
('የፍስክ ቁርስና ምሳ', 'ፓስታ በሥጋ', 280),
('የፍስክ ቁርስና ምሳ', 'ማካሮኒ በሥጋ', 280),

-- የጾም ቁርስና ምሳ
('የጾም ቁርስና ምሳ', 'ጨጨብሳ', 230),
('የጾም ቁርስና ምሳ', 'ቅንጬ', 200),
('የጾም ቁርስና ምሳ', 'ዳቦ ፍርፍር', 230),
('የጾም ቁርስና ምሳ', 'ፍርፍር', 230),
('የጾም ቁርስና ምሳ', 'ፍርፍር ሙሉ', 270),
('የጾም ቁርስና ምሳ', 'ተልባ ፍትፍት በበረዶ', 250),
('የጾም ቁርስና ምሳ', 'ሱፍ ፍትፍት በበረዶ', 250),
('የጾም ቁርስና ምሳ', 'ሽሮ ፍትፍት በበረዶ', 230),
('የጾም ቁርስና ምሳ', 'ሽሮ ፈሰስ', 230),
('የጾም ቁርስና ምሳ', 'ተጋቢኖ', 280),
('የጾም ቁርስና ምሳ', 'ምስር በቀይ/በልጫ', 230),
('የጾም ቁርስና ምሳ', 'ጎመን', 250),
('የጾም ቁርስና ምሳ', 'በየአይነት', 250),
('የጾም ቁርስና ምሳ', 'ግማሽ ግማሽ', 300),
('የጾም ቁርስና ምሳ', 'ግማሽ ግማሽ በሱፍ', 300),
('የጾም ቁርስና ምሳ', 'ፓስታ በሶስ', 230),
('የጾም ቁርስና ምሳ', 'ማካሮኒ በሶስ', 230),
('የጾም ቁርስና ምሳ', 'ፓስታ በአትክልት', 250),
('የጾም ቁርስና ምሳ', 'ማካሮኒ በአትክልት', 250),
('የጾም ቁርስና ምሳ', 'ሩዝ በአትክልት', 250),
('የጾም ቁርስና ምሳ', 'ቲማቲም ለብለብ', 230),
('የጾም ቁርስና ምሳ', 'ቲማቲም ቁርጥ', 230),

-- በትዕዛዝ የሚጨመሩ
('በትዕዛዝ የሚጨመሩ', 'እንጀራ ሙሉ', 50),
('በትዕዛዝ የሚጨመሩ', 'እንጀራ ግማሽ', 25),
('በትዕዛዝ የሚጨመሩ', 'ዳቦ', 15),
('በትዕዛዝ የሚጨመሩ', 'ማር', 50),
('በትዕዛዝ የሚጨመሩ', 'እርጎ', 50),
('በትዕዛዝ የሚጨመሩ', 'አይብ', 50),

-- የበሶ ምርጫዎች
('የበሶ ምርጫዎች', 'መደበኛ በሶ', 60),
('የበሶ ምርጫዎች', 'በሶ በተልባ', 70),
('የበሶ ምርጫዎች', 'በሶ በወተት', 80),
('የበሶ ምርጫዎች', 'በሶ በአብሽ', 80),
('የበሶ ምርጫዎች', 'በሶ በማር', 80),
('የበሶ ምርጫዎች', 'በሶ በተልባ በአብሽ', 100),
('የበሶ ምርጫዎች', 'በሶ በማር በወተት', 110),
('የበሶ ምርጫዎች', 'በሶ ልዩ (በወተት፣ በማር፣ በተልባ)', 130),
('የበሶ ምርጫዎች', 'በሶ ልዩ 2 (አብሽ፣ ተልባ፣ ማርና ወተት)', 160),

-- የተልባ ምርጫዎች
('የተልባ ምርጫዎች', 'ንጹሕ ተልባ', 100),
('የተልባ ምርጫዎች', 'ተልባ በወተት', 130),
('የተልባ ምርጫዎች', 'ተልባ በማር', 130),
('የተልባ ምርጫዎች', 'ተልባ ልዩ (በማር እና በወተት)', 160),
('የተልባ ምርጫዎች', 'ተልባ በአብሽ', 130),

-- የአብሽ ምርጫዎች
('የአብሽ ምርጫዎች', 'ንጹሕ አብሽ ብቻ', 100),
('የአብሽ ምርጫዎች', 'አብሽ በተልባ', 130),
('የአብሽ ምርጫዎች', 'አብሽ በማር', 130),
('የአብሽ ምርጫዎች', 'አብሽ ልዩ (በማር፣ በወተት)', 150),

-- ትኩስ መጠጦች
('ትኩስ መጠጦች', 'ቡና የጀበና', 40),
('ትኩስ መጠጦች', 'ሻይ', 25),
('ትኩስ መጠጦች', 'ሻይ አስፕሪስ', 30),
('ትኩስ መጠጦች', 'ለዉዝ ሻይ', 70),
('ትኩስ መጠጦች', 'ወተት', 70),
('ትኩስ መጠጦች', 'ቀሽር', 30),

-- ቀዝቃዛ መጠጦች
('ቀዝቃዛ መጠጦች', 'ውሃ (ግማሽ ሊትር)', 30),
('ቀዝቃዛ መጠጦች', 'ውሃ (1 ሊትር)', 50),
('ቀዝቃዛ መጠጦች', 'ውሃ (2 ሊትር)', 60),
('ቀዝቃዛ መጠጦች', 'የለስላሳ መጠጦች', 50),
('ቀዝቃዛ መጠጦች', 'አምቦ ውሃ', 50),
('ቀዝቃዛ መጠጦች', 'ንጉስ ማልት', 70);

-- Main's current rows, by name, move into their new category at the new
-- price. Same ids, so past orders keep pointing at them.
UPDATE menu_items m
SET category_id = c.id,
    price = mm.price,
    archived_at = NULL
FROM main_menu mm
JOIN categories c ON c.name = mm.cat
WHERE m.name = mm.item
  AND m.id = (
        SELECT b.menu_item_id
        FROM branch_menu_items b
        JOIN menu_items x ON x.id = b.menu_item_id
        WHERE b.branch_id = (SELECT id FROM branches WHERE slug = 'main')
          AND x.name = mm.item
        ORDER BY x.created_at
        LIMIT 1
      );

-- New items (and anything Main didn't already offer).
INSERT INTO menu_items (category_id, name, price)
SELECT c.id, mm.item, mm.price
FROM main_menu mm
JOIN categories c ON c.name = mm.cat
ON CONFLICT (category_id, name)
    DO UPDATE SET price = EXCLUDED.price, archived_at = NULL;

-- Main offers exactly this menu, at the catalog price.
DELETE FROM branch_menu_items b
WHERE b.branch_id = (SELECT id FROM branches WHERE slug = 'main')
  AND NOT EXISTS (
        SELECT 1
        FROM main_menu mm
        JOIN categories c ON c.name = mm.cat
        JOIN menu_items m ON m.category_id = c.id AND m.name = mm.item
        WHERE m.id = b.menu_item_id
      );

INSERT INTO branch_menu_items (branch_id, menu_item_id)
SELECT (SELECT id FROM branches WHERE slug = 'main'), m.id
FROM main_menu mm
JOIN categories c ON c.name = mm.cat
JOIN menu_items m ON m.category_id = c.id AND m.name = mm.item
ON CONFLICT (branch_id, menu_item_id)
    DO UPDATE SET price_override = NULL, is_active = TRUE;

UPDATE menu_items m
SET is_active = TRUE
FROM main_menu mm
JOIN categories c ON c.name = mm.cat
WHERE m.category_id = c.id AND m.name = mm.item;

-- ============================================================
-- 3. CLEAN UP
-- ============================================================
DELETE FROM menu_items m
WHERE NOT EXISTS (SELECT 1 FROM branch_menu_items b WHERE b.menu_item_id = m.id)
  AND NOT EXISTS (SELECT 1 FROM order_items oi WHERE oi.menu_item_id = m.id);

UPDATE menu_items m
SET archived_at = NOW()
WHERE m.archived_at IS NULL
  AND NOT EXISTS (SELECT 1 FROM branch_menu_items b WHERE b.menu_item_id = m.id);

DELETE FROM categories c
WHERE NOT EXISTS (SELECT 1 FROM menu_items m WHERE m.category_id = c.id);

COMMIT;
