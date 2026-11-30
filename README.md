# EX603 Unit 7: Cadence Performance Sprint

**Author:** Olia Borushek  
**Teammates:** None (individual submission)

I worked in DataGrip with PostgreSQL 18.6 and the Unit 7 dataset of 3,000,226 plays. My goal was to speed up all three reports without changing their results. I used `EXPLAIN (ANALYZE, BUFFERS)` to compare the different approaches.

## Results

| Report | Before (ms) | After (ms) | Time reduction | Shared buffer accesses (before to after) | Buffer reduction |
|---|---:|---:|---:|---:|---:|
| A: Your Top Songs This Year | 128.331 | 4.806 | 96.3% | 21,984 to 54 | 99.75% |
| B: Top Listeners This Month | 130.704 | 51.659 | 60.5% | 23,494 to 542 | 97.7% |
| C: Your Recent Listening (bonus) | 1.046 | 0.325 | 68.9% | 93 to 44 | 52.7% |

These timings are from individual runs, so caching and other activity on my computer could affect them. For buffer accesses, I added the shared hits and reads at the top of each plan to avoid double-counting. I measured the starting performance of B and C after creating my first index for A. B didn't use that index, but C did. The intermediate plans are in `experiments.txt` in each report folder.

## Report A: Your Top Songs This Year

| Approach | Scan on `plays` | Execution time (ms) | Shared buffer accesses |
|---|---|---:|---:|
| Original query | Parallel Seq Scan | 128.331 | 21,984 |
| Composite index `(user_id, played_at)` | Bitmap Heap Scan | 46.827 | 10,070 |
| Final covering index | Index Only Scan | 4.806 | 54 |

The original query scanned roughly three million plays even though only 10,040 matched the filters. Since I was looking for one listener's plays within a specific year, I created a composite index with `user_id` first and `played_at` second. The execution time went from about 128 ms to 47 ms, and the results stayed the same.

The Bitmap Heap Scan still accessed 10,028 heap blocks because PostgreSQL needed `track_id` for the join. When I got to Report C, I realized I could include `track_id` in the index and use it for both reports. After replacing the original composite index, A used an Index Only Scan with zero heap fetches on `plays` and ran in less than 5 ms. The final plan was faster even with 49 shared buffer reads, whereas the earlier composite-index plan had only shared hits.

I didn't change the SELECT statement, and I checked that all 20 song IDs, titles and play counts still matched the original results in the same order after the index cleanup. I left the sequential scan on `songs` alone since that table only had 27 rows.

## Report B: Top Listeners This Month

| Approach | Execution time (ms) | Shared buffer accesses |
|---|---:|---:|
| Original query with `DATE(played_at)` | 130.704 | 23,494 |
| Rewrite the date condition | 209.423 | 22,752 |
| Ascending covering index (first run) | 73.493 | 989 |
| Descending covering index (experiment) | 72.332 | 988 |
| Ascending covering index after cleanup | 81.215 | 989 |
| Aggregate before joining | 63.313 | 989 |
| Aggregate, sort and limit before joining | 51.659 | 542 |

I expected this report to be fairly straightforward, but my first fix actually made it slower. The original query applied `DATE()` to `played_at`, so I rewrote the WHERE clause to compare the timestamp directly against the start of December and the start of January. This made the condition SARGable and improved the estimated number of qualifying rows from 15,001 to 122,771 (the actual number was 122,930).

Instead of getting faster, the query went from about 131 ms to 209 ms. Even though only 4.1% of the plays matched, the Bitmap Heap Scan accessed 21,906 heap blocks, which is about 99.7% of the 21,973 shared buffer accesses on `plays` in the original sequential scan. PostgreSQL could find the matching rows using the index, but it still needed to access the table for user IDs and play durations. The new plan also didn't use the two parallel workers from the original plan. Both factors could have contributed to the slowdown. I ran both queries again and got 146.568 ms for the original and 209.288 ms for the rewrite. Caching could still have affected the timings, but I saw the slowdown both times.

I checked `pg_stats` and got a correlation of 0.0015855866 for `played_at` and -0.005630244 for `user_id`. Neither column closely follows the physical row order, which is consistent with what Lesson 1.3 says about range scans when correlation is close to zero.

Unlike Report A, this report looks at all listeners within a date range, so I created a covering index with `played_at` first and included `user_id` and `play_duration_seconds`. PostgreSQL then used an Index Only Scan with zero heap fetches on `plays` and one index search. With the same rewritten SELECT, the query ran in about 73-81 ms. I also tested a descending version, but the estimated cost was the same and the timings were similar. Since I was sorting by total listening minutes rather than timestamps, I kept the ascending index and dropped the descending one and the original date-only index.

I then questioned whether I really needed to join all 122,930 qualifying plays with `accounts` when I only needed the top 20 listeners. I tried aggregating first with a CTE, which reduced the number of rows going into the join to 41,767. When I moved the sorting and limit into the CTE as well, the query only needed 20 primary-key lookups instead of scanning and hashing all 50,012 accounts. That brought the execution time down to about 52 ms.

All 20 results matched across the original query, the date-range rewrite and both CTE versions. I checked that `plays.user_id` is NOT NULL and that the validated foreign keys from `plays` to `listeners` and from `listeners` to `accounts` guarantee a matching account for every play. This is why I could safely limit the results before the join. I also kept the original rounding, NULL ordering and account ID tie-breaker.

## Report C: Your Recent Listening (bonus)

| Approach | Scan on `plays` | Execution time (ms) | Shared buffer accesses |
|---|---|---:|---:|
| Initial Report A composite index | Index Scan Backward | 1.046 | 93 |
| New covering index | Index Only Scan | 0.193 | 44 |
| Final plan after index cleanup | Index Only Scan | 0.325 | 44 |

C was already fast because PostgreSQL could scan my first index for A backward to find the listener's 50 most recent plays. Instead of keeping a separate index for C, I replaced the composite index with a covering index on `(user_id, played_at DESC)` that includes `track_id`. All 50 results matched, heap fetches on `plays` went to zero and buffer accesses on `plays` went from 53 to 4. The same index also improved A.

The final run was slightly slower than the first covering-index run, but the plan used the same strategy and accessed the same number of buffers. I kept the last plan because it was recorded after removing the redundant indexes.

## Which indexes I kept and why

| Index | Definition | Reason |
|---|---|---|
| `idx_plays_by_user` | `(user_id, played_at DESC) INCLUDE (track_id)` | A and C filter by listener and need `track_id` for the join. |
| `idx_plays_covering` | `(played_at) INCLUDE (user_id, play_duration_seconds)` | B filters by date across all listeners and sums their play durations. |

Both indexes contain `user_id` and `played_at`, but they aren't redundant. I wouldn't combine them into one because A and C benefit from having `user_id` as the leading key, while B benefits from having `played_at` first. The included `user_id` in B's index isn't a search key. Adding the date-first covering index brought B's execution time down from about 209 ms after my SARGable rewrite to 73-81 ms, before I optimized the query further using a CTE.

I dropped `idx_plays_user_played`, `idx_plays_played_at` and `idx_plays_covering2` and kept the existing primary-key indexes. Every extra index takes up space and adds work when a play is recorded.

| Relation | Measured size |
|---|---:|
| `plays` (main table, excluding indexes) | 172 MB |
| `idx_plays_by_user` | 116 MB |
| `idx_plays_covering` | 91 MB |
| `plays_pkey` | 64 MB |

The two covering indexes alone take up about 207 MB based on the rounded sizes, more than the main table. All three final plans had zero heap fetches on `plays`, but index-only scans also depend on the visibility map, so that may not always be the case as new plays are recorded.

## Reproducing the results

1. Load the Unit 4 schema and data, then run `load_data_unit7_scaleup.sql` with auto-commit on, following the assignment instructions. My `ex603_data` database had 3,000,226 plays.
2. For the original A plan, start with `plays_pkey` and `idx_plays_played_at` and run `ANALYZE plays`. For B's before plan, `idx_plays_user_played` on `(user_id, played_at)` was also present. For C's before plan, `idx_plays_user_played` and `idx_plays_covering` were present, and `idx_plays_played_at` had been removed. The other index states are recorded in the experiment files. Use a separate copy of the course database to recreate the earlier states.
3. Run `indexes.sql` to create the two final covering indexes and remove the superseded ones. This script is intended for the course database.
4. Run each `fix.sql`. A and B contain their index definitions, and C uses A's index. Run `indexes.sql` first to remove the old indexes. `IF NOT EXISTS` checks index names, not definitions, so check that any existing indexes with those names have the correct definitions.
5. Run the SELECT (or WITH for B) with `EXPLAIN (ANALYZE, BUFFERS)` and compare the output with the saved before and after plans. Timings may vary.

## Files

- [Report A](report_a/): Final query, before and after plans, intermediate plan.
- [Report B](report_b/): Final query, before and after plans, intermediate plans.
- [Report C (bonus)](report_c_bonus/): Final query, before and after plans, intermediate plan.
- [indexes.sql](indexes.sql): Final index definitions and reasons for keeping them.
- [Schema recommendation](schema_recommendation.md): My recommendation for adding region.
