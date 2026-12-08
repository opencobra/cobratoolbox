# R1 tail baseline: unmodified greedyExtremeRayBasis on Recon3D

- Code: develop `bb0bdafd9` (before any edit). MATLAB R2026a Update 3, gurobi 13.0.3. Script: `research/tailBaseline.m`.
- Model: `Recon3DModel_301_xomics_input_VK_withL.mat` (variationalKinetics data), `internalStoichiometriMatrixLeftNullspace = 1`, left nullity 251.
- Tail run: `initialBasis` = first 225 rows of that seed's full basis; seed + 1000.

```
# greedyExtremeRayBasis on Recon3D (develop bb0bdafd9), gurobi, 26.1.0.3276743 (R2026a) Update 3
FULL seed=20261114 outcome=complete rays=251/251 nLPSolves=296 accRej=0 depRej=45 targeted=9 escalations=9 restarts=0 elapsed=32.4
TAIL seed=20261114 kept=225 outcome=complete rays=251/251 nLPSolves=86 accRej=0 depRej=60 targeted=12 escalations=12 elapsed=14.1
FULL seed=20261115 outcome=complete rays=251/251 nLPSolves=291 accRej=0 depRej=40 targeted=8 escalations=8 restarts=0 elapsed=30.2
TAIL seed=20261115 kept=225 outcome=complete rays=251/251 nLPSolves=66 accRej=0 depRej=40 targeted=8 escalations=8 elapsed=13.0
FULL seed=20261116 outcome=complete rays=251/251 nLPSolves=316 accRej=0 depRej=65 targeted=13 escalations=13 restarts=0 elapsed=32.0
TAIL seed=20261116 kept=225 outcome=complete rays=251/251 nLPSolves=86 accRej=0 depRej=60 targeted=12 escalations=12 elapsed=15.7
FULL seed=20261117 outcome=complete rays=251/251 nLPSolves=301 accRej=0 depRej=50 targeted=10 escalations=10 restarts=0 elapsed=33.2
TAIL seed=20261117 kept=225 outcome=complete rays=251/251 nLPSolves=81 accRej=0 depRej=55 targeted=11 escalations=11 elapsed=14.1
FULL seed=20261118 outcome=complete rays=251/251 nLPSolves=301 accRej=0 depRej=50 targeted=10 escalations=10 restarts=0 elapsed=32.6
TAIL seed=20261118 kept=225 outcome=complete rays=251/251 nLPSolves=71 accRej=0 depRej=45 targeted=9 escalations=9 elapsed=13.9
```

Medians: full run 301 LP solves and 32.4 s; tail run (26 rays) 81 LP solves (66-86) and 14.1 s. The analysis is in research.md R1.
