-- ============================================================================
-- EX603 - Unit 7 Performance Sprint | Olia Borushek
-- Supplemental evidence: Report A - Your Top Songs This Year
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
-- Final solution: ../report_a/fix.sql and ../indexes.sql.
-- Analysis: ../README.md.
-- Shared final diagnostics (version, correlation, index/table sizes,
-- retained indexes): complete_chronological_evidence.sql,
-- lines 1118-1166; also included in report_b_evidence.sql.
-- ============================================================================

-- ============================================================================
-- Initial database and index checks
-- Source lines 19-31
-- Starting date-only index and ANALYZE; these statements precede Report A.
-- ============================================================================

SELECT current_database();

SELECT COUNT(*) FROM plays;

SELECT indexname
FROM pg_indexes
WHERE tablename = 'plays';

SELECT indexname
FROM pg_indexes
WHERE tablename = 'plays'; -- what exists now?
CREATE INDEX IF NOT EXISTS idx_plays_played_at ON plays (played_at);
ANALYZE plays;

-- ============================================================================
-- A1. Original query and baseline plan (128.331 ms)
-- Source lines 40-128
-- Baseline: primary key and date-only index. The SELECT returns 20 songs.
-- ============================================================================

-- Report A—"Your Top Songs This Year"
-- Shows one listener’s 20 most-played songs for 2025.
-- Hint: look at how plays is filtered. Which index would let the database go straight to one listener’s plays for the year?
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
    AND p.played_at >= '2025-01-01'
    AND p.played_at < '2026-01-01'
GROUP BY s.song_id, s.title
ORDER BY play_count DESC, s.song_id ASC
LIMIT 20;

-- output:
-- song_id,title,play_count
-- 301,Opening,1136
-- 302,Second Wind,621
-- 303,Late Train,515
-- 304,Glass Houses,479
-- 305,Harbor,439
-- 306,Neon,398
-- 309,Intro,397
-- 307,Third Rail,390
-- 310,Paper Boats,377
-- 308,Closing Time,373
-- 312,Driftwood,350
-- 311,Low Tide,321
-- 313,Lanterns,319
-- 318,Intro,311
-- 314,First Rain,301
-- 320,Red Eye,301
-- 319,Departure,297
-- 315,Monsoon,296
-- 316,Tin Roof,285
-- 317,After the Storm,285

EXPLAIN (ANALYZE, BUFFERS)
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
    AND p.played_at >= '2025-01-01'
    AND p.played_at < '2026-01-01'
GROUP BY s.song_id, s.title
ORDER BY play_count DESC, s.song_id ASC
LIMIT 20;

-- QUERY PLAN
-- Limit  (cost=45339.59..45339.64 rows=20 width=158) (actual time=126.277..127.657 rows=20.00 loops=1)
--   Buffers: shared hit=5843 read=16141
--   ->  Sort  (cost=45339.59..45340.64 rows=420 width=158) (actual time=126.275..127.654 rows=20.00 loops=1)
-- "        Sort Key: (count(*)) DESC, s.song_id"
--         Sort Method: quicksort  Memory: 26kB
--         Buffers: shared hit=5843 read=16141
--         ->  Finalize GroupAggregate  (cost=45117.67..45328.42 rows=420 width=158) (actual time=125.695..127.355 rows=27.00 loops=1)
--               Group Key: s.song_id
--               Buffers: shared hit=5843 read=16141
--               ->  Gather Merge  (cost=45117.67..45319.18 rows=1008 width=158) (actual time=125.400..127.314 rows=81.00 loops=1)
--                     Workers Planned: 2
--                     Workers Launched: 2
--                     Buffers: shared hit=5843 read=16141
--                     ->  Partial GroupAggregate  (cost=44117.65..44202.81 rows=420 width=158) (actual time=114.394..114.653 rows=27.00 loops=3)
--                           Group Key: s.song_id
--                           Buffers: shared hit=5843 read=16141
--                           ->  Merge Join  (cost=44117.65..44178.89 rows=3943 width=150) (actual time=114.356..114.566 rows=3346.67 loops=3)
--                                 Merge Cond: (p.track_id = s.song_id)
--                                 Buffers: shared hit=5843 read=16141
--                                 ->  Sort  (cost=44085.15..44095.00 rows=3943 width=4) (actual time=113.930..113.994 rows=3346.67 loops=3)
--                                       Sort Key: p.track_id
--                                       Sort Method: quicksort  Memory: 97kB
--                                       Buffers: shared hit=5840 read=16141
--                                       Worker 0:  Sort Method: quicksort  Memory: 97kB
--                                       Worker 1:  Sort Method: quicksort  Memory: 97kB
--                                       ->  Parallel Seq Scan on plays p  (cost=0.00..43849.65 rows=3943 width=4) (actual time=0.604..113.403 rows=3346.67 loops=3)
--                                             Filter: ((played_at >= '2025-01-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone) AND (user_id = 1))
--                                             Rows Removed by Filter: 996729
--                                             Buffers: shared hit=5832 read=16141
--                                 ->  Sort  (cost=32.50..33.55 rows=420 width=150) (actual time=0.424..0.424 rows=27.00 loops=3)
--                                       Sort Key: s.song_id
--                                       Sort Method: quicksort  Memory: 25kB
--                                       Buffers: shared hit=3
--                                       Worker 0:  Sort Method: quicksort  Memory: 25kB
--                                       Worker 1:  Sort Method: quicksort  Memory: 25kB
--                                       ->  Seq Scan on songs s  (cost=0.00..14.20 rows=420 width=150) (actual time=0.057..0.058 rows=27.00 loops=3)
--                                             Buffers: shared hit=3
-- Planning:
--   Buffers: shared hit=4
-- Planning Time: 0.672 ms
-- Execution Time: 128.331 ms

-- ============================================================================
-- A2. Composite user/date index (46.827 ms)
-- Source lines 130-205
-- Adds idx_plays_user_played; the date-only index is still present.
-- ============================================================================

CREATE INDEX idx_plays_user_played ON plays (user_id, played_at);

SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
    AND p.played_at >= '2025-01-01'
    AND p.played_at < '2026-01-01'
GROUP BY s.song_id, s.title
ORDER BY play_count DESC, s.song_id ASC
LIMIT 20;

-- song_id,title,play_count
-- 301,Opening,1136
-- 302,Second Wind,621
-- 303,Late Train,515
-- 304,Glass Houses,479
-- 305,Harbor,439
-- 306,Neon,398
-- 309,Intro,397
-- 307,Third Rail,390
-- 310,Paper Boats,377
-- 308,Closing Time,373
-- 312,Driftwood,350
-- 311,Low Tide,321
-- 313,Lanterns,319
-- 318,Intro,311
-- 314,First Rain,301
-- 320,Red Eye,301
-- 319,Departure,297
-- 315,Monsoon,296
-- 316,Tin Roof,285
-- 317,After the Storm,285

EXPLAIN (ANALYZE, BUFFERS)
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
    AND p.played_at >= '2025-01-01'
    AND p.played_at < '2026-01-01'
GROUP BY s.song_id, s.title
ORDER BY play_count DESC, s.song_id ASC
LIMIT 20;

-- QUERY PLAN
-- Limit  (cost=17782.97..17783.02 rows=20 width=158) (actual time=46.636..46.640 rows=20.00 loops=1)
--   Buffers: shared hit=10070
--   ->  Sort  (cost=17782.97..17784.02 rows=420 width=158) (actual time=46.635..46.637 rows=20.00 loops=1)
-- "        Sort Key: (count(*)) DESC, s.song_id"
--         Sort Method: quicksort  Memory: 26kB
--         Buffers: shared hit=10070
--         ->  HashAggregate  (cost=17767.60..17771.80 rows=420 width=158) (actual time=46.592..46.599 rows=27.00 loops=1)
--               Group Key: s.song_id
--               Batches: 1  Memory Usage: 48kB
--               Buffers: shared hit=10070
--               ->  Hash Join  (cost=288.53..17720.28 rows=9463 width=150) (actual time=5.472..43.241 rows=10040.00 loops=1)
--                     Hash Cond: (p.track_id = s.song_id)
--                     Buffers: shared hit=10070
--                     ->  Bitmap Heap Scan on plays p  (cost=269.08..17675.74 rows=9463 width=4) (actual time=5.389..41.085 rows=10040.00 loops=1)
--                           Recheck Cond: ((user_id = 1) AND (played_at >= '2025-01-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                           Heap Blocks: exact=10028
--                           Buffers: shared hit=10069
--                           ->  Bitmap Index Scan on idx_plays_user_played  (cost=0.00..266.72 rows=9463 width=0) (actual time=2.458..2.459 rows=10040.00 loops=1)
--                                 Index Cond: ((user_id = 1) AND (played_at >= '2025-01-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                                 Index Searches: 1
--                                 Buffers: shared hit=41
--                     ->  Hash  (cost=14.20..14.20 rows=420 width=150) (actual time=0.059..0.059 rows=27.00 loops=1)
--                           Buckets: 1024  Batches: 1  Memory Usage: 10kB
--                           Buffers: shared hit=1
--                           ->  Seq Scan on songs s  (cost=0.00..14.20 rows=420 width=150) (actual time=0.024..0.030 rows=27.00 loops=1)
--                                 Buffers: shared hit=1
-- Planning:
--   Buffers: shared hit=4
-- Planning Time: 0.600 ms
-- Execution Time: 46.827 ms

-- ============================================================================
-- A3. Shared covering index introduced during Report C
-- Source lines 656-658
-- Adds idx_plays_by_user; reused for A and C. The old composite index still
-- exists at this point.
-- ============================================================================

CREATE INDEX idx_plays_by_user
    ON plays (user_id ASC, played_at DESC)
    INCLUDE (track_id);

-- ============================================================================
-- A4. Remove superseded composite index
-- Source lines 748-757
-- Final retained indexes: primary key and the two covering indexes.
-- ============================================================================

DROP INDEX IF EXISTS public.idx_plays_user_played;

SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'plays';

-- indexname,indexdef
-- plays_pkey,CREATE UNIQUE INDEX plays_pkey ON public.plays USING btree (play_id)
-- idx_plays_covering,"CREATE INDEX idx_plays_covering ON public.plays USING btree (played_at) INCLUDE (user_id, play_duration_seconds)"
-- idx_plays_by_user,"CREATE INDEX idx_plays_by_user ON public.plays USING btree (user_id, played_at DESC) INCLUDE (track_id)"

-- ============================================================================
-- A5. Final plan after index cleanup (4.806 ms)
-- Source lines 791-829
-- Same SELECT; Index Only Scan on idx_plays_by_user, zero heap fetches.
-- ============================================================================

EXPLAIN (ANALYZE, BUFFERS)
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
    AND p.played_at >= '2025-01-01'
    AND p.played_at < '2026-01-01'
GROUP BY s.song_id, s.title
ORDER BY play_count DESC, s.song_id ASC
LIMIT 20;

-- QUERY PLAN
-- Limit  (cost=508.58..508.63 rows=20 width=158) (actual time=4.707..4.711 rows=20.00 loops=1)
--   Buffers: shared hit=5 read=49
--   ->  Sort  (cost=508.58..509.63 rows=420 width=158) (actual time=4.706..4.708 rows=20.00 loops=1)
-- "        Sort Key: (count(*)) DESC, s.song_id"
--         Sort Method: quicksort  Memory: 26kB
--         Buffers: shared hit=5 read=49
--         ->  HashAggregate  (cost=493.21..497.41 rows=420 width=158) (actual time=4.653..4.670 rows=27.00 loops=1)
--               Group Key: s.song_id
--               Batches: 1  Memory Usage: 48kB
--               Buffers: shared hit=5 read=49
--               ->  Hash Join  (cost=19.88..445.89 rows=9463 width=150) (actual time=0.118..3.519 rows=10040.00 loops=1)
--                     Hash Cond: (p.track_id = s.song_id)
--                     Buffers: shared hit=5 read=49
--                     ->  Index Only Scan using idx_plays_by_user on plays p  (cost=0.43..401.35 rows=9463 width=4) (actual time=0.035..2.069 rows=10040.00 loops=1)
--                           Index Cond: ((user_id = 1) AND (played_at >= '2025-01-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                           Heap Fetches: 0
--                           Index Searches: 1
--                           Buffers: shared hit=4 read=49
--                     ->  Hash  (cost=14.20..14.20 rows=420 width=150) (actual time=0.043..0.043 rows=27.00 loops=1)
--                           Buckets: 1024  Batches: 1  Memory Usage: 10kB
--                           Buffers: shared hit=1
--                           ->  Seq Scan on songs s  (cost=0.00..14.20 rows=420 width=150) (actual time=0.024..0.027 rows=27.00 loops=1)
--                                 Buffers: shared hit=1
-- Planning:
--   Buffers: shared hit=4
-- Planning Time: 0.355 ms
-- Execution Time: 4.806 ms

-- ============================================================================
-- A6. Final result verification
-- Source lines 1086-1116
-- The 20 recorded result rows match the original and intermediate results
-- exactly.
-- ============================================================================

SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM plays p
JOIN songs s ON s.song_id = p.track_id
WHERE p.user_id = 1
    AND p.played_at >= '2025-01-01'
    AND p.played_at < '2026-01-01'
GROUP BY s.song_id, s.title
ORDER BY play_count DESC, s.song_id ASC
LIMIT 20;

-- song_id,title,play_count
-- 301,Opening,1136
-- 302,Second Wind,621
-- 303,Late Train,515
-- 304,Glass Houses,479
-- 305,Harbor,439
-- 306,Neon,398
-- 309,Intro,397
-- 307,Third Rail,390
-- 310,Paper Boats,377
-- 308,Closing Time,373
-- 312,Driftwood,350
-- 311,Low Tide,321
-- 313,Lanterns,319
-- 318,Intro,311
-- 314,First Rain,301
-- 320,Red Eye,301
-- 319,Departure,297
-- 315,Monsoon,296
-- 316,Tin Roof,285
-- 317,After the Storm,285

