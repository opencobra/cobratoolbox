# Review: Fix the three tests still failing after #2738

Branch `20261211-155631-fix-three-ci-tests`, from `upstream/develop` at `e431755b2` (own branch and
pull request, maintainer, 2026-12-11).

## Impact

| Test | `develop` now | After |
|---|---|---|
| `testCheckThermodynamicConsistency` | CI runs a stale `src/` script of the same name, which stops with "Incorrect size(model.sense)" | the real test runs and passes; the script is kept, unchanged, in `deprecated/` |
| `testGreedyExtremeRayBasis` | fails everywhere but the recording machine: exact comparison of a floating-point basis | compared up to rounding; counts exact; negative controls |
| `testGreedyExtremeRayBasisResume` | the same, on iDopaNeuroC | the same |

No toolbox function changes.

## Verification

- **Test-first** (`verification/test-first.txt`): on the base, the two greedy tests fail with the
  CI messages, and the `src/` script, which `which -all` lists first, stops with the CI message.
  These runs used the branch of #2739, whose differences touch nothing these tests use; a queued
  run on the base itself was cancelled for lack of free memory.
- **Diagnosis** (`research.md`, R2): same sizes, rays, rows, supports and counts; differences at
  most 1.4e-15.
- **Fixed** (`verification/test-final.txt`): the three tests pass, run by name as CI runs them
  (`verification/runByName.m`). The reproduction section and the iDopaNeuroC comparison ran.
- **Path** (`verification/which.txt`): the real test resolves first.
- **checkcode** (`verification/checkcode.txt`): one pre-existing note, outside the edited lines.
- **Registry** (`verification/registry.txt`): the same output as the base, the three headers #2739
  fixes; with #2739 applied, `--check` passes, and this change applies on it without conflict.
- **Scope** (`verification/diff-scope.txt`): the rename and the two tests.

## Decisions

- **Deprecate, don't delete** (Principle II): the script moves to `deprecated/`, which sits below
  `test/` on the path.
- **Tolerance** (Principle III): 1e-12 times the largest reference entry, about 700 times the
  largest difference measured and about 1.7e7 times smaller than the smallest ray entry. The support
  counts entries above the tolerance only, because the iDopaNeuroC `Z` holds 954 rounding-size
  entries.
- **Coverage** (analyze C1, III-Coverage): the function under test is unchanged, and the tests make
  the same calls with the same arguments, so its executed lines are the same. The main test already
  documents its coverage exemptions. A coverage run here would also undercount, because this
  machine has no LUSOL.
- **Ronan's tests**: the pull request explains the change of comparison, so the author can ask for a
  bit-for-bit check in the recording environment instead.

## Out of scope

- Changing the CI runner to call tests by full path, or `initCobraToolbox` to keep `test/` above
  `src/analysis/thermo/`: the lasting fix to name shadowing, but it changes CI and the
  initialisation contract.
- `testBilinearDecomposition` has a same-name script in `src/analysis/topology/FR/`, and two tests
  have copies in `deprecated/`; all three resolve to the real test today.

## US4: a greedy reproduction failure says what differs (2026-12-12)

CI on #2739 at `3f6e70549` passed the thermodynamic test and still failed both greedy comparisons
(research R4). Nothing merged changes the code they run, and they had never run on CI before #2738;
the cause is in the CI environment or session, and the log does not say which.

- **Change**: both failure messages keep their first sentence and add what differs
  (`basisDifference`: sizes, or entries in the support of only one, rows beyond the tolerance, the
  largest difference and the tolerance), the counts with their reference values, and
  `runEnvironment()` (MATLAB release, gurobi version, LP `feasTol` and `optTol` in effect). What
  the checks accept is unchanged (FR-010).
- **Controls**: `assertSameBasisControls` also checks the description of each altered copy, and
  that the environment names the release, the gurobi version and the LP tolerances.
- **Verification** (`verification/test-us4.txt`): both tests pass by name; the descriptions of the
  altered copies of both references are recorded. `verification/describeAltered.m` carries the two
  new local functions byte for byte (checked by hash against both tests).
- **Coverage** (III-Coverage): every line of `basisDifference` and the normal path of
  `runEnvironment` run in the controls. Exemption: the `catch` and the `'unknown'` assignment of
  `runEnvironment` run only where the gurobi version cannot be read from its path; they only
  label the message.
- **Analyze** (US4 against spec, plan, tasks): FR-009 → T016, T017; FR-010 → T016, T017 (the
  comparisons are untouched); FR-011 → T016, T017 (controls); SC-006 → T019; SC-007 → after the
  push. No constitution conflict.
- **Next**: the next CI report of #2739 gives the difference and the environment. A different
  vertex or count points to the solver version (references per version, or a version guard: the
  test author's call); a larger numerical difference with the same support points to the
  tolerance; LP tolerances other than the defaults point to an earlier test of the suite.

## US5: a failed fixture reproduction traces the LP that diverged (2026-12-12)

CI at `83a6d14cb` (R2024b, gurobi 12.0, LP feasTol and optTol 1e-6) reported, through the US4
messages, other rays for the fixture (P: 149 support entries, 6 rows, largest difference 0.333,
counts equal) and four other rays for iDopaNeuroC (`Z` identical, counts equal). Research R5: the
iDopaNeuroC difference is reproduced in kind here by a 1e-15 change of the LP objectives, so that
basis cannot be expected to match across environments (left to the maintainer, FR-015); the fixture
does not move under any change available here, so gurobi 12, R2024b or the CI session remain.

- **Change** (`testGreedyExtremeRayBasis` only): the reproduction check is computed first; only on
  failure, the message appends `reproductionTrace`: a rerun with the same seed and
  `compareSolvers = {'gurobi'}` (the function's own record of each LP, which leaves the search
  unchanged), the first ray that differs, the records of the LPs that searched for it (status,
  residual, entries at a bound, accuracy, independence, objective digest), the digest of the first
  LP, that ray of the run as index:value pairs, whether the rerun returns the run's basis exactly,
  and the LP parameters not at their default. What the check accepts is unchanged (FR-013).
- **Controls** (`assertTraceControls`): reference altered in ray 3 → ray 3, record 3, reproduces;
  run altered in ray 1 → ray 1, record 1, its entries, does not reproduce; reference without its
  last ray → ray 11, record 11; `feasTol` set to 1e-7 → listed, then restored (and `onCleanup`);
  `parameterValue` of text, a scalar and a cell.
- **Verification** (`verification/test-us5.txt`): the test passes by name; the controls' traces
  and the objective digests of the 11 LPs of the P search on this machine are recorded, so that a
  CI trace can be compared with them: an equal digest at the diverging LP means the same LP gave
  another vertex (solver); a different digest means another objective (MATLAB release or session
  state); a listed parameter means an earlier test; "does not reproduce" means the run is not
  deterministic there. `verification/traceControls.m` carries the three new local functions byte
  for byte. `checkcode`: no new message.
- **Coverage** (III-Coverage): every line of `reproductionTrace`, `nonDefaultLPParameters`,
  `parameterValue` and `assertTraceControls` runs in the controls. Exemption: the line in the
  reproduction loop that appends the trace runs only when the reproduction fails.
- **Analyze** (US5 against spec, plan, tasks): FR-012 → T022; FR-013 → T022 (the check is
  computed before and unchanged); FR-014 → T022 (controls), T024; FR-015 → no task (unchanged by
  design); SC-008 → T024; SC-009 → after the push. No constitution conflict.

## US6: no sign left to the library (2026-12-14)

CI at `564c32156` gave the US5 trace: rays 1 to 4 as here, another objective at LP 5, the first LP
objective, the rerun and the LP parameters as here. Research R6: the basis of the orthogonal bias
came from `orth`, an SVD, and CI's MATLAB returned columns 8 and 11 with the opposite sign; with
those two columns negated this machine gives the CI failure exactly.

- **Change** (`greedyExtremeRayBasis`): the bias basis is the Q factor of a QR factorisation with a
  positive diagonal of R (unique for a basis of full rank); the targeted direction is always
  oriented so that its entry of largest magnitude is positive (before: only under the test hook),
  and the `canonical` argument is removed. Header: a paragraph on the change of numerical behaviour
  and on the limit without LUSOL. The two `orth` calls of the pooled completion are unchanged: they
  only project and test rank.
- **References** (`verification/us6/regenerateReferences.m`, `verification/test-us6.txt`): with the
  fix and the stored references, the fixture P and iDopaNeuroC comparisons fail, as expected (P: 9
  rows; iDopaNeuroC: 6 rows, `Z` and every count equal); D, which does not use the bias, still
  equals its reference. Recorded again, each after two identically seeded runs returned identical
  output: `ecoli.P` of `greedyReproductionReference.mat` (11 rays, 11 LP solves as before; 245
  non-zeros, before 250) and `Zpos` and `status` of `greedyIDopaNeuroCLeftBaseline.mat` (105 rays,
  7 targeted objectives, 35 rejections, no restart, as before). The comments of both tests say what
  each reference now is.
- **iDopaNeuroC**: orienting the targeted direction moved 6 of its rays with every count unchanged,
  the kind of difference CI showed (4 rays). That its CI failure had this cause is likely, not
  shown; R5's sensitivity (a 1e-15 change of the objectives moves a ray) remains, so the next CI
  run decides.
- **Verification**: after the regeneration `testGreedyExtremeRayBasis`,
  `testGreedyExtremeRayBasisResume`, `testNullspaceAccuracyTarget` and `testCheckNullspaceBasis`
  pass by name. `checkcode`: the function has the same five messages as before the fix; the tests
  none new. `known_defects.py --check`: up to date. The test comments were edited after the run
  (comment lines only); the tests were not run again.
- **Compatibility (II)**: a seeded run with the bias on, or one that reaches a targeted objective,
  can return another, equally valid, basis than the release before; `orthogonalBias = false`
  without a targeted objective is unchanged. No option, output or `status` field changes.
- **Coverage** (III-Coverage): not measured for this change (the maintainer's machine was busy).
  The QR lines run in every call with the bias on; the orientation lines run in every targeted
  objective (the fixture sections with `forceTargeted`, and iDopaNeuroC). Whether the line that
  negates the targeted direction runs in the test was not checked.
- **Not verified here**: SC-010's second half, the next CI run of #2739.
