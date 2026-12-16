# Implementation receipt: 20261214-121151-greedy-basis-property-tests

## Prompt

`/speckit-implement` (no arguments), after Gate 2 ("Fix findings, then approve") of the human loop,
for `specs/20261214-121151-greedy-basis-property-tests/tasks.md` (T001-T029).

## Final response

I've rewritten the greedyExtremeRayBasis tests so they no longer compare the returned basis with one stored from another run. They now check properties every valid basis has, and all 29 tasks are done. Locally (R2026a, gurobi) all three tests pass. They haven't run on CI yet, which is the half of SC-001 still open.

**What the tests check now**

The three sections that compared with a stored basis (bias off, the earlier releases' search settings, and iDopaNeuroC) now call one helper, `assertValidBasis`, which checks four things:
- `checkNullspaceBasis` finds the basis valid: non-negative, every ray within the accuracy target the function itself certifies against, and full rank.
- The number of rays, the rank, the nullity and `raysFound` all agree.
- Every ray is an extreme ray of the cone. That holds in all three sections, because every ray there comes from the LP search, which the function documents as extreme.
- Two calls with the same seed in one session return identical bases.

**What else changed**
- **Negative controls:** five deliberately broken copies of a basis each fail for their own reason: a negative entry, a ray outside the accuracy target, a duplicated ray, a missing ray, and a ray that isn't extreme.
- **Rays the function is given:** supplied, checkpointed and resumed rays are still compared exactly, and those comparisons are untouched.
- **F2 and F4:** these still compare a computed ray with named values. A comment now explains why that's legitimate there: I enumerated both cones, and given the supplied rays they leave no other choice, so the check is only up to positive scaling.
- **Deleted:** the three reference files, and the 12 helper functions that existed only to compare with them.
- **Any LP solver:** the rewritten sections no longer require gurobi. glpk still can't run the search, as the test's known-defects entry already says.

**Results** (logs in `specs/20261214-121151-greedy-basis-property-tests/verification/`)

| Test | Before | After |
|---|---|---|
| `testGreedyExtremeRayBasisResume` | 6.9 s, passed | 10.5 s, passed |
| `testGreedyExtremeRayBasis` | 124.6 s, passed | 121.5 s, passed |
| `testCheckNullspaceBasis` | 1.0 s, passed | 1.0 s, passed |

- **Another valid basis passes (SC-004):** a permuted, positively rescaled copy of each returned basis also passes.
- **Static checks:** Code Analyzer reports nothing new, and the known-defects check is unchanged (1037 defects).
- **Scope:** nothing under `src/` changed.

**Decisions and deviations**
- **SC-005 amended at Gate 3:** the Resume test grew by 3.6 s, about 2.7 s of it from the second iDopaNeuroC call the determinism check needs. You chose to keep that check, so SC-005 is now "+10% or +5 s, whichever is larger".
- **Earlier local failure:** a research run had `testGreedyExtremeRayBasis` fail its wall-clock check ("the time budget must bound a run that rejects every candidate"). It didn't happen again in any of the five later runs. It's a timing-sensitive check outside this feature's scope.

**Where things stand:** the work is committed on branch `20261214-121151-greedy-basis-property-tests`, not pushed. SC-001 is met only once CI (R2024b, gurobi 12) passes both tests on a pull request to opencobra/cobratoolbox.

Want me to push the branch to your fork, rmtfleming/cobratoolbox, and open a pull request to opencobra/cobratoolbox?

## Diff summary

Against `develop` at 25990cea6 (code; Spec Kit artifacts in this folder not listed):

| File | Change |
|---|---|
| `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m` | bias-off and reproduction sections rewritten to property checks + same-session determinism; 5 negative controls; F2/F4 comments (FR-014); 8 helpers removed; `assertValidBasis` added (396 lines changed) |
| `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m` | section 1b rewritten (properties, determinism, restart precondition); header Purpose rewritten; 4 helpers removed; `assertValidBasis` added (232 lines changed) |
| `test/verifiedTests/analysis/testTopology/greedyBiasOffBaseline.mat` | deleted |
| `test/verifiedTests/analysis/testTopology/greedyReproductionReference.mat` | deleted |
| `test/verifiedTests/analysis/testTopology/greedyIDopaNeuroCLeftBaseline.mat` | deleted |
| `CLAUDE.md`, `.specify/feature.json` | Spec Kit plan pointer and active feature |

No file under `src/`.

## Tests

R2026a, gurobi, run by name with `verification/runByName.m` (no `evalc`):

- Baseline (T001): Resume 6.9 s, main 124.6 s, checkNullspaceBasis 1.0 s, all passed.
- Final (T026, fresh function cache): Resume 10.5 s, main 121.5 s, checkNullspaceBasis 1.0 s, all passed.
- Intermediate: US1 (7.4 s / 120.7 s), US2 (122.5 s), US3 (9.8 s / 121.6 s), all passed.
- T007 smoke, T013 SC-004 (permuted/rescaled), T015 negative-control messages, T019 diff review,
  T025 checkcode (no new message), T027 known_defects (identical), T028 scope: all as recorded in `verification/`.
- Not run: CI (R2024b, gurobi 12), R2025a.

## Unresolved issues

- SC-001 on CI pending a PR.
- `testGreedyExtremeRayBasis` l. 274 (`elapsedTime < 10 * maxNewBasisTime`) is wall-clock sensitive; it
  failed once locally under load during research (not reproduced in five later runs). Out of scope.

## Other information

SC-005 amended at Gate 3 (see spec.md Clarifications). The MCP MATLAB session's diary records nothing;
verification logs of interactive runs are the captured console output.
