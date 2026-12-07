-- ============================================================================
-- EX603 - Unit 7 Performance Sprint | Olia Borushek
-- Supplemental evidence: Report B - Top Listeners This Month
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
-- Final solution: ../report_b/fix.sql and ../indexes.sql.
-- Analysis: ../README.md.
-- Shared final diagnostics (version, correlation, index/table sizes,
-- retained indexes): complete_chronological_evidence.sql,
-- lines 1118-1166; also included below.
-- ============================================================================

-- ============================================================================
-- B1. Original DATE() predicate (130.704 ms)
-- Source lines 207-282
-- Starting indexes include the date-only index and Report A's initial
-- user/date index. The latter is not used by this plan.
-- ============================================================================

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

-- ============================================================================
-- B2. SARGable date-range rewrite (209.423 ms)
-- Source lines 284-357
-- Same indexes; half-open date range. Bitmap Heap Scan still touches 21,906
-- heap blocks.
-- ============================================================================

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

-- ============================================================================
-- B3. Original query rerun (146.568 ms)
-- Source lines 359-390
-- Uses the original EXPLAIN query in complete_chronological_evidence.sql,
-- lines 242-250; the work log records the rerun plan.
-- ============================================================================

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

-- ============================================================================
-- B4. SARGable query rerun (209.288 ms)
-- Source lines 392-423
-- Uses the rewritten EXPLAIN query in complete_chronological_evidence.sql,
-- lines 316-325; the work log records the rerun plan.
-- ============================================================================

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

-- ============================================================================
-- B5. Ascending date covering index (73.493 ms)
-- Source lines 425-466
-- Adds idx_plays_covering with user_id and play_duration_seconds as included
-- columns.
-- ============================================================================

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

-- ============================================================================
-- B6. Descending date covering-index experiment (72.332 ms)
-- Source lines 468-509
-- Adds idx_plays_covering2 while retaining the ascending covering index.
-- ============================================================================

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

-- ============================================================================
-- B7. Remove redundant date indexes (81.215 ms)
-- Source lines 511-561
-- Drops idx_plays_covering2 and idx_plays_played_at; retains
-- idx_plays_covering.
-- ============================================================================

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

-- ============================================================================
-- B8. Aggregate before joining (63.313 ms)
-- Source lines 831-919
-- The final user/date covering index is also in place by this point; see the
-- complete log for intervening Report C work. The plan uses
-- idx_plays_covering.
-- ============================================================================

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

-- ============================================================================
-- B9. Aggregate, rank and limit before joining (51.659 ms)
-- Source lines 921-1007
-- Final two covering indexes in place; only the top 20 users are joined to
-- accounts.
-- ============================================================================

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

-- ============================================================================
-- B10. Nullability and validated foreign-key checks
-- Source lines 1009-1052
-- Recorded constraints support the early LIMIT rewrite: plays.user_id is NOT
-- NULL and references listeners, which references accounts.
-- ============================================================================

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

-- ============================================================================
-- B11. Result verification after cleanup
-- Source lines 1054-1084
-- The five recorded 20-row result sets match exactly, including ordering.
-- ============================================================================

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

-- ============================================================================
-- Shared final diagnostics: PostgreSQL version
-- Source lines 1118-1121
-- Supports the environment documented in ../README.md.
-- ============================================================================

SELECT version();

-- version
-- "PostgreSQL 18.6 on aarch64-apple-darwin24.6.0, compiled by Apple clang version 17.0.0 (clang-1700.0.13.5), 64-bit"

-- ============================================================================
-- Shared final diagnostics: column correlation
-- Source lines 1123-1131
-- Supports the heap-access discussion for Reports A and B.
-- ============================================================================

SELECT attname, n_distinct, correlation
FROM pg_stats
WHERE schemaname = 'public'
  AND tablename = 'plays'
  AND attname IN ('user_id', 'played_at');

-- attname,n_distinct,correlation
-- user_id,36911,-0.005630244
-- played_at,-1,0.0015855866

-- ============================================================================
-- Shared final diagnostics: index definitions and sizes
-- Source lines 1133-1148
-- Supports the README size table: 116 MB and 91 MB covering indexes (207 MB
-- combined); primary key 64 MB.
-- ============================================================================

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

-- ============================================================================
-- Shared final diagnostics: plays table size
-- Source lines 1150-1155
-- Recorded table size: 172 MB.
-- ============================================================================

SELECT pg_size_pretty(
    pg_relation_size('public.plays')
) AS table_size;

-- table_size
-- 172 MB

-- ============================================================================
-- Shared final diagnostics: final retained index list
-- Source lines 1157-1166
-- Confirms the primary key and two covering indexes; no superseded
-- experimental indexes remain.
-- ============================================================================

SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename = 'plays'
ORDER BY indexname;

-- indexname,indexdef
-- idx_plays_by_user,"CREATE INDEX idx_plays_by_user ON public.plays USING btree (user_id, played_at DESC) INCLUDE (track_id)"
-- idx_plays_covering,"CREATE INDEX idx_plays_covering ON public.plays USING btree (played_at) INCLUDE (user_id, play_duration_seconds)"
-- plays_pkey,CREATE UNIQUE INDEX plays_pkey ON public.plays USING btree (play_id)

