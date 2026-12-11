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

### Verification

1. **Test-first** (`verification/test-first.txt`): on the base, the three tests run by name fail,
   with the CI messages.
2. **Fixed** (`verification/test-final.txt`): the three tests run by name pass.
3. **Path** (`verification/which.txt`): `which -all` after `initCobraToolbox`.
4. **Registry**: `python3 .github/scripts/known_defects.py --check` exits 0.
5. **Scope** (`verification/diff-scope.txt`): `git diff --stat upstream/develop -- src test
   deprecated` lists the move and the two tests.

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
