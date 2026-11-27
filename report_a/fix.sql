-- Report A: Your Top Songs This Year
-- Problem: plays was read with a Parallel Seq Scan (about 3 million rows) to find
-- about 10,000 plays for user 1 in 2025.
-- Fix: index on user_id first (the = filter), then played_at (the date range).
-- Later, while doing Report C, I added track_id with INCLUDE so the query
-- doesn't have to open the table at all.

CREATE INDEX IF NOT EXISTS idx_plays_user_played_covering
    ON plays (user_id, played_at) INCLUDE (track_id);
VACUUM ANALYZE plays;

-- The query did not change:
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
  AND  p.played_at >= '2025-01-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY s.song_id, s.title
ORDER  BY play_count DESC, s.song_id ASC
LIMIT  20;

-- Before: Parallel Seq Scan, 79.9 ms
-- With (user_id, played_at): Bitmap Index Scan, 20.8 ms
-- With INCLUDE (track_id): Index Only Scan, 8.6 ms
