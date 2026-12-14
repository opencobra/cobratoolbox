# Research: property checks, not reference bases, in the greedyExtremeRayBasis tests

Feature `20261214-121151-greedy-basis-property-tests`. Measurements on R2026a, gurobi (LP), local
`develop` at 25990cea6, with `research/probeProperties.m` (run by name in one MATLAB session).

## R1. What the oracle for non-negativity, accuracy and rank is

**Decision**: call `checkNullspaceBasis(model, Zpos, param)` with the same `model` and the same
`leftRight` as the `greedyExtremeRayBasis` call, and require `report.outcome == 'valid'` and
`report.rankB == size(Zpos, 1)` (left; columns for right) `== report.nullity`.

**Rationale**: it builds the operative matrix as `greedyExtremeRayBasis` does
(`internalStoichiometriMatrixLeftNullspace`, transpose for `'right'`), derives the acceptance
target with `nullspaceAccuracyTarget` (FR-003: the test and the function cannot drift apart), takes
the nullity from the same `getNullSpace` rank computation, and decides rank with `rank(full(B))`
below `maxElementsForSpectrum` (1e8 entries) and `getRankLUSOL` above. Its `outcome` already has the
precedence negative > rankDeficient > inaccurate > valid, so one call names the failed property
(FR-006). It is tested by `testCheckNullspaceBasis`.

**Alternatives considered**: assertions written in each test (`min`, `max(abs(L*N))`, `rank`):
duplicates the target derivation, which is what FR-003 forbids drifting from. Comparing with
`status.residualAbsolute`/`status.acceptanceTarget` only: trusts the function's own report of
itself, which a defect could corrupt along with the basis.

## R2. Non-negativity tolerance

**Decision**: none needed for `Zpos`; `checkNullspaceBasis` tests `all(B(:) >= 0)` exactly.

**Rationale**: in every configuration measured the smallest entry of `Zpos` is exactly `0`
(table below); the function clips rays at zero (coverage exemption note in the test header,
"rays are clipped at zero"). The entries of rounding size (down to 9.3e-33) that the spec's edge
case mentions are in `Z`, the floating-point basis, not in `Zpos`. `Z` is no longer compared with a
stored value (FR-001); it is not a non-negative basis and is not judged by these checks.

## R3. Measured verdicts of the three former reference configurations

| Configuration (as the test calls it) | rays | nullity | `checkNullspaceBasis` | min `Zpos` | extreme rays | largest support | extremality check | run 1 / run 2 (s) | run 2 = run 1 |
|---|---|---|---|---|---|---|---|---|---|
| bias off, ecoli_core, left | 5 | 5 | valid | 0 | 5/5 | 3 | 0.002 s | 0.1 / 0.2 | yes |
| bias off, ecoli_core, right (`S'`) | 5 | 5 | valid | 0 | 5/5 | 3 | <0.001 s | 0.2 / 0.2 | yes |
| reproduction, sparse fixture, P | 11 | 11 | valid | 0 | 11/11 | 56 | 0.001 s | 0.3 / 0.3 | yes |
| reproduction, sparse fixture, D | 11 | 11 | valid | 0 | 11/11 | 54 | 0.002 s | 0.5 / 0.4 | yes |
| reproduction P and D, right mode on `S'` (probe only) | 11 | 11 | valid | 0 | 11/11 | 56, 54 | <0.01 s | 0.3-0.4 | yes |
| iDopaNeuroC section 1b (105 x 1244) | 105 | 105 | valid | 0 | 105/105 | 1054 | 0.35 s | 2.8 / 2.6 | yes |

The bias-off calls (T003, read from `greedyBiasOffBaseline.mat` before its deletion): `ecoliLeft`,
seed 20261114, `leftRight = 'left'`, model `ecoli_core.S`; `ecoliRight`, seed 20261115,
`leftRight = 'right'`, model `ecoli_core.S'`; both recorded with gurobi, 5 rays each.

All seven run with `lusolSeed = 'off'` and `remainingDirections = 'search'`, so every ray is
an LP-search ray: FR-005 (option B) applies to all three sections.

**Consequence for SC-005**: the added work per section is one more seeded call (at most 2.8 s,
iDopaNeuroC) plus the checks (at most 0.35 s). See R7 for the baselines.

## R4. Extremality check (FR-005)

**Decision**: a test-local helper. For the operative matrix `Sop` (`m x n`, rows are the species of
the left nullspace) and each ray `r` as a row in left orientation, with support `s = r > 0`:
the ray is extreme iff `nnz(s) - rank(full(Sop(s, :))) == 1`, that is, the restriction of `Sop'`
to the support has a one-dimensional nullspace. Right mode is judged on `Sop = S'` and `R'`, as
`checkNullspaceBasis` does.

**Rationale**: it is the standard characterisation of an extreme ray of a pointed polyhedral cone
{x >= 0 : x'Sop = 0} (an elementary vector, minimal support). The support needs no tolerance
because `Zpos` is exactly zero off its support (R2). Dense `rank` is enough: the largest support,
1054 rows of iDopaNeuroC by 1244 columns, takes 0.35 s for all 105 rays together.

**Alternatives considered**: `getRankLUSOL` on the restriction: unneeded at these sizes, and dense
`rank` is what `checkNullspaceBasis` uses below 1e8 entries. Checking minimal support by LP: much
dearer and no stronger. Adding the helper to `src/`: a separate feature (FR-011).

## R5. Negative controls (FR-006, SC-003)

Built from the reproduction P basis (11 x 72, valid, all extreme), each violating one property:

| Control | Construction | Expected verdict |
|---|---|---|
| negative entry | one non-zero entry of row 1 set to `-1e-3 * max(row 1)` | `checkNullspaceBasis` outcome `negative` |
| residual too large | one ZERO entry of row 1 set to `1e-3 * max(row 1)` (stays non-negative; the residual grows far above the target) | outcome `inaccurate` |
| duplicate ray | row 2 replaced by row 1 | outcome `rankDeficient` |
| missing ray | last row removed | outcome `rankDeficient` |
| non-extreme ray | row 1 replaced by row 1 + row 2 (rank kept, support is the union) | `valid` by `checkNullspaceBasis`, rejected by the extremality helper |

The residual control must check the perturbed entry is in a species whose row of `Sop` is not zero
(otherwise `L*Sop` does not change); the plan picks the entry programmatically (the first zero of
row 1 whose `Sop` row is non-zero). Whether each control's outcome is exactly the one in the table
is checked in implementation; the requirement is that each is rejected, with a message naming the
property.

## R6. Inventory and classification of every exact comparison (FR-014)

Classes: **(a)** a supplied or checkpointed ray returned unchanged; **(b)** two runs in the same
session; **(c)** the value is fixed by a stubbed LP; **(d)** a computed ray compared only up to
positive scaling, where the cone leaves no other choice; **(x)** compares with a value stored from
another run: replaced (FR-001). Line numbers are those of 25990cea6.

`testGreedyExtremeRayBasis.m`:

| Line(s) | What is compared | Class | Action |
|---|---|---|---|
| 469 | `Zoff` vs `Zempty`, same seed, `compareSolvers` off vs `{}` | b | keep |
| 754, 763 | F1: supplied `[1 1 2]` returned | a | keep |
| 776 | F3: kept rows `B3(1:3,:)` returned | a | keep |
| 796, 817 | F2: first two rows equal the supplied `L0` | a | keep |
| 801-802 | F2: added ray, scaled to integers, is `[0 0 1 1 0 0]` or `[1 1 0 0 1 1]` | d | keep; add comment: `N2` has rank 3, nullity 3; the cone has exactly four extreme rays (the two moieties in `L0` and the two totals), so the one ray independent of `L0` is one of the two totals, up to scaling |
| 835 | F4: supplied `[1 1 0]` returned | a | keep |
| 837, 848 | F4: added ray, scaled, is `[0 0 1]` | d | keep; add comment: `S4 = [1;-1;0]`, the cone {w >= 0 : w1 = w2} has exactly the extreme rays (1,1,0) and (0,0,1), and (1,1,0) is supplied |
| 861, 865, 880 | right mode: supplied columns returned | a | keep |
| 882 | right mode F2: added column one of the two totals | d | keep; same comment as 801-802 (referenced) |
| 985 | supplied `[0 0 1 0]` survives a restart | a | keep |
| 1004 | kept supplied `[0 1]` returned | a | keep |
| 1065 | bias off: `isequal(Zpos, b.Zpos)`, `raysFound`, `nLPSolves` vs `greedyBiasOffBaseline.mat` | x | replace (property checks, extremality, determinism) |
| 1157 | sparse basis, same seed twice | b | keep |
| 1184 | supplied rows of the sparse fixture returned | a | keep |
| 1252 | supports of the LUSOL seed rows vs sign-definite columns of `getNullSpace` in the same session | b | keep |
| 1317 (+1320-1345) | reproduction P and D vs `greedyReproductionReference.mat`, counts, trace | x | replace (property checks, extremality, determinism) |
| 1353 | supplied rows returned | a | keep |
| 1360 | right mode returns the transpose of left, same session | b | keep |
| 1456 | MILP checkpoint `saved.Zpos` vs returned `Zpos`, same run | b | keep |
| 1533 | stubbed LP: `[0 0 1 0]` returned | c | keep |

Not basis comparisons, and not in scope: `nnz(Zpos)` against the minimum weight 238 of the sparse
fixture (l. 1143, 1373, 1395) is a property every minimum-weight basis shares, not a stored basis;
status index comparisons (l. 757, 773, 814, 1028) compare integers that the function's input fixes.

`testGreedyExtremeRayBasisResume.m`:

| Line(s) | What is compared | Class | Action |
|---|---|---|---|
| 99 | section 1b, `Zpos` and `Z` vs `greedyIDopaNeuroCLeftBaseline.mat` | x | replace |
| 101-103 | section 1b, `raysFound`, `nTargetedObjectives`, `raysRejectedForDependence` vs the baseline | x | replace by `raysFound == nullity` (FR-004) |
| 117, 120 | checkpointing on/off, same session; checkpoint file vs returned | b | keep |
| 122 | fingerprint vs `size(N)` | integer input | keep |
| 138 | complete seed returned unchanged | a | keep |
| 161 | kept seed rows at the top | a | keep |
| 174, 177 | partial checkpoint vs returned; resumed rows vs checkpoint | a/b | keep |
| 201, 203, 206 | right-mode checkpoint vs returned, resumed columns | a/b | keep |

The `sameBasisUpToRounding`/`basisDifference` self-tests (l. 1614-1618, 236-250) go with the
helpers (FR-010).

## R7. Baseline wall times (SC-005)

**Baseline (T001, `verification/baseline.txt`)**, R2026a, gurobi, fresh function cache, run by name
without `evalc`: `testGreedyExtremeRayBasisResume` 6.9 s, `testGreedyExtremeRayBasis` 124.6 s,
`testCheckNullspaceBasis` 1.0 s, all passed. SC-005 limits (as amended at Gate 3, +10% or +5 s whichever is larger): 11.9 s and 137.1 s.

The earlier failure was not reproduced. It is the wall-clock assertion `statusStrict.elapsedTime <
10 * maxNewBasisTime` (l. 274), outside this feature's scope; it failed once under `evalc` after
other MATLAB work in the session. Record of that run, for completeness:
Indicative only (research run with `evalc`, which VII-A rules out for the record; T001 re-measures):
R2026a, same session, after the probe: `testGreedyExtremeRayBasisResume` 6.1 s, passed;
`testGreedyExtremeRayBasis` 600.5 s, FAILED: "the time budget must bound a run that rejects every
candidate". That test passed on CI (R2024b) on 2026-12-14 at 8e8a66d63. T001 decides whether the
failure is pre-existing on this machine before any edit.

## R8. Helpers and files that become unused (FR-010)

**Decision**: delete from `testGreedyExtremeRayBasis.m` the local functions `sameBasisUpToRounding`,
`assertSameBasisControls`, `basisDifference`, `runEnvironment`, `reproductionTrace`,
`nonDefaultLPParameters`, `parameterValue`, `assertTraceControls`; from
`testGreedyExtremeRayBasisResume.m` `sameBasisUpToRounding`, `assertSameBasisControls`,
`basisDifference`, `runEnvironment`. Delete `greedyBiasOffBaseline.mat`,
`greedyReproductionReference.mat`, `greedyIDopaNeuroCLeftBaseline.mat` (no other user: `git grep`
outside `specs/` finds only the two tests). The generators under earlier features' `specs/`
folders stay untouched (historical record).

**Rationale**: dead test code with negative controls of its own would keep testing helpers nobody
calls. The `.mat` files are 2-40 KB each; their history stays in git.

## R9. Shared helper location

**Decision**: the property assertion (call `checkNullspaceBasis`, check outcome, rank, ray count,
and, for LP-search rays, extremality) is a local function at the end of EACH test file
(`assertValidBasis`), duplicated in the two files.

**Rationale**: the tests already keep local helpers per file (`sameBasisUpToRounding` is
duplicated today); a shared helper under `test/` would need a path convention the test suite does
not have for `verifiedTests/<category>/` helpers, and III-Naming is one test file per function.
About 25 lines each.

**Alternatives considered**: a helper file beside the tests (would be picked up as a script by
`testAll` if named `test*`, and needs a non-test name convention); a `src/` function (FR-011).

## R10. Section 1b without the reference

**Decision**: keep the iDopaNeuroC call, its skip without the papers submodule, and the
`nRestarts == 0` assertion's purpose rewritten: a restart makes the path depend on wall-clock time,
which breaks the same-session determinism check, so it stays as a precondition of that check. The
section's purpose becomes "absent resume/checkpoint options give a valid basis at genome scale,
reproducibly within a session", stated in the header (FR-012).

**Rationale**: the inertness of absent options was asserted against the release before them; with
no stored basis, inertness is shown by the options' absence giving a valid basis and by the
same-session determinism, and the resume/checkpoint sections (1, 2-8) already compare with- and
without-option runs in the same session (l. 117).
