# T011 schedule choice (Recon3D, 5 seeds, gurobi, R2026a Update 3)

## 1. Schedules as planned (`research/scheduleChoice.m`, repo code before the zero-objective fallback)

Median LP solves in the 26-ray tail, by schedule (runs in seed order):

| schedule | tail LP solves | median |
|---|---|---|
| off | 86 66 86 81 71 | 81 |
| linear | 51 46 46 36 46 | 46 |
| quadratic | 51 46 51 56 56 | 51 |
| step (β=1 at f ≥ 0.9) | 51 36 52 31 41 | 41 |

The best result, step, cuts the median by 49%, just short of SC-001's 50%. With β = 1 the dependent draws were not biased draws (a sign retry on them fired once in 5 seeds, `protoRetry.m`).

**Diagnosis**: late in the search, zeroing the covered metabolites removes every entry of the uniform draw. The LP then has a zero objective, its vertex is arbitrary, and it is usually dependent. This happened 5 times before every targeted objective, which is the `depRej = 5 x targeted` pattern of R1.

## 2. With the zero-objective fallback (objective = unspanned direction alone when the uniform part is zero), prototype in the scratchpad

Tail (`protoRetry.m`): 26 LP solves for 26 rays in every seed for linear and quadratic; 26-27 for step. No targeted objective.

Full runs (`protoFull.m`):

```
FULL seed=20261114 schedule=linear outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 elapsed=22.7 nonNeg=1
FULL seed=20261115 schedule=linear outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 elapsed=22.0 nonNeg=1
FULL seed=20261116 schedule=linear outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 elapsed=21.8 nonNeg=1
FULL seed=20261117 schedule=linear outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 elapsed=22.1 nonNeg=1
FULL seed=20261118 schedule=linear outcome=complete rays=251/251 nLPSolves=256 depRej=5 accRej=0 targeted=1 biased=254 elapsed=23.0 nonNeg=1
FULL seed=20261114 schedule=quadratic outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 elapsed=24.1 nonNeg=1
FULL seed=20261115 schedule=quadratic outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 elapsed=23.9 nonNeg=1
FULL seed=20261116 schedule=quadratic outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 elapsed=24.5 nonNeg=1
FULL seed=20261117 schedule=quadratic outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 elapsed=24.9 nonNeg=1
FULL seed=20261118 schedule=quadratic outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=250 elapsed=24.9 nonNeg=1
FULL seed=20261114 schedule=step outcome=complete rays=251/251 nLPSolves=252 depRej=1 accRej=0 targeted=0 biased=25 elapsed=28.1 nonNeg=1
FULL seed=20261115 schedule=step outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=25 elapsed=27.4 nonNeg=1
FULL seed=20261116 schedule=step outcome=complete rays=251/251 nLPSolves=253 depRej=2 accRej=0 targeted=0 biased=25 elapsed=28.7 nonNeg=1
FULL seed=20261117 schedule=step outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=25 elapsed=28.3 nonNeg=1
FULL seed=20261118 schedule=step outcome=complete rays=251/251 nLPSolves=251 depRej=0 accRej=0 targeted=0 biased=25 elapsed=28.2 nonNeg=1
```

Worst residual across all prototype runs: 1.49e-15, against a target of 3.95e-13. All rays non-negative.

**Decision (maintainer, 2026-11-14, "Fix + linear (Recommended)")**: adopt the zero-objective fallback, with the linear schedule as the default (fastest full run, 22.1 s median). There is no sign retry on biased draws; it was not needed.
