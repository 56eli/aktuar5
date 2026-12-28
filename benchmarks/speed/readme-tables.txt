# README speed tables, 2026-12-19 UTC. Script: /srv/cl1/aktuar4-runs/run.R (output dir via OUTDIR), full example, seed 12345,
# progress=FALSE, summary=TRUE, warm-up n=2, elapsed. ak3old = lib built from f5a48ed (2026-12-18 08:48:49 UTC), ak3new = 8375cdf.
# Order ABBA in one session. All stamps UTC.
host load before (utc=2026-12-19T16:57:51Z): up 27 days, 18:21,  2 users,  load average: 2.57, 3.31, 3.03
load: 2.57 3.31 3.03 1/949 1633416
ak3old n=1000 elapsed=50.2 s  50.18 ms/realisation  started=2026-12-19 16:57:53 UTC
load: 2.65 3.22 3.02 1/943 1634386
ak3new n=1000 elapsed=30.8 s  30.79 ms/realisation  started=2026-12-19 16:58:46 UTC
load: 2.51 3.13 3.00 2/945 1634970
ak3new n=10000 elapsed=283.7 s  28.37 ms/realisation  started=2026-12-19 16:59:20 UTC
load: 2.22 2.57 2.79 2/929 1640312
ak3old n=10000 elapsed=490.9 s  49.09 ms/realisation  started=2026-12-19 17:04:06 UTC
host load after (utc=2026-12-19T17:12:17Z): up 27 days, 18:36,  2 users,  load average: 1.73, 2.17, 2.52
# identical(ak3old-n1000, 2026-12-18 ak3-n1000.rds) = TRUE
# ak3new vs ak3old: n=1000 max rel diff 1.852699e-10, mean rel 6.600303e-16; n=10000 max rel 4.082745e-11, mean rel 5.817677e-16
