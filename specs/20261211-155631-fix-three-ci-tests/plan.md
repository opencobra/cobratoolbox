# Implementation Plan: Fix the three tests still failing after #2738

**Branch**: `20261211-155631-fix-three-ci-tests` | **Date**: 2026-12-11 | **Spec**: [spec.md](spec.md)
**Base**: `upstream/develop` at `e431755b2`. Own branch and pull request (maintainer, 2026-12-11).

## Summary

1. **US1**: move the stale script `src/analysis/thermo/thermoFBA/testCheckThermodynamicConsistency.m`,
   unchanged, to `deprecated/_additionalTests/testThermo/`. The real test then resolves first.
2. **US2**: in the two greedy tests, compare the stored reference bases with a local helper,
   `sameBasisUpToRounding`, instead of `isequal`. The integer counts stay exact. Each test gets a
   negative control: copies of the reference that differ by one entry beyond the tolerance, or by
   one entry of the support, must fail the helper.
3. **US3**: corrected text for the "Not fixed here" section of #2739, in `pr-note.md`.

## Technical Context

- **Language**: MATLAB R2025a, through the memory-capping launcher (`MATLAB_SAFE`).
- **Solver**: gurobi 11.0.3 on the maintainer's machine; the references were recorded with gurobi
  13.0.3 on R2026a.
- **Testing**: the tests are run by name, as CI runs them: `cd(CBTDIR/test)` and
  `runScriptFile([name '.m'])` (`test/runTestSuite_Actions.m`), through a driver in
  `verification/runByName.m`.
- **Line endings**: the two greedy tests are LF; the moved script keeps its bytes.
- **Scope**: one file moved, two test files edited, no toolbox function changed.

## Constitution Check

- **I (correctness)**: no algorithm changes. The comparisons stay strict enough to detect another
  vertex, other rays or another search path (research R2, and the negative controls).
- **II (compatibility)**: the stale script is deprecated, not deleted: it moves to `deprecated/`
  unchanged, so a script that runs it by name still finds it.
- **III (testing)**:
  - floating-point comparisons use a justified tolerance (R2), as this principle requires; the
    integer counts and the supports above the tolerance stay exact;
  - test-first: the three tests fail by name on the base, and pass after;
  - coverage: no function under test changes; the helper's branches are all executed by the
    positive comparison and the negative controls.
- **IV (solver)**: no solver code is touched. The gurobi-only guard of the reproduction section
  stays.
- **V / VI (scope, gate)**: three files, from this spec, plan and tasks, under `/speckit-implement`.
- **IX (placement)**: retired code goes to `deprecated/`, next to the other retired thermo tests in
  `deprecated/_additionalTests/testThermo/`.
- **X (single source)**: the registry is not edited; `known_defects.py --check` must still pass.
- **XI (dependencies)**: none added.
- **Privacy**: the staged diff is scanned before the commit.

Gate: **PASS**, with no violations.

## Design

### D1: the stale script (US1)

`git mv src/analysis/thermo/thermoFBA/testCheckThermodynamicConsistency.m
deprecated/_additionalTests/testThermo/testCheckThermodynamicConsistency.m`, with no content
change (R1).

**Check**: after `initCobraToolbox`, `which('testCheckThermodynamicConsistency', '-all')` lists the
file under `test/verifiedTests/` first.

### D2: the comparison helper (US2)

A local function at the end of each greedy test (local functions in scripts are supported since
R2016b, and both tests already run as scripts):

```matlab
function same = sameBasisUpToRounding(A, B)
% true when A and B have the same size, the same support (entries larger than tol in
% magnitude) and every entry within tol, with tol = 1e-12 * max(1, max(abs(B(:))))
```

- **`testGreedyExtremeRayBasis`, line 1298**: `isequal(Zpos, expected.Zpos)` becomes
  `sameBasisUpToRounding(Zpos, expected.Zpos)`. `raysFound` and `nLPSolves` stay `==`.
- **`testGreedyExtremeRayBasisResume`, line 77**: `isequal(ZposD, reference.Zpos) && isequal(ZD,
  reference.Z)` becomes the helper on both. `nRestarts`, `raysFound`, `nTargetedObjectives` and
  `raysRejectedForDependence` stay exact.
- **Negative controls** (SC-004), next to each comparison, on a copy of the reference:
  - one non-zero entry increased by 10 × tol: the helper returns false;
  - one non-zero entry set to zero: the helper returns false;
  - one zero entry set to 10 × tol: the helper returns false;
  - a different size: the helper returns false.
- **Comments and messages**: the failure messages stay unchanged. The section titles and comments
  that say "bit for bit" say "up to rounding", with the tolerance and why (FR-006). The Resume
  header line about `isequal` keeps its meaning for copied vectors and gains one sentence on the
  stored baseline.

### D3: the record of #2739 (US3)

`pr-note.md` of this feature gives the replacement for the "Not fixed here" section of #2739. The
maintainer pastes it, because the pull request is open and is edited on GitHub.

### D4: say what differs on failure (US4, added 2026-12-12)

CI at `3f6e70549` still fails both greedy comparisons; its image runs gurobi 12, and its log holds
only the message. Two local functions are added to each greedy test, next to
`sameBasisUpToRounding`:

```matlab
function text = basisDifference(A, B)
% how the basis A differs from the reference B, with the tolerance of sameBasisUpToRounding:
% 'size 11x72, reference 11x70' when the sizes differ; otherwise the number of entries in the
% support of only one, the number of rows with a difference beyond tol, the largest difference
% and tol
function text = runEnvironment()
% 'MATLAB <release>, gurobi <version>, LP feasTol <v>, optTol <v>'; the version from
% getCobraSolverVersion('gurobi', 0), 'unknown' when empty or when it throws; the tolerances from
% getCobraSolverParams('LP', ...), the global values the LP solves use (research R4)
```

- **`testGreedyExtremeRayBasis`**: the message keeps "ecoli, P: the reproduction settings must
  give the release's output bit for bit." and appends `basisDifference(Zpos, expected.Zpos)`,
  `raysFound` and `nLPSolves` with their reference values, and `runEnvironment()`. The assert
  becomes `assert(cond, '%s', message)`, so the text is not read as a format.
- **`testGreedyExtremeRayBasisResume`**: the message keeps "absent options do not reproduce the
  basis of the code before them (iDopaNeuroC)" and appends the difference for `Zpos` and for `Z`,
  `raysFound`, `nTargetedObjectives` and `raysRejectedForDependence` with their reference values,
  and `runEnvironment()`.
- **Negative controls** (`assertSameBasisControls`): for each altered copy, `basisDifference` must
  name its difference: "reference" in the size case, one support entry for the removed and added
  entries, and a largest difference above the tolerance for the changed value. The unchanged copy
  gives zero support entries and zero rows.
- The comparison itself is unchanged (FR-010). The message is built whether or not the check fails;
  this costs one pass over a 105 x 1244 matrix.
- **Coverage**: every line of `basisDifference` runs in the controls. The `unknown` branch of
  `runEnvironment` runs only where the version cannot be read; it is a documented exemption
  (III-Coverage), recorded in `review.md`.

### D5: trace the LP that diverged (US5, added 2026-12-12)

The US4 messages show other rays on CI for the fixture, which nothing on the maintainer's machine
reproduces (research R5). Three local functions are added to `testGreedyExtremeRayBasis` only:

```matlab
function text = reproductionTrace(model, options, expectedZpos, failedZpos)
% reruns greedyExtremeRayBasis(model, options) after rng(1, 'twister'), with
% options.compareSolvers = {'gurobi'} (status.pairedComparison: one record per LP of the search,
% with the rays held, gurobi status, residual, entries at a bound, accuracy, independence and an
% objective digest); finds the first row k where failedZpos and expectedZpos differ beyond the
% tolerance of sameBasisUpToRounding (k = the common height + 1 when the common rows agree); and
% reports: k; the records with k - 1 rays held (at most three); the digest of the first record;
% row k of failedZpos as index:value pairs; whether the rerun returns failedZpos exactly; and
% nonDefaultLPParameters()
function text = nonDefaultLPParameters()
% the LP parameters (getCobraSolverParamsOptionsForType('LP')) whose global value differs from the
% default, as 'name = value', or 'none'
function text = parameterValue(value)
% a parameter value as text: characters as they are, a numeric or logical scalar with %g,
% anything else as its class and size
```

- **The reproduction loop**: the options struct is built once per configuration; the check is
  computed first; only when it fails is `' Trace: '` plus `reproductionTrace(...)` appended to the
  message; then `assert(reproduced, '%s', reproMessage)`. The first sentence and the US4 details
  stay (FR-012). The acceptance is unchanged (FR-013).
- **The record is inert**: `compareSolvers` re-solves nothing for the nominated solver; with only
  gurobi listed, each LP is solved once, as without it (measured, research R5).
- **Negative controls** (`assertTraceControls(model, options, Zpos, referenceZpos)`, called after
  `assertSameBasisControls`, with the P options and the P basis of this run):
  1. reference with ray 3 altered: the trace names ray 3, an LP with 2 rays held, "reproduces";
  2. the run with one entry of ray 1 altered: the trace names ray 1 and an LP with 0 rays held,
     and, since the rerun returns the unaltered basis, "does not reproduce";
  3. reference without its last ray, the run unaltered: the trace names ray 11 (common height + 1);
  4. `feasTol` changed to 1e-7 with `changeCobraSolverParams`: `nonDefaultLPParameters` lists
     `feasTol`; restored at once (and by `onCleanup`); then 'none';
  5. `parameterValue` of a character vector, a scalar and a cell.
- **Coverage**: every line of the three functions runs in the controls. The one line that appends
  the trace inside the reproduction loop runs only when the reproduction fails; it is a documented
  exemption (III-Coverage), recorded in `review.md`.
- **iDopaNeuroC**: unchanged (FR-015).

### D6: no sign left to the library (US6, added 2026-12-13)

Research R6. In `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`:

- **`initOrthogonalBias`**: `Q = orth(full(Z'))` becomes

  ```matlab
  [Q, R] = qr(full(Z'), 0);
  flip = diag(R) < 0;
  Q(:, flip) = -Q(:, flip);
  ```

  `Z` is a basis of the nullspace (full row rank), so the QR factorisation with a positive diagonal
  is unique and `Q` spans the same subspace as before. The other two `orth` calls (pooled
  completion) only project and test rank, which no sign changes: unchanged.
- **`targetedObjective`**: the direction is always oriented (largest-magnitude entry positive; the
  lowest index among entries within 1e-8 of the largest, so that rounding does not pick between
  tied entries), then multiplied by `firstSign` (1 unless the test hook sets it). The `canonical`
  argument and `canonicalDirection` are removed; the header and the hook's description say so.
- **Compatibility (II)**: outputs stay valid bases, accepted by the same rule. With the bias on, or
  when a targeted objective is used, the rays found may differ once from the previous release on
  the same machine; before, they already differed between MATLAB releases. Stated in the function
  header's history and in the PR.
- **References**: after the fix, run the three greedy tests by name; regenerate only the stored
  references whose comparison fails (`greedyReproductionReference.mat`,
  `greedyIDopaNeuroCLeftBaseline.mat`), with a generator kept in `verification/`, and update the
  test comments that say which code recorded them.
- **Coverage**: the changed lines run in the fixture sections (bias on) and in the targeted
  sections of the test (hook `forceTargeted`); recorded in `review.md`.

### Verification

1. **Test-first** (`verification/test-first.txt`): on the base, the three tests run by name fail,
   with the CI messages.
2. **Fixed** (`verification/test-final.txt`): the three tests run by name pass.
3. **Path** (`verification/which.txt`): `which -all` after `initCobraToolbox`.
4. **Registry**: `python3 .github/scripts/known_defects.py --check` exits 0.
5. **US4** (`verification/test-us4.txt`): both greedy tests pass by name, and the descriptions of
   the altered copies of both references, with `runEnvironment()`, are printed and recorded.
6. **Scope** (`verification/diff-scope.txt`): `git diff --stat upstream/develop -- src test
   deprecated` lists the move and the two tests.
7. **US5** (`verification/test-us5.txt`): `testGreedyExtremeRayBasis` passes by name; the traces of
   the controls are printed and recorded, with the objective digests of the P search on this
   machine, so that CI's digest can be compared with them.

8. **US6** (`verification/test-us6.txt`): the three greedy tests and the two callers' tests pass by
   name; the experiment that reproduces the CI failure is recorded (`verification/us6/`).

## Project Structure

```text
specs/20261211-155631-fix-three-ci-tests/
├── spec.md, plan.md, research.md, quickstart.md, tasks.md, review.md, pr-note.md
├── checklists/requirements.md
├── verification/   (runByName.m, test-first, final, which, scope)
└── agent-runs/<stamp>-implement/implementation-receipt.md
```

No `data-model.md` or `contracts/` are written: the feature changes no interface.

## Delivery

- Commit as the maintainer, without a co-author line.
- Push the branch to `origin`.
- Give a prefilled pull request link to `opencobra/cobratoolbox:develop`: the title and a short
  summary first, then each defect, its impact, and the code before and after.

## Complexity Tracking

None.
