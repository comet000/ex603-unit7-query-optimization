-- ============================================================================
-- EX603 - Unit 7 Performance Sprint | Olia Borushek
-- Supplemental evidence: Report C - Your Recent Listening (bonus)
-- Query execution date: 2026-11-29 (November 29, 2026)
--
-- Source: complete_chronological_evidence.sql (same folder).
-- Each section gives inclusive line numbers in that exact complete file.
-- SQL statements and recorded outputs are copied verbatim from those
-- ranges; the added section headings and explanations are editorial.
--
-- WARNING: Historical experiment log, not a standalone setup script.
-- Contains experimental CREATE INDEX and/or DROP INDEX statements.
-- Do not execute the entire file against the final database.
-- Final solution: ../report_c_bonus/fix.sql and ../indexes.sql.
-- Analysis: ../README.md.
-- Shared final diagnostics (version, correlation, index/table sizes,
-- retained indexes): complete_chronological_evidence.sql,
-- lines 1118-1166; also included in report_b_evidence.sql.
-- ============================================================================

-- ============================================================================
-- C1. Original query and baseline plan (1.046 ms)
-- Source lines 563-653
-- Baseline already benefits from Report A's initial idx_plays_user_played.
-- The original date-only index has been removed; idx_plays_covering is
-- present.
-- ============================================================================

-- Bonus Report C: "Your Recent Listening" (5 bonus points)
-- Optional. Shows one listener’s 50 most recent plays.
-- Hint: this query needs only three columns from plays (user_id, played_at, track_id). Could one index you already built
-- hold all of them?
SELECT p.played_at, s.title
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
ORDER BY p.played_at DESC
LIMIT 50;

-- played_at,title
-- 2025-12-30 21:25:52.861056,Tin Roof
-- 2025-12-30 20:55:23.698304,Opening
-- 2025-12-30 20:52:02.814253,Kettle
-- 2025-12-30 20:06:56.918232,Intro
-- 2025-12-30 19:43:21.951977,Departure
-- 2025-12-30 19:08:09.485007,Second Wind
-- 2025-12-30 18:48:09.444134,Third Rail
-- 2025-12-30 18:42:09.845657,First Rain
-- 2025-12-30 18:34:43.315620,Late Train
-- 2025-12-30 16:46:15.225768,Paper Boats
-- 2025-12-30 16:37:09.798393,Third Rail
-- 2025-12-30 16:31:30.912750,Third Rail
-- 2025-12-30 14:39:26.646615,Glass Houses
-- 2025-12-30 14:24:47.363289,Opening
-- 2025-12-30 13:18:13.502752,Departure
-- 2025-12-30 12:37:38.937778,Glass Houses
-- 2025-12-30 12:26:53.849046,Second Wind
-- 2025-12-30 11:01:50.116546,After the Storm
-- 2025-12-30 10:15:14.619988,Paper Boats
-- 2025-12-30 09:53:13.593412,First Rain
-- 2025-12-30 09:08:50.583128,Third Rail
-- 2025-12-30 08:42:24.222717,Late Train
-- 2025-12-30 07:23:41.988518,Harbor
-- 2025-12-30 07:05:51.273679,Paper Boats
-- 2025-12-30 06:51:38.660047,Glass Houses
-- 2025-12-30 06:44:00.967006,Intro
-- 2025-12-30 05:30:01.426473,Late Train
-- 2025-12-30 05:27:25.923498,Paper Boats
-- 2025-12-30 04:06:28.691641,Customs
-- 2025-12-30 02:37:57.638198,Customs
-- 2025-12-29 23:21:45.453946,Opening
-- 2025-12-29 22:59:06.946970,After the Storm
-- 2025-12-29 22:32:05.972266,Monsoon
-- 2025-12-29 22:02:18.900354,After the Storm
-- 2025-12-29 20:57:24.746527,Second Wind
-- 2025-12-29 20:05:40.945889,Late Train
-- 2025-12-29 17:33:03.271691,Intro
-- 2025-12-29 17:18:06.984253,Homesick
-- 2025-12-29 15:38:10.682380,Driftwood
-- 2025-12-29 15:21:54.497427,Driftwood
-- 2025-12-29 13:43:08.083343,Monsoon
-- 2025-12-29 13:18:00.348027,Lanterns
-- 2025-12-29 12:45:29.510925,Driftwood
-- 2025-12-29 12:44:29.360715,Glass Houses
-- 2025-12-29 12:38:03.589558,Neon
-- 2025-12-29 10:33:24.003147,Low Tide
-- 2025-12-29 09:14:58.384286,First Rain
-- 2025-12-29 06:07:32.306308,Intro
-- 2025-12-29 05:52:05.725208,Intro
-- 2025-12-29 05:34:04.525878,Kettle

EXPLAIN (ANALYZE, BUFFERS)
SELECT p.played_at, s.title
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
ORDER BY p.played_at DESC
LIMIT 50;

-- QUERY PLAN
-- Limit  (cost=0.59..142.91 rows=50 width=154) (actual time=0.209..0.966 rows=50.00 loops=1)
--   Buffers: shared hit=93
--   ->  Nested Loop  (cost=0.59..54371.29 rows=19101 width=154) (actual time=0.207..0.958 rows=50.00 loops=1)
--         Buffers: shared hit=93
--         ->  Index Scan Backward using idx_plays_user_played on plays p  (cost=0.43..53889.75 rows=19101 width=12) (actual time=0.144..0.789 rows=50.00 loops=1)
--               Index Cond: (user_id = 1)
--               Index Searches: 1
--               Buffers: shared hit=53
--         ->  Memoize  (cost=0.16..0.18 rows=1 width=150) (actual time=0.003..0.003 rows=1.00 loops=50)
--               Cache Key: p.track_id
--               Cache Mode: logical
--               Hits: 30  Misses: 20  Evictions: 0  Overflows: 0  Memory Usage: 3kB
--               Buffers: shared hit=40
--               ->  Index Scan using songs_pkey on songs s  (cost=0.15..0.17 rows=1 width=150) (actual time=0.004..0.004 rows=1.00 loops=20)
--                     Index Cond: (song_id = p.track_id)
--                     Index Searches: 20
--                     Buffers: shared hit=40
-- Planning Time: 0.400 ms
-- Execution Time: 1.046 ms

-- ============================================================================
-- C2. Shared covering index (0.193 ms)
-- Source lines 656-746
-- Adds idx_plays_by_user; old composite index still present. Both recorded
-- 50-row result sets match exactly.
-- ============================================================================

CREATE INDEX idx_plays_by_user
    ON plays (user_id ASC, played_at DESC)
    INCLUDE (track_id);
SELECT p.played_at, s.title
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
ORDER BY p.played_at DESC
LIMIT 50;

-- played_at,title
-- 2025-12-30 21:25:52.861056,Tin Roof
-- 2025-12-30 20:55:23.698304,Opening
-- 2025-12-30 20:52:02.814253,Kettle
-- 2025-12-30 20:06:56.918232,Intro
-- 2025-12-30 19:43:21.951977,Departure
-- 2025-12-30 19:08:09.485007,Second Wind
-- 2025-12-30 18:48:09.444134,Third Rail
-- 2025-12-30 18:42:09.845657,First Rain
-- 2025-12-30 18:34:43.315620,Late Train
-- 2025-12-30 16:46:15.225768,Paper Boats
-- 2025-12-30 16:37:09.798393,Third Rail
-- 2025-12-30 16:31:30.912750,Third Rail
-- 2025-12-30 14:39:26.646615,Glass Houses
-- 2025-12-30 14:24:47.363289,Opening
-- 2025-12-30 13:18:13.502752,Departure
-- 2025-12-30 12:37:38.937778,Glass Houses
-- 2025-12-30 12:26:53.849046,Second Wind
-- 2025-12-30 11:01:50.116546,After the Storm
-- 2025-12-30 10:15:14.619988,Paper Boats
-- 2025-12-30 09:53:13.593412,First Rain
-- 2025-12-30 09:08:50.583128,Third Rail
-- 2025-12-30 08:42:24.222717,Late Train
-- 2025-12-30 07:23:41.988518,Harbor
-- 2025-12-30 07:05:51.273679,Paper Boats
-- 2025-12-30 06:51:38.660047,Glass Houses
-- 2025-12-30 06:44:00.967006,Intro
-- 2025-12-30 05:30:01.426473,Late Train
-- 2025-12-30 05:27:25.923498,Paper Boats
-- 2025-12-30 04:06:28.691641,Customs
-- 2025-12-30 02:37:57.638198,Customs
-- 2025-12-29 23:21:45.453946,Opening
-- 2025-12-29 22:59:06.946970,After the Storm
-- 2025-12-29 22:32:05.972266,Monsoon
-- 2025-12-29 22:02:18.900354,After the Storm
-- 2025-12-29 20:57:24.746527,Second Wind
-- 2025-12-29 20:05:40.945889,Late Train
-- 2025-12-29 17:33:03.271691,Intro
-- 2025-12-29 17:18:06.984253,Homesick
-- 2025-12-29 15:38:10.682380,Driftwood
-- 2025-12-29 15:21:54.497427,Driftwood
-- 2025-12-29 13:43:08.083343,Monsoon
-- 2025-12-29 13:18:00.348027,Lanterns
-- 2025-12-29 12:45:29.510925,Driftwood
-- 2025-12-29 12:44:29.360715,Glass Houses
-- 2025-12-29 12:38:03.589558,Neon
-- 2025-12-29 10:33:24.003147,Low Tide
-- 2025-12-29 09:14:58.384286,First Rain
-- 2025-12-29 06:07:32.306308,Intro
-- 2025-12-29 05:52:05.725208,Intro
-- 2025-12-29 05:34:04.525878,Kettle

EXPLAIN (ANALYZE, BUFFERS)
SELECT p.played_at, s.title
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
ORDER BY p.played_at DESC
LIMIT 50;

-- QUERY PLAN
-- Limit  (cost=0.59..3.72 rows=50 width=154) (actual time=0.103..0.138 rows=50.00 loops=1)
--   Buffers: shared hit=44
--   ->  Nested Loop  (cost=0.59..1196.23 rows=19101 width=154) (actual time=0.102..0.134 rows=50.00 loops=1)
--         Buffers: shared hit=44
--         ->  Index Only Scan using idx_plays_by_user on plays p  (cost=0.43..714.70 rows=19101 width=12) (actual time=0.073..0.078 rows=50.00 loops=1)
--               Index Cond: (user_id = 1)
--               Heap Fetches: 0
--               Index Searches: 1
--               Buffers: shared hit=4
--         ->  Memoize  (cost=0.16..0.18 rows=1 width=150) (actual time=0.001..0.001 rows=1.00 loops=50)
--               Cache Key: p.track_id
--               Cache Mode: logical
--               Hits: 30  Misses: 20  Evictions: 0  Overflows: 0  Memory Usage: 3kB
--               Buffers: shared hit=40
--               ->  Index Scan using songs_pkey on songs s  (cost=0.15..0.17 rows=1 width=150) (actual time=0.002..0.002 rows=1.00 loops=20)
--                     Index Cond: (song_id = p.track_id)
--                     Index Searches: 20
--                     Buffers: shared hit=40
-- Planning Time: 0.232 ms
-- Execution Time: 0.193 ms

-- ============================================================================
-- C3. Remove old composite index and capture final plan (0.325 ms)
-- Source lines 748-789
-- Final two covering indexes in place. Same SELECT; Index Only Scan with zero
-- heap fetches.
-- ============================================================================

DROP INDEX IF EXISTS public.idx_plays_user_played;

SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'plays';

-- indexname,indexdef
-- plays_pkey,CREATE UNIQUE INDEX plays_pkey ON public.plays USING btree (play_id)
-- idx_plays_covering,"CREATE INDEX idx_plays_covering ON public.plays USING btree (played_at) INCLUDE (user_id, play_duration_seconds)"
-- idx_plays_by_user,"CREATE INDEX idx_plays_by_user ON public.plays USING btree (user_id, played_at DESC) INCLUDE (track_id)"

EXPLAIN (ANALYZE, BUFFERS)
SELECT p.played_at, s.title
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
ORDER BY p.played_at DESC
LIMIT 50;

-- QUERY PLAN
-- Limit  (cost=0.59..3.72 rows=50 width=154) (actual time=0.212..0.267 rows=50.00 loops=1)
--   Buffers: shared hit=44
--   ->  Nested Loop  (cost=0.59..1196.23 rows=19101 width=154) (actual time=0.211..0.262 rows=50.00 loops=1)
--         Buffers: shared hit=44
--         ->  Index Only Scan using idx_plays_by_user on plays p  (cost=0.43..714.70 rows=19101 width=12) (actual time=0.174..0.179 rows=50.00 loops=1)
--               Index Cond: (user_id = 1)
--               Heap Fetches: 0
--               Index Searches: 1
--               Buffers: shared hit=4
--         ->  Memoize  (cost=0.16..0.18 rows=1 width=150) (actual time=0.001..0.001 rows=1.00 loops=50)
--               Cache Key: p.track_id
--               Cache Mode: logical
--               Hits: 30  Misses: 20  Evictions: 0  Overflows: 0  Memory Usage: 3kB
--               Buffers: shared hit=40
--               ->  Index Scan using songs_pkey on songs s  (cost=0.15..0.17 rows=1 width=150) (actual time=0.002..0.002 rows=1.00 loops=20)
--                     Index Cond: (song_id = p.track_id)
--                     Index Searches: 20
--                     Buffers: shared hit=40
-- Planning:
--   Buffers: shared hit=8 dirtied=1
-- Planning Time: 1.362 ms
-- Execution Time: 0.325 ms

