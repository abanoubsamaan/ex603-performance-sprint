-- Bonus Report C: "Your Recent Listening"
--
-- Before: the Report A index (user_id, played_at) already served this query well:
-- Index Scan Backward using idx_plays_user_played, Index Cond: (user_id = 1), no Sort node,
-- because the index is already ordered by played_at inside each user.
-- But it still visited the table for every row to get track_id (53 plays pages for 50 rows).
--
-- Fix: the query only needs user_id, played_at and track_id from plays.
-- Replace the Report A index with a covering version that also carries track_id.
-- user_id (WHERE) and played_at (ORDER BY) stay as keys; track_id is only read, so it goes in INCLUDE.
-- Replacing instead of adding keeps the indexes from overlapping.
DROP INDEX idx_plays_user_played;
CREATE INDEX idx_plays_user_played_covering
    ON plays (user_id, played_at) INCLUDE (track_id);
VACUUM ANALYZE plays;

-- The query itself did not need to change:
SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
ORDER  BY p.played_at DESC
LIMIT  50;

-- Result: Index Scan Backward -> Index Only Scan Backward, Heap Fetches: 0
--         plays pages 53 -> 4
--         Execution Time 0.263 ms -> 0.117 ms
-- Side effect: Report A also became an Index Only Scan (20.8 ms -> 8.6 ms), see report_a/after_plan.txt
