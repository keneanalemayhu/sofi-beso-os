-- 015_paper_orders.sql
-- Orders typed in afterwards from paper tickets (when the WiFi or the
-- system was down) are marked, so reports can tell them from orders
-- placed live on the POS.

BEGIN;

ALTER TABLE orders
    ADD COLUMN IF NOT EXISTS source VARCHAR(10) NOT NULL DEFAULT 'pos';

ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_source_check;
ALTER TABLE orders
    ADD CONSTRAINT orders_source_check CHECK (source IN ('pos', 'paper'));

COMMIT;
