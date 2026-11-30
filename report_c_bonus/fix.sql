-- Report C (bonus): Your Recent Listening
-- Run indexes.sql first. The original SELECT is unchanged.
-- Reuse idx_plays_by_user from report_a/fix.sql and indexes.sql:
-- (user_id ASC, played_at DESC) INCLUDE (track_id).
-- indexes.sql establishes the full final configuration and removes superseded indexes.
-- This index retrieves the latest 50 plays
-- in timestamp order, with track_id available for the songs join.

SELECT p.played_at, s.title
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
ORDER BY p.played_at DESC
LIMIT 50;
