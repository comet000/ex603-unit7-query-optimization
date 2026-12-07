-- ============================================================================
-- EX603 - Unit 7 Performance Sprint | Olia Borushek
-- complete_chronological_evidence.sql
-- Query execution date: 2026-11-29 (November 29, 2026)
-- Supplemental evidence: complete chronological work log
--
-- Original SQL, execution plans, result sets and diagnostic outputs from
-- the DataGrip investigation are preserved below in their original order.
-- Recorded plans and results appear as SQL comments.
--
-- WARNING: This is a historical work log, not a setup or migration script.
-- It contains experimental CREATE INDEX and DROP INDEX statements.
-- Do not execute the entire file against the final database.
-- For final solutions, see ../indexes.sql, ../report_a/fix.sql,
-- ../report_b/fix.sql and ../report_c_bonus/fix.sql.
-- See ../README.md for the analysis and benchmark summary.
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

EXPLAIN ANALYZE
SELECT a.name, COUNT(*) AS play_count
FROM accounts a
INNER JOIN plays p ON a.account_id = p.user_id
GROUP BY a.account_id, a.name
ORDER BY play_count DESC;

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

-- Report B—"Top Listeners This Month"
-- Lists the 20 listeners with the most minutes played in December 2025.
-- Hint: idx_plays_played_at already exists. Look closely at the WHERE clause. Is the indexed column changed before it is
-- compared?
SELECT a.account_id, a.name,
ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM accounts a
JOIN plays p ON p.user_id = a.account_id
WHERE DATE(p.played_at) BETWEEN '2025-12-01' AND '2025-12-31'
GROUP BY a.account_id, a.name
ORDER BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT 20;

-- account_id,name,minutes
-- 1,jsmith,2327.3
-- 1001,listener_1001,1546.6
-- 1002,listener_1002,711.1
-- 1003,listener_1003,495.1
-- 1004,listener_1004,433.5
-- 1005,listener_1005,405.8
-- 1008,listener_1008,344.3
-- 1006,listener_1006,339.9
-- 1012,listener_1012,327.2
-- 1007,listener_1007,273.2
-- 1011,listener_1011,269.7
-- 1010,listener_1010,247.9
-- 1016,listener_1016,240.5
-- 1009,listener_1009,226.1
-- 1030,listener_1030,184.2
-- 1014,listener_1014,182
-- 1019,listener_1019,178.7
-- 1022,listener_1022,174.3
-- 1017,listener_1017,173.1
-- 1020,listener_1020,168.3

EXPLAIN (ANALYZE, BUFFERS)
SELECT a.account_id, a.name,
ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM accounts a
JOIN plays p ON p.user_id = a.account_id
WHERE DATE(p.played_at) BETWEEN '2025-12-01' AND '2025-12-31'
GROUP BY a.account_id, a.name
ORDER BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT 20;

-- QUERY PLAN
-- Limit  (cost=51860.35..51860.40 rows=20 width=50) (actual time=128.090..128.114 rows=20.00 loops=1)
--   Buffers: shared hit=15141 read=8353
--   ->  Sort  (cost=51860.35..51897.86 rows=15001 width=50) (actual time=128.089..128.112 rows=20.00 loops=1)
-- "        Sort Key: (round(((sum(p.play_duration_seconds))::numeric / 60.0), 1)) DESC NULLS LAST, a.account_id"
--         Sort Method: top-N heapsort  Memory: 27kB
--         Buffers: shared hit=15141 read=8353
--         ->  HashAggregate  (cost=51198.66..51461.18 rows=15001 width=50) (actual time=119.107..124.855 rows=41767.00 loops=1)
--               Group Key: a.account_id
--               Batches: 1  Memory Usage: 3353kB
--               Buffers: shared hit=15141 read=8353
--               ->  Gather  (cost=2632.27..51123.66 rows=15001 width=22) (actual time=22.214..96.247 rows=122930.00 loops=1)
--                     Workers Planned: 2
--                     Workers Launched: 2
--                     Buffers: shared hit=15141 read=8353
--                     ->  Hash Join  (cost=1632.27..48623.56 rows=6250 width=22) (actual time=16.451..98.776 rows=40976.67 loops=3)
--                           Hash Cond: (p.user_id = a.account_id)
--                           Buffers: shared hit=15141 read=8353
--                           ->  Parallel Seq Scan on plays p  (cost=0.00..46974.88 rows=6250 width=8) (actual time=0.402..72.234 rows=40976.67 loops=3)
--                                 Filter: ((date(played_at) >= '2025-12-01'::date) AND (date(played_at) <= '2025-12-31'::date))
--                                 Rows Removed by Filter: 959099
--                                 Buffers: shared hit=13620 read=8353
--                           ->  Hash  (cost=1007.12..1007.12 rows=50012 width=18) (actual time=15.930..15.930 rows=50012.00 loops=3)
--                                 Buckets: 65536  Batches: 1  Memory Usage: 2994kB
--                                 Buffers: shared hit=1521
--                                 ->  Seq Scan on accounts a  (cost=0.00..1007.12 rows=50012 width=18) (actual time=0.066..6.991 rows=50012.00 loops=3)
--                                       Buffers: shared hit=1521
-- Planning:
--   Buffers: shared hit=14
-- Planning Time: 0.875 ms
-- Execution Time: 130.704 ms

SELECT a.account_id, a.name,
ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM accounts a
JOIN plays p ON p.user_id = a.account_id
WHERE p.played_at >= '2025-12-01'
  AND p.played_at < '2026-01-01'
GROUP BY a.account_id, a.name
ORDER BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT 20;

-- account_id,name,minutes
-- 1,jsmith,2327.3
-- 1001,listener_1001,1546.6
-- 1002,listener_1002,711.1
-- 1003,listener_1003,495.1
-- 1004,listener_1004,433.5
-- 1005,listener_1005,405.8
-- 1008,listener_1008,344.3
-- 1006,listener_1006,339.9
-- 1012,listener_1012,327.2
-- 1007,listener_1007,273.2
-- 1011,listener_1011,269.7
-- 1010,listener_1010,247.9
-- 1016,listener_1016,240.5
-- 1009,listener_1009,226.1
-- 1030,listener_1030,184.2
-- 1014,listener_1014,182
-- 1019,listener_1019,178.7
-- 1022,listener_1022,174.3
-- 1017,listener_1017,173.1
-- 1020,listener_1020,168.3

EXPLAIN (ANALYZE, BUFFERS)
SELECT a.account_id, a.name,
ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM accounts a
JOIN plays p ON p.user_id = a.account_id
WHERE p.played_at >= '2025-12-01'
  AND p.played_at < '2026-01-01'
GROUP BY a.account_id, a.name
ORDER BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT 20;

-- QUERY PLAN
-- Limit  (cost=31195.83..31195.88 rows=20 width=50) (actual time=208.831..208.833 rows=20.00 loops=1)
--   Buffers: shared hit=538 read=22214
--   ->  Sort  (cost=31195.83..31320.86 rows=50012 width=50) (actual time=208.830..208.831 rows=20.00 loops=1)
-- "        Sort Key: (round(((sum(p.play_duration_seconds))::numeric / 60.0), 1)) DESC NULLS LAST, a.account_id"
--         Sort Method: top-N heapsort  Memory: 27kB
--         Buffers: shared hit=538 read=22214
--         ->  HashAggregate  (cost=28989.82..29865.03 rows=50012 width=50) (actual time=201.552..206.268 rows=41767.00 loops=1)
--               Group Key: a.account_id
--               Batches: 1  Memory Usage: 3353kB
--               Buffers: shared hit=538 read=22214
--               ->  Hash Join  (cost=4239.10..28375.96 rows=122771 width=22) (actual time=27.984..179.810 rows=122930.00 loops=1)
--                     Hash Cond: (p.user_id = a.account_id)
--                     Buffers: shared hit=538 read=22214
--                     ->  Bitmap Heap Scan on plays p  (cost=2606.83..26421.40 rows=122771 width=8) (actual time=12.616..138.452 rows=122930.00 loops=1)
--                           Recheck Cond: ((played_at >= '2025-12-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                           Heap Blocks: exact=21906
--                           Buffers: shared hit=31 read=22214
--                           ->  Bitmap Index Scan on idx_plays_played_at  (cost=0.00..2576.14 rows=122771 width=0) (actual time=9.431..9.431 rows=122930.00 loops=1)
--                                 Index Cond: ((played_at >= '2025-12-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                                 Index Searches: 1
--                                 Buffers: shared hit=2 read=337
--                     ->  Hash  (cost=1007.12..1007.12 rows=50012 width=18) (actual time=15.245..15.245 rows=50012.00 loops=1)
--                           Buckets: 65536  Batches: 1  Memory Usage: 2994kB
--                           Buffers: shared hit=507
--                           ->  Seq Scan on accounts a  (cost=0.00..1007.12 rows=50012 width=18) (actual time=0.027..6.441 rows=50012.00 loops=1)
--                                 Buffers: shared hit=507
-- Planning:
--   Buffers: shared hit=17 read=1
-- Planning Time: 1.926 ms
-- Execution Time: 209.423 ms

-- Original B rerun
-- QUERY PLAN
-- Limit  (cost=51860.35..51860.40 rows=20 width=50) (actual time=145.189..145.204 rows=20.00 loops=1)
--   Buffers: shared hit=16095 read=7399
--   ->  Sort  (cost=51860.35..51897.86 rows=15001 width=50) (actual time=145.188..145.202 rows=20.00 loops=1)
-- "        Sort Key: (round(((sum(p.play_duration_seconds))::numeric / 60.0), 1)) DESC NULLS LAST, a.account_id"
--         Sort Method: top-N heapsort  Memory: 27kB
--         Buffers: shared hit=16095 read=7399
--         ->  HashAggregate  (cost=51198.66..51461.18 rows=15001 width=50) (actual time=136.963..141.646 rows=41767.00 loops=1)
--               Group Key: a.account_id
--               Batches: 1  Memory Usage: 3353kB
--               Buffers: shared hit=16095 read=7399
--               ->  Gather  (cost=2632.27..51123.66 rows=15001 width=22) (actual time=26.593..113.935 rows=122930.00 loops=1)
--                     Workers Planned: 2
--                     Workers Launched: 2
--                     Buffers: shared hit=16095 read=7399
--                     ->  Hash Join  (cost=1632.27..48623.56 rows=6250 width=22) (actual time=16.684..114.681 rows=40976.67 loops=3)
--                           Hash Cond: (p.user_id = a.account_id)
--                           Buffers: shared hit=16095 read=7399
--                           ->  Parallel Seq Scan on plays p  (cost=0.00..46974.88 rows=6250 width=8) (actual time=0.472..87.166 rows=40976.67 loops=3)
--                                 Filter: ((date(played_at) >= '2025-12-01'::date) AND (date(played_at) <= '2025-12-31'::date))
--                                 Rows Removed by Filter: 959099
--                                 Buffers: shared hit=14987 read=6986
--                           ->  Hash  (cost=1007.12..1007.12 rows=50012 width=18) (actual time=16.025..16.025 rows=50012.00 loops=3)
--                                 Buckets: 65536  Batches: 1  Memory Usage: 2994kB
--                                 Buffers: shared hit=1108 read=413
--                                 ->  Seq Scan on accounts a  (cost=0.00..1007.12 rows=50012 width=18) (actual time=0.446..6.256 rows=50012.00 loops=3)
--                                       Buffers: shared hit=1108 read=413
-- Planning:
--   Buffers: shared hit=8 read=6
-- Planning Time: 1.893 ms
-- Execution Time: 146.568 ms
--
-- Updated B rerun
-- QUERY PLAN
-- Limit  (cost=31195.83..31195.88 rows=20 width=50) (actual time=208.568..208.571 rows=20.00 loops=1)
--   Buffers: shared hit=748 read=22004
--   ->  Sort  (cost=31195.83..31320.86 rows=50012 width=50) (actual time=208.567..208.568 rows=20.00 loops=1)
-- "        Sort Key: (round(((sum(p.play_duration_seconds))::numeric / 60.0), 1)) DESC NULLS LAST, a.account_id"
--         Sort Method: top-N heapsort  Memory: 27kB
--         Buffers: shared hit=748 read=22004
--         ->  HashAggregate  (cost=28989.82..29865.03 rows=50012 width=50) (actual time=199.213..205.346 rows=41767.00 loops=1)
--               Group Key: a.account_id
--               Batches: 1  Memory Usage: 3353kB
--               Buffers: shared hit=748 read=22004
--               ->  Hash Join  (cost=4239.10..28375.96 rows=122771 width=22) (actual time=35.187..173.234 rows=122930.00 loops=1)
--                     Hash Cond: (p.user_id = a.account_id)
--                     Buffers: shared hit=748 read=22004
--                     ->  Bitmap Heap Scan on plays p  (cost=2606.83..26421.40 rows=122771 width=8) (actual time=20.704..129.528 rows=122930.00 loops=1)
--                           Recheck Cond: ((played_at >= '2025-12-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                           Heap Blocks: exact=21906
--                           Buffers: shared hit=241 read=22004
--                           ->  Bitmap Index Scan on idx_plays_played_at  (cost=0.00..2576.14 rows=122771 width=0) (actual time=17.194..17.194 rows=122930.00 loops=1)
--                                 Index Cond: ((played_at >= '2025-12-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                                 Index Searches: 1
--                                 Buffers: shared hit=2 read=337
--                     ->  Hash  (cost=1007.12..1007.12 rows=50012 width=18) (actual time=14.395..14.395 rows=50012.00 loops=1)
--                           Buckets: 65536  Batches: 1  Memory Usage: 2994kB
--                           Buffers: shared hit=507
--                           ->  Seq Scan on accounts a  (cost=0.00..1007.12 rows=50012 width=18) (actual time=0.019..6.810 rows=50012.00 loops=1)
--                                 Buffers: shared hit=507
-- Planning:
--   Buffers: shared hit=17 read=1
-- Planning Time: 0.831 ms
-- Execution Time: 209.288 ms

CREATE INDEX idx_plays_covering
    ON plays (played_at)
    INCLUDE (user_id, play_duration_seconds);
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.account_id, a.name,
ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM accounts a
JOIN plays p ON p.user_id = a.account_id
WHERE p.played_at >= '2025-12-01'
  AND p.played_at < '2026-01-01'
GROUP BY a.account_id, a.name
ORDER BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT 20;

-- QUERY PLAN
-- Limit  (cost=9146.28..9146.33 rows=20 width=50) (actual time=72.839..72.842 rows=20.00 loops=1)
--   Buffers: shared hit=473 read=516
--   ->  Sort  (cost=9146.28..9271.31 rows=50012 width=50) (actual time=72.838..72.840 rows=20.00 loops=1)
-- "        Sort Key: (round(((sum(p.play_duration_seconds))::numeric / 60.0), 1)) DESC NULLS LAST, a.account_id"
--         Sort Method: top-N heapsort  Memory: 27kB
--         Buffers: shared hit=473 read=516
--         ->  HashAggregate  (cost=6940.27..7815.48 rows=50012 width=50) (actual time=62.799..69.644 rows=41767.00 loops=1)
--               Group Key: a.account_id
--               Batches: 1  Memory Usage: 3353kB
--               Buffers: shared hit=473 read=516
--               ->  Hash Join  (cost=1632.70..6326.42 rows=122771 width=22) (actual time=7.074..41.660 rows=122930.00 loops=1)
--                     Hash Cond: (p.user_id = a.account_id)
--                     Buffers: shared hit=473 read=516
--                     ->  Index Only Scan using idx_plays_covering on plays p  (cost=0.43..4371.85 rows=122771 width=8) (actual time=0.034..6.266 rows=122930.00 loops=1)
--                           Index Cond: ((played_at >= '2025-12-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                           Heap Fetches: 0
--                           Index Searches: 1
--                           Buffers: shared hit=3 read=479
--                     ->  Hash  (cost=1007.12..1007.12 rows=50012 width=18) (actual time=6.991..6.991 rows=50012.00 loops=1)
--                           Buckets: 65536  Batches: 1  Memory Usage: 2994kB
--                           Buffers: shared hit=470 read=37
--                           ->  Seq Scan on accounts a  (cost=0.00..1007.12 rows=50012 width=18) (actual time=0.006..3.577 rows=50012.00 loops=1)
--                                 Buffers: shared hit=470 read=37
-- Planning:
--   Buffers: shared hit=33 read=10
-- Planning Time: 2.026 ms
-- Execution Time: 73.493 ms

CREATE INDEX idx_plays_covering2
    ON plays (played_at DESC)
    INCLUDE (user_id, play_duration_seconds);
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.account_id, a.name,
ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM accounts a
JOIN plays p ON p.user_id = a.account_id
WHERE p.played_at >= '2025-12-01'
  AND p.played_at < '2026-01-01'
GROUP BY a.account_id, a.name
ORDER BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT 20;

-- QUERY PLAN
-- Limit  (cost=9146.28..9146.33 rows=20 width=50) (actual time=72.046..72.048 rows=20.00 loops=1)
--   Buffers: shared hit=454 read=534
--   ->  Sort  (cost=9146.28..9271.31 rows=50012 width=50) (actual time=72.044..72.046 rows=20.00 loops=1)
-- "        Sort Key: (round(((sum(p.play_duration_seconds))::numeric / 60.0), 1)) DESC NULLS LAST, a.account_id"
--         Sort Method: top-N heapsort  Memory: 27kB
--         Buffers: shared hit=454 read=534
--         ->  HashAggregate  (cost=6940.27..7815.48 rows=50012 width=50) (actual time=62.194..68.985 rows=41767.00 loops=1)
--               Group Key: a.account_id
--               Batches: 1  Memory Usage: 3353kB
--               Buffers: shared hit=454 read=534
--               ->  Hash Join  (cost=1632.70..6326.42 rows=122771 width=22) (actual time=9.855..41.885 rows=122930.00 loops=1)
--                     Hash Cond: (p.user_id = a.account_id)
--                     Buffers: shared hit=454 read=534
--                     ->  Index Only Scan using idx_plays_covering2 on plays p  (cost=0.43..4371.85 rows=122771 width=8) (actual time=0.009..6.750 rows=122930.00 loops=1)
--                           Index Cond: ((played_at >= '2025-12-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                           Heap Fetches: 0
--                           Index Searches: 1
--                           Buffers: shared hit=4 read=477
--                     ->  Hash  (cost=1007.12..1007.12 rows=50012 width=18) (actual time=9.788..9.789 rows=50012.00 loops=1)
--                           Buckets: 65536  Batches: 1  Memory Usage: 2994kB
--                           Buffers: shared hit=450 read=57
--                           ->  Seq Scan on accounts a  (cost=0.00..1007.12 rows=50012 width=18) (actual time=0.009..5.060 rows=50012.00 loops=1)
--                                 Buffers: shared hit=450 read=57
-- Planning:
--   Buffers: shared hit=39 read=4
-- Planning Time: 0.650 ms
-- Execution Time: 72.332 ms

DROP INDEX IF EXISTS public.idx_plays_covering2;
DROP INDEX IF EXISTS public.idx_plays_played_at;

SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'plays';

-- indexname,indexdef
-- plays_pkey,CREATE UNIQUE INDEX plays_pkey ON public.plays USING btree (play_id)
-- idx_plays_user_played,"CREATE INDEX idx_plays_user_played ON public.plays USING btree (user_id, played_at)"
-- idx_plays_covering,"CREATE INDEX idx_plays_covering ON public.plays USING btree (played_at) INCLUDE (user_id, play_duration_seconds)"

EXPLAIN (ANALYZE, BUFFERS)
SELECT a.account_id, a.name,
ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM accounts a
JOIN plays p ON p.user_id = a.account_id
WHERE p.played_at >= '2025-12-01'
  AND p.played_at < '2026-01-01'
GROUP BY a.account_id, a.name
ORDER BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT 20;

-- QUERY PLAN
-- Limit  (cost=9146.28..9146.33 rows=20 width=50) (actual time=80.549..80.552 rows=20.00 loops=1)
--   Buffers: shared hit=989
--   ->  Sort  (cost=9146.28..9271.31 rows=50012 width=50) (actual time=80.547..80.549 rows=20.00 loops=1)
-- "        Sort Key: (round(((sum(p.play_duration_seconds))::numeric / 60.0), 1)) DESC NULLS LAST, a.account_id"
--         Sort Method: top-N heapsort  Memory: 27kB
--         Buffers: shared hit=989
--         ->  HashAggregate  (cost=6940.27..7815.48 rows=50012 width=50) (actual time=69.600..76.513 rows=41767.00 loops=1)
--               Group Key: a.account_id
--               Batches: 1  Memory Usage: 3353kB
--               Buffers: shared hit=989
--               ->  Hash Join  (cost=1632.70..6326.42 rows=122771 width=22) (actual time=24.023..51.936 rows=122930.00 loops=1)
--                     Hash Cond: (p.user_id = a.account_id)
--                     Buffers: shared hit=989
--                     ->  Index Only Scan using idx_plays_covering on plays p  (cost=0.43..4371.85 rows=122771 width=8) (actual time=0.060..8.531 rows=122930.00 loops=1)
--                           Index Cond: ((played_at >= '2025-12-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                           Heap Fetches: 0
--                           Index Searches: 1
--                           Buffers: shared hit=482
--                     ->  Hash  (cost=1007.12..1007.12 rows=50012 width=18) (actual time=23.854..23.854 rows=50012.00 loops=1)
--                           Buckets: 65536  Batches: 1  Memory Usage: 2994kB
--                           Buffers: shared hit=507
--                           ->  Seq Scan on accounts a  (cost=0.00..1007.12 rows=50012 width=18) (actual time=0.028..14.457 rows=50012.00 loops=1)
--                                 Buffers: shared hit=507
-- Planning:
--   Buffers: shared hit=26 dirtied=1
-- Planning Time: 1.910 ms
-- Execution Time: 81.215 ms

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

WITH listening_totals AS (
    SELECT
        user_id,
        ROUND(SUM(play_duration_seconds) / 60.0, 1) AS minutes
    FROM plays
    WHERE played_at >= '2025-12-01'
      AND played_at < '2026-01-01'
    GROUP BY user_id
)
SELECT
    a.account_id,
    a.name,
    lt.minutes
FROM listening_totals lt
JOIN accounts a ON lt.user_id = a.account_id
ORDER BY lt.minutes DESC NULLS LAST, a.account_id ASC
LIMIT 20;

-- account_id,name,minutes
-- 1,jsmith,2327.3
-- 1001,listener_1001,1546.6
-- 1002,listener_1002,711.1
-- 1003,listener_1003,495.1
-- 1004,listener_1004,433.5
-- 1005,listener_1005,405.8
-- 1008,listener_1008,344.3
-- 1006,listener_1006,339.9
-- 1012,listener_1012,327.2
-- 1007,listener_1007,273.2
-- 1011,listener_1011,269.7
-- 1010,listener_1010,247.9
-- 1016,listener_1016,240.5
-- 1009,listener_1009,226.1
-- 1030,listener_1030,184.2
-- 1014,listener_1014,182
-- 1019,listener_1019,178.7
-- 1022,listener_1022,174.3
-- 1017,listener_1017,173.1
-- 1020,listener_1020,168.3

EXPLAIN (ANALYZE, BUFFERS)
WITH listening_totals AS (
    SELECT
        user_id,
        ROUND(SUM(play_duration_seconds) / 60.0, 1) AS minutes
    FROM plays
    WHERE played_at >= '2025-12-01'
      AND played_at < '2026-01-01'
    GROUP BY user_id
)
SELECT
    a.account_id,
    a.name,
    lt.minutes
FROM listening_totals lt
JOIN accounts a ON lt.user_id = a.account_id
ORDER BY lt.minutes DESC NULLS LAST, a.account_id ASC
LIMIT 20;

-- QUERY PLAN
-- Limit  (cost=8500.35..8500.40 rows=20 width=50) (actual time=62.882..62.884 rows=20.00 loops=1)
--   Buffers: shared hit=989
--   ->  Sort  (cost=8500.35..8589.53 rows=35674 width=50) (actual time=62.881..62.882 rows=20.00 loops=1)
-- "        Sort Key: lt.minutes DESC NULLS LAST, a.account_id"
--         Sort Method: top-N heapsort  Memory: 26kB
--         Buffers: shared hit=989
--         ->  Hash Join  (cost=6412.66..7551.08 rows=35674 width=50) (actual time=52.152..59.402 rows=41767.00 loops=1)
--               Hash Cond: (a.account_id = lt.user_id)
--               Buffers: shared hit=989
--               ->  Seq Scan on accounts a  (cost=0.00..1007.12 rows=50012 width=18) (actual time=0.019..1.926 rows=50012.00 loops=1)
--                     Buffers: shared hit=507
--               ->  Hash  (cost=5966.74..5966.74 rows=35674 width=36) (actual time=52.022..52.022 rows=41767.00 loops=1)
--                     Buckets: 65536  Batches: 1  Memory Usage: 2302kB
--                     Buffers: shared hit=482
--                     ->  Subquery Scan on lt  (cost=4985.70..5966.74 rows=35674 width=36) (actual time=40.680..49.261 rows=41767.00 loops=1)
--                           Buffers: shared hit=482
--                           ->  HashAggregate  (cost=4985.70..5610.00 rows=35674 width=36) (actual time=40.679..47.116 rows=41767.00 loops=1)
--                                 Group Key: plays.user_id
--                                 Batches: 1  Memory Usage: 2841kB
--                                 Buffers: shared hit=482
--                                 ->  Index Only Scan using idx_plays_covering on plays  (cost=0.43..4371.85 rows=122771 width=8) (actual time=0.037..11.151 rows=122930.00 loops=1)
--                                       Index Cond: ((played_at >= '2025-12-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                                       Heap Fetches: 0
--                                       Index Searches: 1
--                                       Buffers: shared hit=482
-- Planning:
--   Buffers: shared hit=4
-- Planning Time: 0.329 ms
-- Execution Time: 63.313 ms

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

-- account_id,name,minutes
-- 1,jsmith,2327.3
-- 1001,listener_1001,1546.6
-- 1002,listener_1002,711.1
-- 1003,listener_1003,495.1
-- 1004,listener_1004,433.5
-- 1005,listener_1005,405.8
-- 1008,listener_1008,344.3
-- 1006,listener_1006,339.9
-- 1012,listener_1012,327.2
-- 1007,listener_1007,273.2
-- 1011,listener_1011,269.7
-- 1010,listener_1010,247.9
-- 1016,listener_1016,240.5
-- 1009,listener_1009,226.1
-- 1030,listener_1030,184.2
-- 1014,listener_1014,182
-- 1019,listener_1019,178.7
-- 1022,listener_1022,174.3
-- 1017,listener_1017,173.1
-- 1020,listener_1020,168.3

EXPLAIN (ANALYZE, BUFFERS)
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

-- QUERY PLAN
-- Nested Loop  (cost=6559.56..6721.67 rows=20 width=50) (actual time=51.468..51.480 rows=20.00 loops=1)
--   Buffers: shared hit=542
--   ->  Limit  (cost=6559.27..6559.32 rows=20 width=36) (actual time=51.197..51.199 rows=20.00 loops=1)
--         Buffers: shared hit=482
--         ->  Sort  (cost=6559.27..6648.46 rows=35674 width=36) (actual time=51.196..51.197 rows=20.00 loops=1)
-- "              Sort Key: (round(((sum(plays.play_duration_seconds))::numeric / 60.0), 1)) DESC NULLS LAST, plays.user_id"
--               Sort Method: top-N heapsort  Memory: 26kB
--               Buffers: shared hit=482
--               ->  HashAggregate  (cost=4985.70..5610.00 rows=35674 width=36) (actual time=42.521..48.490 rows=41767.00 loops=1)
--                     Group Key: plays.user_id
--                     Batches: 1  Memory Usage: 2841kB
--                     Buffers: shared hit=482
--                     ->  Index Only Scan using idx_plays_covering on plays  (cost=0.43..4371.85 rows=122771 width=8) (actual time=1.288..12.403 rows=122930.00 loops=1)
--                           Index Cond: ((played_at >= '2025-12-01 00:00:00'::timestamp without time zone) AND (played_at < '2026-01-01 00:00:00'::timestamp without time zone))
--                           Heap Fetches: 0
--                           Index Searches: 1
--                           Buffers: shared hit=482
--   ->  Index Scan using accounts_pkey on accounts a  (cost=0.29..8.11 rows=1 width=18) (actual time=0.014..0.014 rows=1.00 loops=20)
--         Index Cond: (account_id = plays.user_id)
--         Index Searches: 20
--         Buffers: shared hit=60
-- Planning:
--   Buffers: shared hit=4
-- Planning Time: 0.222 ms
-- Execution Time: 51.659 ms

SELECT column_name, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'plays'
  AND column_name = 'user_id';

-- column_name,is_nullable
-- user_id,NO

SELECT conname, pg_get_constraintdef(oid)
FROM pg_constraint
WHERE conrelid = 'public.plays'::regclass;

-- conname,pg_get_constraintdef
-- plays_pkey,PRIMARY KEY (play_id)
-- plays_play_duration_seconds_check,CHECK ((play_duration_seconds >= 0))
-- plays_play_id_not_null,NOT NULL play_id
-- plays_played_at_not_null,NOT NULL played_at
-- plays_track_id_fkey,FOREIGN KEY (track_id) REFERENCES songs(song_id)
-- plays_track_id_not_null,NOT NULL track_id
-- plays_user_id_fkey,FOREIGN KEY (user_id) REFERENCES listeners(account_id)
-- plays_user_id_not_null,NOT NULL user_id

SELECT conname, pg_get_constraintdef(oid), convalidated
FROM pg_constraint
WHERE conrelid IN (
    'public.listeners'::regclass,
    'public.plays'::regclass
);

-- conname,pg_get_constraintdef,convalidated
-- listeners_subscription_tier_check,"CHECK (((subscription_tier)::text = ANY ((ARRAY['free'::character varying, 'premium'::character varying])::text[])))",true
-- listeners_account_id_not_null,NOT NULL account_id,true
-- listeners_subscription_tier_not_null,NOT NULL subscription_tier,true
-- listeners_pkey,PRIMARY KEY (account_id),true
-- listeners_account_id_fkey,FOREIGN KEY (account_id) REFERENCES accounts(account_id) ON DELETE CASCADE,true
-- plays_play_duration_seconds_check,CHECK ((play_duration_seconds >= 0)),true
-- plays_play_id_not_null,NOT NULL play_id,true
-- plays_user_id_not_null,NOT NULL user_id,true
-- plays_track_id_not_null,NOT NULL track_id,true
-- plays_played_at_not_null,NOT NULL played_at,true
-- plays_pkey,PRIMARY KEY (play_id),true
-- plays_user_id_fkey,FOREIGN KEY (user_id) REFERENCES listeners(account_id),true
-- plays_track_id_fkey,FOREIGN KEY (track_id) REFERENCES songs(song_id),true

SELECT a.account_id, a.name,
ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM accounts a
JOIN plays p ON p.user_id = a.account_id
WHERE p.played_at >= '2025-12-01'
  AND p.played_at < '2026-01-01'
GROUP BY a.account_id, a.name
ORDER BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT 20;

-- account_id,name,minutes
-- 1,jsmith,2327.3
-- 1001,listener_1001,1546.6
-- 1002,listener_1002,711.1
-- 1003,listener_1003,495.1
-- 1004,listener_1004,433.5
-- 1005,listener_1005,405.8
-- 1008,listener_1008,344.3
-- 1006,listener_1006,339.9
-- 1012,listener_1012,327.2
-- 1007,listener_1007,273.2
-- 1011,listener_1011,269.7
-- 1010,listener_1010,247.9
-- 1016,listener_1016,240.5
-- 1009,listener_1009,226.1
-- 1030,listener_1030,184.2
-- 1014,listener_1014,182
-- 1019,listener_1019,178.7
-- 1022,listener_1022,174.3
-- 1017,listener_1017,173.1
-- 1020,listener_1020,168.3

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

SELECT version();

-- version
-- "PostgreSQL 18.6 on aarch64-apple-darwin24.6.0, compiled by Apple clang version 17.0.0 (clang-1700.0.13.5), 64-bit"

SELECT attname, n_distinct, correlation
FROM pg_stats
WHERE schemaname = 'public'
  AND tablename = 'plays'
  AND attname IN ('user_id', 'played_at');

-- attname,n_distinct,correlation
-- user_id,36911,-0.005630244
-- played_at,-1,0.0015855866

SELECT indexname,
       indexdef,
       pg_size_pretty(
           pg_relation_size(
               format('%I.%I', schemaname, indexname)::regclass
           )
       ) AS index_size
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename = 'plays'
ORDER BY indexname;

-- indexname,indexdef,index_size
-- idx_plays_by_user,"CREATE INDEX idx_plays_by_user ON public.plays USING btree (user_id, played_at DESC) INCLUDE (track_id)",116 MB
-- idx_plays_covering,"CREATE INDEX idx_plays_covering ON public.plays USING btree (played_at) INCLUDE (user_id, play_duration_seconds)",91 MB
-- plays_pkey,CREATE UNIQUE INDEX plays_pkey ON public.plays USING btree (play_id),64 MB

SELECT pg_size_pretty(
    pg_relation_size('public.plays')
) AS table_size;

-- table_size
-- 172 MB

SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename = 'plays'
ORDER BY indexname;

-- indexname,indexdef
-- idx_plays_by_user,"CREATE INDEX idx_plays_by_user ON public.plays USING btree (user_id, played_at DESC) INCLUDE (track_id)"
-- idx_plays_covering,"CREATE INDEX idx_plays_covering ON public.plays USING btree (played_at) INCLUDE (user_id, play_duration_seconds)"
-- plays_pkey,CREATE UNIQUE INDEX plays_pkey ON public.plays USING btree (play_id)
