-- Every index I am keeping on plays (besides the primary key plays_pkey),
-- with one line of reasoning each. The two do not overlap: they start with different columns.

-- Reports A and C: user_id (equality) first, then played_at (range in A, ORDER BY DESC in C);
-- track_id is INCLUDEd so both queries are index-only scans and never visit the table.
CREATE INDEX IF NOT EXISTS idx_plays_user_played_covering
    ON plays (user_id, played_at) INCLUDE (track_id);

-- Report B: replaces the starting idx_plays_played_at. played_at is the key for the month range;
-- user_id and play_duration_seconds are INCLUDEd so the query is an index-only scan (no table visits).
CREATE INDEX IF NOT EXISTS idx_plays_played_at_covering
    ON plays (played_at) INCLUDE (user_id, play_duration_seconds);
