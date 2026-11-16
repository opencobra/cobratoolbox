# Quickstart: validating the LUSOL seed and the pooled completion

Run each check in a fresh `matlab -batch` process. `startup.m` initialises the main clone, so put this worktree's
`src` first on the path (`addpath(genpath('<worktree>/src'))`) and confirm `which greedyExtremeRayBasis`.

1. **Unit tests**, covering SC-003 to SC-006 and FR-014:
   - `testGreedyExtremeRayBasis`, which covers:
     - ecoli_core default: exact minimum 238, `status.lusolSeedKept = 6`;
     - Recon3T fixture: complete, 220 seeded, weight within the Gate 2 margin;
     - the no-LUSOL hook: one warning, complete;
     - reproduction parameters: bit for bit;
     - initialBasis precedence and right mode;
     - `'milp'` on ecoli: certified, 238.
   - Also `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis` and `testNullspaceAccuracyTarget`.
   - Then fast-mode `testAll` before (develop `1cf14bd32`) and after. No test that passed before may fail after.
2. **Benchmark** (SC-001, SC-002): `measurements/benchmark.m`, 5 seeds on Recon3T fullRankFR (full instance) and
   ecoli_core. It compares the new default with the reproduction settings P and D, and records:
   - weight, largest row and time;
   - LPs, seeds kept and residual.

   Expected:
   - the median time is at most 2 × the P median;
   - the median weight is at most the Gate 2 margin and strictly below seed + search (32,138);
   - ecoli_core is at 238.
3. **MILP mode on Recon3T**, one seed: record `globalMinimumCertified`, the weight and the wall time.
   This is informational; there is no time bound.
