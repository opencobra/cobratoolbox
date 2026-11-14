# T014 benchmark: Recon3D, orthogonal bias off and on

- **Run**: R2026a Update 3, gurobi 13.0.3, development workstation. Script `research/benchmarkBias.m`; seeds 20261114-20261118.
- **Model**: `Recon3DModel_301_xomics_input_VK_withL.mat`, internal left nullspace, 251 rays.
- **Tail runs**: `initialBasis` = the first 225 rows of the bias-off basis (seed + 1000).

| Criterion | Bias off (median, range) | Bias on (median, range) | Verdict |
|---|---|---|---|
| SC-001 tail LP solves (26 rays) | 81 (66-86) | 26 (26-26) | −68%, pass (target at least 50%) |
| SC-001 full-run wall time | 32.3 s (30.5-32.9) | 23.5 s (22.9-24.1) | −27%, pass (must not increase) |
| Full-run LP solves | 301 (291-316) | 251 (251-256) | (n/a) |
| SC-002 at `maxNewBasisTime` = 0.15 s (`maxTime` 180 s) | 5 of 5 restarted 7 times and timed out incomplete (242-249 of 251) | 5 of 5 complete, 4 of 5 with no restart (one restart in seed 20261118) | pass (at least 4 of 5) |
| SC-003 worst residual / non-negative | at most 1.45e-15, all non-negative | at most 1.23e-15, all non-negative | pass (target 3.95e-13) |
| SC-004 bias off reproduces R1 | LP counts 296/291/316/301/301, identical to R1 | (n/a) | pass |
| SC-006 per-draw overhead | (n/a) | `biasedObjective` 1.5 ms plus `appendHeldCoordinates` 0.6 ms per ray, against `findExtremePool` 59.6 ms per LP (3.5%); one-off `initOrthogonalBias` 43 ms | pass (at most 10%) |

**T002 (tight budget)**: on the unmodified function (snapshot of `bb0bdafd9`; `measurements/tight-budget.md`), budgets of 2, 1, 0.6 and 0.4 s gave 0 of 5 restarts, and 0.25 s gave 2 of 5. In this benchmark 0.2 s gave 2 of 5, and 0.15 s gave 5 of 5, which is the chosen budget.

Raw output:

```
FULL seed=20261114 bias=0 budget=NaN outcome=complete rays=251/251 nLPSolves=296 depRej=45 accRej=0 targeted=9 biased=0 restarts=0 timedOut=0 elapsed=30.5 worst=1.33e-15 target=3.95e-13 nonNeg=1
FULL seed=20261114 bias=1 budget=NaN outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 restarts=0 timedOut=0 elapsed=22.9 worst=8.63e-16 target=3.95e-13 nonNeg=1
TAIL seed=20261114 bias=0 budget=NaN outcome=complete rays=251/251 nLPSolves=86 depRej=60 accRej=0 targeted=12 biased=0 restarts=0 timedOut=0 elapsed=14.0 worst=1.14e-15 target=3.95e-13 nonNeg=1
TAIL seed=20261114 bias=1 budget=NaN outcome=complete rays=251/251 nLPSolves=26 depRej=0 accRej=0 targeted=0 biased=26 restarts=0 timedOut=0 elapsed=10.6 worst=7.34e-16 target=3.95e-13 nonNeg=1
FULL seed=20261115 bias=0 budget=NaN outcome=complete rays=251/251 nLPSolves=291 depRej=40 accRej=0 targeted=8 biased=0 restarts=0 timedOut=0 elapsed=32.3 worst=1e-15 target=3.95e-13 nonNeg=1
FULL seed=20261115 bias=1 budget=NaN outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 restarts=0 timedOut=0 elapsed=23.5 worst=2.93e-16 target=3.95e-13 nonNeg=1
TAIL seed=20261115 bias=0 budget=NaN outcome=complete rays=251/251 nLPSolves=66 depRej=40 accRej=0 targeted=8 biased=0 restarts=0 timedOut=0 elapsed=13.7 worst=7.82e-16 target=3.95e-13 nonNeg=1
TAIL seed=20261115 bias=1 budget=NaN outcome=complete rays=251/251 nLPSolves=26 depRej=0 accRej=0 targeted=0 biased=26 restarts=0 timedOut=0 elapsed=10.9 worst=1.23e-15 target=3.95e-13 nonNeg=1
FULL seed=20261116 bias=0 budget=NaN outcome=complete rays=251/251 nLPSolves=316 depRej=65 accRej=0 targeted=13 biased=0 restarts=0 timedOut=0 elapsed=32.9 worst=1.07e-15 target=3.95e-13 nonNeg=1
FULL seed=20261116 bias=1 budget=NaN outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 restarts=0 timedOut=0 elapsed=23.9 worst=4.62e-16 target=3.95e-13 nonNeg=1
TAIL seed=20261116 bias=0 budget=NaN outcome=complete rays=251/251 nLPSolves=86 depRej=60 accRej=0 targeted=12 biased=0 restarts=0 timedOut=0 elapsed=13.9 worst=3.95e-16 target=3.95e-13 nonNeg=1
TAIL seed=20261116 bias=1 budget=NaN outcome=complete rays=251/251 nLPSolves=26 depRej=0 accRej=0 targeted=0 biased=26 restarts=0 timedOut=0 elapsed=10.9 worst=3.51e-16 target=3.95e-13 nonNeg=1
FULL seed=20261117 bias=0 budget=NaN outcome=complete rays=251/251 nLPSolves=301 depRej=50 accRej=0 targeted=10 biased=0 restarts=0 timedOut=0 elapsed=32.3 worst=1.37e-15 target=3.95e-13 nonNeg=1
FULL seed=20261117 bias=1 budget=NaN outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 restarts=0 timedOut=0 elapsed=23.1 worst=6.97e-16 target=3.95e-13 nonNeg=1
TAIL seed=20261117 bias=0 budget=NaN outcome=complete rays=251/251 nLPSolves=81 depRej=55 accRej=0 targeted=11 biased=0 restarts=0 timedOut=0 elapsed=13.3 worst=8.55e-16 target=3.95e-13 nonNeg=1
TAIL seed=20261117 bias=1 budget=NaN outcome=complete rays=251/251 nLPSolves=26 depRej=0 accRej=0 targeted=0 biased=26 restarts=0 timedOut=0 elapsed=9.7 worst=4.44e-16 target=3.95e-13 nonNeg=1
FULL seed=20261118 bias=0 budget=NaN outcome=complete rays=251/251 nLPSolves=301 depRej=50 accRej=0 targeted=10 biased=0 restarts=0 timedOut=0 elapsed=31.4 worst=6.14e-16 target=3.95e-13 nonNeg=1
FULL seed=20261118 bias=1 budget=NaN outcome=complete rays=251/251 nLPSolves=256 depRej=5 accRej=0 targeted=1 biased=254 restarts=0 timedOut=0 elapsed=24.1 worst=1.14e-15 target=3.95e-13 nonNeg=1
TAIL seed=20261118 bias=0 budget=NaN outcome=complete rays=251/251 nLPSolves=71 depRej=45 accRej=0 targeted=9 biased=0 restarts=0 timedOut=0 elapsed=13.5 worst=1.26e-15 target=3.95e-13 nonNeg=1
TAIL seed=20261118 bias=1 budget=NaN outcome=complete rays=251/251 nLPSolves=26 depRej=0 accRej=0 targeted=0 biased=26 restarts=0 timedOut=0 elapsed=10.1 worst=6.71e-16 target=3.95e-13 nonNeg=1
BUDGET seed=20261114 bias=0 budget=0.2 outcome=complete rays=251/251 nLPSolves=296 depRej=45 accRej=0 targeted=9 biased=0 restarts=0 timedOut=0 elapsed=32.1 worst=1.33e-15 target=3.95e-13 nonNeg=1
BUDGET seed=20261115 bias=0 budget=0.2 outcome=complete rays=251/251 nLPSolves=291 depRej=40 accRej=0 targeted=8 biased=0 restarts=0 timedOut=0 elapsed=31.2 worst=1e-15 target=3.95e-13 nonNeg=1
BUDGET seed=20261116 bias=0 budget=0.2 outcome=complete rays=251/251 nLPSolves=1153 depRej=160 accRej=0 targeted=29 biased=0 restarts=3 timedOut=0 elapsed=106.8 worst=7.69e-16 target=3.95e-13 nonNeg=1
BUDGET seed=20261117 bias=0 budget=0.2 outcome=complete rays=251/251 nLPSolves=596 depRej=95 accRej=0 targeted=18 biased=0 restarts=1 timedOut=0 elapsed=57.6 worst=2.74e-16 target=3.95e-13 nonNeg=1
BUDGET seed=20261118 bias=0 budget=0.2 outcome=complete rays=251/251 nLPSolves=301 depRej=50 accRej=0 targeted=10 biased=0 restarts=0 timedOut=0 elapsed=31.3 worst=1.02e-15 target=3.95e-13 nonNeg=1
BUDGET 0.2 bias=off restarted in 2 of 5
BUDGET seed=20261114 bias=0 budget=0.15 outcome=incomplete rays=244/251 nLPSolves=1936 depRej=77 accRej=0 targeted=9 biased=0 restarts=7 timedOut=1 elapsed=186.2 worst=1.45e-16 target=3.95e-13 nonNeg=1
BUDGET seed=20261115 bias=0 budget=0.15 outcome=incomplete rays=244/251 nLPSolves=1906 depRej=56 accRej=0 targeted=5 biased=0 restarts=7 timedOut=1 elapsed=186.1 worst=1e-15 target=3.95e-13 nonNeg=1
BUDGET seed=20261116 bias=0 budget=0.15 outcome=incomplete rays=245/251 nLPSolves=1943 depRej=78 accRej=0 targeted=9 biased=0 restarts=7 timedOut=1 elapsed=186.5 worst=9.01e-16 target=3.95e-13 nonNeg=1
BUDGET seed=20261117 bias=0 budget=0.15 outcome=incomplete rays=242/251 nLPSolves=1958 depRej=35 accRej=0 targeted=0 biased=0 restarts=7 timedOut=1 elapsed=185.8 worst=3.16e-16 target=3.95e-13 nonNeg=1
BUDGET seed=20261118 bias=0 budget=0.15 outcome=incomplete rays=249/251 nLPSolves=2060 depRej=134 accRej=0 targeted=20 biased=0 restarts=7 timedOut=1 elapsed=186.2 worst=5.36e-16 target=3.95e-13 nonNeg=1
BUDGET 0.15 bias=off restarted in 5 of 5
CHOSEN maxNewBasisTime = 0.15
BUDGET seed=20261114 bias=1 budget=0.15 outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 restarts=0 timedOut=0 elapsed=23.2 worst=7.78e-16 target=3.95e-13 nonNeg=1
BUDGET seed=20261115 bias=1 budget=0.15 outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 restarts=0 timedOut=0 elapsed=22.9 worst=6.97e-16 target=3.95e-13 nonNeg=1
BUDGET seed=20261116 bias=1 budget=0.15 outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 restarts=0 timedOut=0 elapsed=24.3 worst=4.62e-16 target=3.95e-13 nonNeg=1
BUDGET seed=20261117 bias=1 budget=0.15 outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 restarts=0 timedOut=0 elapsed=25.0 worst=9.95e-16 target=3.95e-13 nonNeg=1
BUDGET seed=20261118 bias=1 budget=0.15 outcome=complete rays=251/251 nLPSolves=502 depRej=1 accRej=0 targeted=0 biased=500 restarts=1 timedOut=0 elapsed=41.7 worst=2.65e-16 target=3.95e-13 nonNeg=1
PROFILE greedyExtremeRayBasis>initOrthogonalBias calls=1 total=0.043 s per call=0.0434 s
PROFILE greedyExtremeRayBasis>biasedObjective calls=250 total=0.364 s per call=0.0015 s
PROFILE greedyExtremeRayBasis>appendHeldCoordinates calls=251 total=0.148 s per call=0.0006 s
PROFILE greedyExtremeRayBasis>heldCoordinates calls=1 total=0.000 s per call=0.0004 s
PROFILE findExtremePool calls=251 total=14.955 s per call=0.0596 s
```
