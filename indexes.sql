-- Final index configuration for the Unit 7 dataset.
-- The primary-key indexes (including plays_pkey) already exist through the schema DDL.
-- No overlapping (redundant) indexes are retained. Both covering indexes
-- contain user_id and played_at, but their leading keys differ, and INCLUDE columns
-- are not search keys. They support different access patterns.

-- Reports A and C: user equality, date filtering / recent-first order, and track_id coverage.
CREATE INDEX IF NOT EXISTS idx_plays_by_user
    ON plays (user_id ASC, played_at DESC)
    INCLUDE (track_id);

-- Report B: one contiguous date-range search, with user and duration available in the index.
CREATE INDEX IF NOT EXISTS idx_plays_covering
    ON plays (played_at)
    INCLUDE (user_id, play_duration_seconds);

-- Remove only the known starting/experimental indexes superseded in this sprint.
-- Replaced by idx_plays_by_user, which also covers track_id.
DROP INDEX IF EXISTS public.idx_plays_user_played;
-- The DESC experiment showed no meaningful advantage for Report B.
DROP INDEX IF EXISTS public.idx_plays_covering2;
-- Replaced by idx_plays_covering, which also covers user_id and duration.
DROP INDEX IF EXISTS public.idx_plays_played_at;

-- Index-only scans also depend on PostgreSQL's visibility map.
-- VACUUM helps mark eligible heap pages as all-visible.
-- All three final plans reported zero heap fetches on plays.
