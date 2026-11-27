-- Report A: "Your Top Songs This Year"
--
-- Problem: plays is filtered by user_id = 1 (equality) and a 2025 range on played_at.
-- The only helpful-looking index was idx_plays_played_at, but 2025 is about half the
-- table, so the planner ignored it and ran a Parallel Seq Scan over all ~3 million rows
-- (Rows Removed by Filter: 996,729 per worker x 3) to keep about 10,000.
--
-- Fix: a composite index with the equality column first and the range column second,
-- so the database can jump straight to listener 1's plays and read only 2025.

CREATE INDEX idx_plays_user_played ON plays (user_id, played_at);
ANALYZE plays;

-- The query itself did not need to change:
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
  AND  p.played_at >= '2025-01-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY s.song_id, s.title
ORDER  BY play_count DESC, s.song_id ASC
LIMIT  20;

-- Result: Parallel Seq Scan -> Bitmap Index Scan on idx_plays_user_played
--         Execution Time 79.856 ms -> 20.819 ms
--         Buffers 21,984 pages (15,616 hit + 6,368 read) -> 10,070 pages

-- Step 2 (found while doing bonus Report C): the remaining cost was visiting the table
-- for track_id (Heap Blocks: exact=10,028). Replacing the index with a covering version
-- makes this an Index Only Scan with Heap Fetches: 0.
DROP INDEX idx_plays_user_played;
CREATE INDEX idx_plays_user_played_covering
    ON plays (user_id, played_at) INCLUDE (track_id);
VACUUM ANALYZE plays;

-- Result of step 2: Bitmap Heap Scan -> Index Only Scan using idx_plays_user_played_covering
--                   Buffers 10,070 -> 54 pages
--                   Execution Time 20.819 ms -> 8.626 ms (79.856 ms at the start)
