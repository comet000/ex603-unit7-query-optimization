-- Report B: Top Listeners This Month
-- Run indexes.sql first. Use a half-open date range on played_at,
-- then aggregate, rank and limit before looking up account names.
-- Safe because plays.user_id is NOT NULL and the validated foreign keys
-- through listeners guarantee a matching, unique account for every play.
-- indexes.sql establishes the full final index configuration and removes superseded indexes.

CREATE INDEX IF NOT EXISTS idx_plays_covering
    ON plays (played_at)
    INCLUDE (user_id, play_duration_seconds);

WITH top_listeners AS (
    SELECT
        user_id,
        ROUND(SUM(play_duration_seconds) / 60.0, 1) AS minutes
    FROM plays
    WHERE played_at >= '2025-12-01'
      AND played_at < '2026-01-01'
    GROUP BY user_id
    ORDER BY minutes DESC NULLS LAST, user_id ASC
    LIMIT 20
)
SELECT
    a.account_id,
    a.name,
    tl.minutes
FROM top_listeners tl
JOIN accounts a ON tl.user_id = a.account_id
ORDER BY tl.minutes DESC NULLS LAST, a.account_id ASC;
