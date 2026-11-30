-- Report A: Your Top Songs This Year
-- Run indexes.sql first. The original SELECT is unchanged.
-- The shared (user_id, played_at DESC) INCLUDE (track_id) index
-- supports the user/date filter and provides track_id without heap fetches.
-- indexes.sql establishes the full final index configuration and removes superseded indexes.

CREATE INDEX IF NOT EXISTS idx_plays_by_user
    ON plays (user_id ASC, played_at DESC)
    INCLUDE (track_id);

SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
    AND p.played_at >= '2025-01-01'
    AND p.played_at < '2026-01-01'
GROUP BY s.song_id, s.title
ORDER BY play_count DESC, s.song_id ASC
LIMIT 20;
