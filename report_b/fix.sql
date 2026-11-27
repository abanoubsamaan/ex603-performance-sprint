-- Report B: "Top Listeners This Month"
--
-- Problem: WHERE DATE(p.played_at) BETWEEN ... wraps the indexed column in a function,
-- so idx_plays_played_at could not be used (non-SARGable). The plan showed a
-- Parallel Seq Scan with Filter: date(played_at) ... and Rows Removed by Filter: 959,099 x 3.
-- The function also hid the column from the statistics: estimated 6,250 rows per worker,
-- actual 40,977.

-- Fix 1: SARGable rewrite. Compare the raw column against a half-open range.
-- (< '2026-01-01' keeps every timestamp on Dec 31, which <= '2025-12-31' would drop.)
SELECT a.account_id, a.name,
       ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM   accounts a
JOIN   plays p ON p.user_id = a.account_id
WHERE  p.played_at >= '2025-12-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY a.account_id, a.name
ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT  20;

-- Result of Fix 1: Parallel Seq Scan -> Bitmap Index Scan on idx_plays_played_at,
-- estimate now accurate (118,974 vs 122,930), but time only 120.4 ms -> 113.3 ms,
-- because December rows are spread over the whole table (Heap Blocks: exact=21,906).

-- Fix 2: covering index, so the query never visits the table.
-- played_at is the only key (it is the only column searched on);
-- user_id and play_duration_seconds are only read, so they go in INCLUDE.
-- It starts with played_at, so it replaces idx_plays_played_at instead of overlapping it.
DROP INDEX idx_plays_played_at;
CREATE INDEX idx_plays_played_at_covering
    ON plays (played_at) INCLUDE (user_id, play_duration_seconds);
VACUUM ANALYZE plays;

-- Result of Fix 2: Index Only Scan using idx_plays_played_at_covering, Heap Fetches: 0
--   Buffers: 23,588 pages before -> 989 pages after
--   plays scan node: 59.7 ms (per worker) -> 7.1 ms
--   Execution Time: 120.4 ms -> 73.5 ms
