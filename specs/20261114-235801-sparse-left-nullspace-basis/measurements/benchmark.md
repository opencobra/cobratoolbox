# T013: benchmark (partial)

## Recon3D (SC-007): met

Internal S, left nullity 251, gurobi, 5 seeds (log `results/20261114-sparse-left-nullspace-basis/research/bench-recon3d.log`):

| | Aim off | Aim on (defaults) |
|---|---|---|
| Median weight | 41,781 | 34,569 (-17%) |
| Median time | 25.5 s | 44.2 s (1.73x) |

All complete, accurate (worst residual about 4e-14 against target 3.95e-13) and non-negative. The raw-Harvey
baseline (T003) was running alongside.

## Prepared Harvey (SC-001, SC-005): NOT met

`benchmarkSparse('harvey', 20261115, 28800)`, aim on, default parameters, gurobi. Started 2026-11-15T12:09Z
alone; the log is `results/.../research/bench-harvey.log`.

| Rays | Aim on: time (s) | Baseline T001: time (s) |
|---|---|---|
| 2,000 | 5,218 | — |
| 2,200 | 6,914 | 28,800 (ended at 2,200) |
| 2,212 | 9,608 | — |
| 2,213 | 16,263 | — |

- **Ending**: the process received SIGTERM at 25,163 s (19:09Z) while at 2,213 / 2,215. That is before `maxTime`
  and before the run's own `timeout` (31,000 s); the sender is unknown. The exchange pass never ran.
- **Weight**: the last checkpoint (16:40Z) holds 2,213 rays, `nnz(Zpos)` = **448,093**, largest row 48,217, median
  row 5. The baseline had 112,547 at 2,200 rays. The aim makes the Harvey basis about 4x heavier.
- **Diagnostics**: 159 warnings "Dual optimality condition in solveCobraLP not satisfied" from anchored LPs
  (residual up to about 3e-4 against optTol 1e-6).
- **Verdict**: SC-001 (complete within 8 h) is not shown, and the weight goal fails on Harvey. Per tasks.md T013,
  this goes to the maintainer with options, with no silent tuning.

## Raw Harvey with the aim on (US1 scenario 2): not run

Held pending the maintainer's decision on the Harvey result.
