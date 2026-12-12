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
