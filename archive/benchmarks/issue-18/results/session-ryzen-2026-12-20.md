# Ryzen session 2026-12-20: every #18 speed merge against its first parent

Raw output: `session-ryzen-2026-12-20.txt` (stdout, `session.tsv`, each pair's `run.log` summary, loadavg, HEAD
`6301a3f`). Machine pc1 (Ryzen 5 2400G). Command `session.R --out=../ry-sess --rounds=7`. It ran in two attempts
(12:21–16:03 and 16:06–17:25 UTC). Attempt 1 stopped because `/tmp` (2 GB tmpfs) was full. The 7 pairs it had
finished were kept, and attempt 2 ran pr32, pr31 and round.
Load gate: no timing stayed above the limit after 3 re-runs, in any pair.

## Which column to judge by: nonGC

R's GC time varies between processes. The code alone does not fix it. Two pairs of builds with the same `R/` code
show this:

| scenario `sicr_full_n1000` | cpu | nonGC | GC |
|---|---|---|---|
| `87a74d8` (pr27 cand) | 19.531 | 14.628 | 4.903 |
| `1d95502` (pr30 base; #29 changed only tests and benchmark files) | 17.505 | 14.587 | 2.918 |
| `f628890` (pr31 cand) | 17.724 | 13.435 | 4.289 |
| `f628890` (round cand) | 17.579 | 13.439 | 4.140 |

With the same code, GC moved by 2 s (68 %) and nonGC by 0.3 %. The cpu losses of −6..−15 % in pr27 and pr30 on
the full scenarios n100–n1000 come with a nonGC change of −0.2..+0.7 %, so these losses are GC noise. Each merge is judged on nonGC below.

Noise floor in nonGC, estimated from pr27 on the full scenarios: those results are identical and its changes there are O(1) per call. It ranges from
−1.5 % to +0.6 % at n ≤ 10 and stays within ±0.2 % at n ≥ 100.

## Verdict per merge (nonGC gain, + = merge faster)

| pair | item | range n=1..10000 | verdict |
|---|---|---|---|
| pr19 | 3 | +0.8 .. +21.4 | faster; n=1 neutral |
| pr20 | 4 | +3.9 .. +19.7 | faster at every n; 8 non-series results not `identical()` (item 4 is allowed to differ within 1e-4; this run does not report the size of the difference) |
| pr21 | 6 | −3.1 (n=1) .. +24.3 | faster from n=10; **n=1 −3.1 %** (0.0561 → 0.0578 s, 24 reps) is outside the floor; confirmed by the re-run below; accepted (see below) |
| pr22 | 7 | −0.8 .. +4.0 | small; above the floor at n=10000 (+2.5) and noann (+4.0) |
| pr23 | 15 | series +8.7 .. +11.5; non-series −1.4 .. −0.3 | faster on series. The non-series path changes by one `isTRUE()` per call, so −0.4 % at n=10000 (0.6 s) cannot come from it; likely build layout. Unproven either way |
| pr27 | 8 | series +18.0 .. +28.3; full −1.5 .. +0.6 | faster on series; full unchanged |
| pr30 | 11, 12 | +0.2 .. +20.7 (n=1 −0.3) | faster on series and noann; full neutral |
| pr32 | 9 | +0.4 .. +7.4 | faster; n=1 +1.1 |
| pr31 | 14 | −0.8 .. +1.6 | neutral at every n |
| round | all | +0.2 (n=1) .. +62.4 | **42 % at n=1000, 42 % at n=10000, 57–59 % noann, 61–62 % series n100 and n1000; n=1 unchanged** |

Whole round, CPU per call (base `f7b5c16` → `f628890`): `sicr_full_n10000` 241.1 s → 137.4 s,
`sicr_series_full_n1000` 43.7 s → 15.8 s, `sicr_full_n1` 0.141 s → 0.103 s (nonGC 0.0554 → 0.0553 s).

## Re-run: item 6 at n=1 (17:48–18:05 UTC)

Raw output: `item6-n1-rerun-ryzen-2026-12-20.txt`. 15 rounds each. The control is pr27 base/cand: its full-scenario results are identical, and its nonGC there is within the floor.

| run | scenario | nonGC base → cand (median) | paired gain, median of 15 rounds | rounds with cand slower |
|---|---|---|---|---|
| item 6 `40a405c` → `b32e95c` | full n=1 | 0.0549 → 0.0568 s | −2.3 % | 13 / 15 |
| item 6 | full n=10 | 0.2016 → 0.1824 s | +9.1 % | 0 / 15 |
| control `bcc6843` → `87a74d8` | full n=1 | 0.0554 → 0.0554 s | −0.4 % | 9 / 15 |
| control | full n=10 | 0.1821 → 0.1799 s | +0.7 % | 6 / 15 |

Verdict: item 6 makes n=1 slower by 2–3.5 % (1.3–1.9 ms per call), measured twice, while the control shows none. The whole round is still not slower at n=1 (+0.2 %), because other merges hide the loss.
Accepted under the owner's rule of 2026-12-20 ≈18:20 UTC: "Speed gains at high n (100, 10000) outweigh simulatneous
speed loss at small n (1, 10)." Item 6 gains +13..+24 % at n=100..10000. No fix is planned.

## Open

- pr20: the size of the difference allowed within 1e-4 is not measured on Ryzen; this file does not verify it.
