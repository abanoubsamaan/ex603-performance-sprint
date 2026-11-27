-- Report C: Your Recent Listening
-- Problem: the Report A index already worked here (no Sort needed), but it still
-- opened the table for every row to get track_id.
-- Fix: replace the Report A index with one that also holds track_id (INCLUDE),
-- so one index covers both A and C.

DROP INDEX IF EXISTS idx_plays_user_played;
CREATE INDEX IF NOT EXISTS idx_plays_user_played_covering
    ON plays (user_id, played_at) INCLUDE (track_id);
VACUUM ANALYZE plays;

-- The query did not change:
SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
ORDER  BY p.played_at DESC
LIMIT  50;

-- Before: Index Scan Backward, 0.263 ms
-- After: Index Only Scan Backward, 0.117 ms
