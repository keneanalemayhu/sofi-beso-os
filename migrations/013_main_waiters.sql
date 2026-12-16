-- 013_main_waiters.sql
-- Main's waiters are now ቢሩክ, ጀማል, አብረሃም, ኤልሳ and ሜሮን.
--
-- The old waiters are deactivated, not deleted: their orders, wages and
-- settlements still reference them. Inactive staff drop off the POS.
--
-- Safe to re-run.

BEGIN;

UPDATE waiters
SET is_active = FALSE
WHERE role = 'waiter'
  AND branch_id = (SELECT id FROM branches WHERE slug = 'main')
  AND name NOT IN ('ቢሩክ', 'ጀማል', 'አብረሃም', 'ኤልሳ', 'ሜሮን');

INSERT INTO waiters (name, role, branch_id)
SELECT n, 'waiter', (SELECT id FROM branches WHERE slug = 'main')
FROM unnest(ARRAY['ቢሩክ', 'ጀማል', 'አብረሃም', 'ኤልሳ', 'ሜሮን']) AS n
ON CONFLICT (branch_id, name) DO UPDATE
SET is_active = TRUE, role = 'waiter';

COMMIT;
