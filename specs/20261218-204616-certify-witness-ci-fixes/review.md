# Review: Fix the two CI failures of the certified zero flux pull request

Base: `cf1f85328` (head of pull request #2744). CI ran the merge commit `876be440e`; the
local reproduction used it, then this branch. gurobi 11.0.3, MATLAB R2025a.

## What changed

| File | Change |
|---|---|
| `src/analysis/FBA/certifyFluxSigns.m` | An entry the correction moves outside its bounds by any amount is held, not clipped (FR-001); a model without rows certifies its nonzero entries (FR-012); one sentence in the help NOTE. |
| `test/verifiedTests/analysis/testFBA/testCertifyFluxSigns.m` | Seven hand-built cases and one error case (FR-009, FR-013); coverage exemption line 269 in the header. Existing assertions unchanged. |
| `test/verifiedTests/analysis/testThermo/testCycleFreeFlux.m` | `regularisedTol = 10*feasTol` for fluxes from the regularised problem: section (c), and section (i) for pdco when the exact-zero LP is not applied (FR-004). |

`cycleFreeFlux.m` is not changed (FR-006).

## Evidence (`verification/`)

| Check | Before | After |
|---|---|---|
| `testCertifyFluxSigns` by name | fails at line 130 (`tests-first.txt`) | passes (`tests-final.txt`) |
| `testCycleFreeFlux` by name | passes locally, residual 0.954 of its tolerance (`margins-first.txt`); fails on CI | passes; residual 0.095 of its tolerance |
| `testCheckModelProperties` (callers of `certifyFluxSigns`) | - | passes |
| Seed-3 witness (`trace-*.txt`) | infeasible, residual 8.39, 85 undecided | feasible, 8.2e-14, undecided only for |v| <= 7.9e-9 |
| Barrier witness, 20 seeds x Threads {1, 2, 4, default} | 16 of 80 infeasible | 0 of 80 |
| New cases on the previous function (`newcases-on-base.txt`) | overshoot case: all undecided; no-row case: class 0; test fails at line 107 | pass |
| Line coverage of `certifyFluxSigns` (`coverage.txt`) | 155 of 172 | 174 of 175 (line 269 exempt) |
| `checkcode` (`checks.txt`) | 1, 0, 3 | 0, 0, 3 |
| `known_defects.py --check` | up to date | up to date (1,039) |

Every tolerance-based assertion has its worst measured value within half its tolerance
(`margins-final.txt`). The exception is `norm(S*w, inf) <= certTol` (0.944), which is the
function's own feasibility test: it cannot fail when `witnessFeasible` holds.

## Residual risks

- The CI gurobi version is not visible. The barrier case still depends on the solver's output;
  80 runs varied it locally. The new hand-built case covers the defect without a solver.
- `testCycleFreeFlux`'s CI failure is reproduced by its margin, not by a local failure.
- The drop step still zeroes entries of any size in a row it cannot satisfy (open issue in
  `pr-note.md`).
- The submodule folders of this worktree are links to the main checkout; they are not part of
  the commit.

## Constitution notes

- The entry checks of the integration-branch section concern the fork's `develop` and
  `origin`; this branch is based on the pull request head, not on a local `develop`, and is
  delivered to the pull request head branch.
- Records describe the work only (FR-011).
