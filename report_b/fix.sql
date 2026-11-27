-- Report B: Top Listeners This Month
-- Problem: DATE(p.played_at) wraps the column in a function, so the index on
-- played_at couldn't be used and plays was read with a Parallel Seq Scan.
-- Fix 1: compare played_at directly with a date range.
-- Fix 2: the index was used but the time barely changed, because it still had to
-- open almost every table page. A covering index fixed that.

-- Fix 1: the rewritten query
SELECT a.account_id, a.name,
       ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM   accounts a
JOIN   plays p ON p.user_id = a.account_id
WHERE  p.played_at >= '2025-12-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY a.account_id, a.name
ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT  20;

-- Fix 2: replace the starting index with a covering one
DROP INDEX IF EXISTS idx_plays_played_at;
CREATE INDEX IF NOT EXISTS idx_plays_played_at_covering
    ON plays (played_at) INCLUDE (user_id, play_duration_seconds);
VACUUM ANALYZE plays;

-- Before: Parallel Seq Scan, 120.4 ms
-- After fix 1: Bitmap Index Scan, 113.3 ms
-- After fix 2: Index Only Scan, 73.5 ms
