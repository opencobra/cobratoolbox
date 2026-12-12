# Research: Fix the three tests still failing after #2738

Measured on the maintainer's machine: MATLAB R2025a Update 1, gurobi 11.0.3, branch base
`e431755b2`.

## R1: why CI runs the stale thermodynamic script

- **Finding**:
  - `test/runTestSuite_Actions.m` collects `verifiedTests/**/test*.m`, then calls
    `runScriptFile([file ext])` with the file name only, so MATLAB runs the first file of that name
    on the path.
  - `initCobraToolbox` adds `src/` and then `test/`, and later re-adds `src/analysis/thermo/**` (to
    remove its `new` folders). That puts `src/analysis/thermo/thermoFBA/` above `test/`.
  - `which('testCheckThermodynamicConsistency', '-all')` lists the `src` script first. Run on its
    own, it stops with "Incorrect size(model.sense)", the CI message.
  - The real test, added on 2026-11-25 (`a2b7cf102`), only calls `prepareTest()`: its function is
    quarantined. It passes when run by path.
- **Decision**: move the script, unchanged, to `deprecated/_additionalTests/testThermo/`.
- **Rationale**: Principle II prefers deprecation to deletion. `deprecated/` is added before `src/`
  and `test/`, so it sits below both. Two existing duplicates confirm it:
  `testConfigureSetupThermoModelInputs` and `testMinCardinalityConservationRelaxationVector` resolve
  to `test/verifiedTests/` before their copies in `deprecated/`.
- **Alternatives**:
  - delete the script: against Principle II;
  - rename the real test: renames a test other features refer to, and leaves a trap for the next
    test of that folder;
  - change the runner to call tests by full path, or `initCobraToolbox` to keep `test/` on top:
    the right long-term fix, but it changes CI and the initialisation contract (Principle II).
    Out of scope.
- **Other duplicates**: `testBilinearDecomposition` (one copy in `src/analysis/topology/FR/`) and two
  copies in `deprecated/` resolve to the real test. No change.

## R2: the greedy reproduction checks

- **Finding**: the runs differ from the references only by rounding:

  | Run | Size | Rays | LP solves | Rows in the same order | Largest difference |
  |---|---|---|---|---|---|
  | ecoli, P | 11 × 72 | 11 = 11 | 11 = 11 | yes | 4.2e-17 (4 rows) |
  | ecoli, D | 11 × 72 | 11 = 11 | 61 = 61 | yes | 0 |
  | iDopaNeuroC `Zpos` | 105 × 1244 | 105 = 105 | — | yes | 1.4e-15 (9 rows) |
  | iDopaNeuroC `Z` | 105 × 1244 | — | — | yes | 0 |

  iDopaNeuroC also matches on `nRestarts` (0), `nTargetedObjectives` (7) and
  `raysRejectedForDependence` (35). The references were recorded on R2026a with gurobi 13.0.3.
- **Magnitudes of the references**:
  - `Zpos` (ecoli P, D, iDopaNeuroC): the smallest non-zero entry is 2.8e-3, 0.14 and 1.68e-5; the
    largest is 0.5, 3 and 0.5;
  - iDopaNeuroC `Z`: the largest entry is 10.2, and 954 non-zero entries are below 1e-12, down to
    9.3e-33. These are rounding noise, and the same on this machine, but another machine may
    produce them differently.
- **Decision**: compare with `tol = 1e-12 * max(1, max(abs(B(:))))`. The bases must have the same
  size, the same support (the entries larger than `tol`) and every entry within `tol`. The integer
  counts stay exact.
- **Rationale**:
  - the tolerance is about 700 times the largest difference observed (1.4e-15), so it covers
    rounding from another release, BLAS or solver version;
  - it is about 1.7e7 times smaller than the smallest ray entry (1.68e-5), so another vertex, which
    changes the entries at the scale of the rays and their supports, still fails;
  - support above the tolerance, not the exact zero pattern, because the noise entries of `Z` would
    otherwise make the check depend on the machine again;
  - the counts (rays, LP solves, restarts, targeted objectives, rays rejected) are integers and
    detect a different search path exactly.
- **Alternatives**:
  - regenerate the references on another machine: they would then fail on Ronan's;
  - skip the sections outside the recording environment: hides the check on every other machine,
    including CI;
  - compare the supports and counts only: drops the check on the values.

## R3: the other exact comparisons in these tests

- **Finding**:
  - the other `isequal` checks in `testGreedyExtremeRayBasisResume` compare two runs of the same
    session (checkpoint against the returned basis, supplied vectors kept unchanged). They are
    deterministic on one machine, and the header explains why they are exact;
  - the section at line 1041 of `testGreedyExtremeRayBasis` compares with a stored baseline
    (`greedyBiasOffBaseline.mat`) and passes on this machine.
- **Decision**: keep them as they are (spec, Edge Cases). If CI reports one later, the same helper
  applies.

## R4: the CI failures after the fix (US4, 2026-12-12)

- **Finding**:
  - CI on #2739 at `3f6e70549` (2026-12-11): 1234 passed, 2 failed, the two greedy comparisons,
    with the same messages. The thermodynamic test passed. The CI image runs gurobi 12
    (`.github/workflows/testAllCI_step1.yml` mounts the licence for `gurobi1200`), and its log holds
    only the message.
  - These checks have run on CI only since #2738. Before it, `develop` (`0980528a4`, #2737, 1264
    tests, no greedy failure) had a 1101-line `testGreedyExtremeRayBasis` without the reproduction
    section, and no `testGreedyExtremeRayBasisResume` or reference files. They came with the fork
    commits of 2026-11-09 to 2026-11-16 (`1bfdba30c`, `d9f80f07d`). The fork's own CI runs were all
    skipped (no runner), so the CI reports of #2738 (2026-12-09) and #2739 are their only CI runs,
    and they failed in all three.
  - Nothing merged since changes the code these tests run: `greedyExtremeRayBasis`, `getNullSpace`,
    `getRankLUSOL`, `checkNullspaceBasis`, `nullspaceAccuracyTarget`, `src/base/solvers/`,
    `initCobraToolbox.m` and `test/testAll.m` are identical between the fork side of #2738
    (`e431755b2^2`) and `3f6e70549`.
  - So the difference is between the CI run and the recording or local runs, in one of:
    the gurobi version (12 on CI, 13.0.3 for the references, 11.0.3 here); the MATLAB release; or
    the state an earlier test of the same suite session leaves. On the last: the LP solves of
    `greedyExtremeRayBasis` take `feasTol` and `optTol` from the global LP parameters. The two tests
    that sort earlier and change LP parameters were read: `testOptimizeCbModel` restores the solver
    state and clears new globals; `testPhenotypePhasePlane` leaves `primalOnly` false, which does
    not change the primal solution. No leak was found, but the suite was not run here.
- **Decision**: the failure messages report what differs (size, support, rows, largest
  difference, counts) and the run's MATLAB release, gurobi version and LP `feasTol`/`optTol`
  (plan D4), so the next CI run tells these causes apart.
- **Alternatives**: run the 1267-test suite here (hours, and gurobi 11 would still differ from CI);
  install gurobi 12 here (needs a licence for that version).
