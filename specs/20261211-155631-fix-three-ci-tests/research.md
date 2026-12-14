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

## R5: what the US4 messages show, and what they leave open (US5, 2026-12-12)

- **CI at `83a6d14cb`** (R2024b, gurobi 12.0, LP feasTol and optTol 1e-6):
  - fixture, P: size 11 x 72 as the reference, 149 entries in the support of only one, 6 rows
    differ, largest difference 0.333; rays found 11 and LP solves 11, both as the reference. Other
    rays, not rounding.
  - iDopaNeuroC: `Zpos` 105 x 1244, 2419 entries in the support of only one, 4 rows differ, largest
    difference 0.0169; `Z` identical; rays found 105, targeted objectives 7, rays rejected for
    dependence 35, all as the reference.
- **Experiments on the maintainer's machine** (R2025a, gurobi 11.0.3), on scratch copies of the
  function; the repository was not changed:

  | Change | Fixture P and D | iDopaNeuroC |
  |---|---|---|
  | gurobi `Method` -1, 0, 1, 2, 3, 4; `Threads` 1 | reference, max difference 1.1e-16 | not run |
  | every LP objective times (1 + e*u), u uniform in [-1, 1], e = 1e-15 to 1e-10 | reference | e = 1e-15: 1 row, 118 support entries, largest difference 0.5; e = 1e-13: 1 row, 991 entries; counts as the reference |
  | `Z` given to the orthogonal bias times (1 + e*u), e = 1e-16 to 1e-14 | reference | not run (bias off there) |
  | `MKL_CBWR` = AUTO, COMPATIBLE, SSE4_2, AVX, AVX2 | reference | not run |

  The bias basis is `orth(full(Z'))`, and `Z` has orthonormal columns: every singular value of `Z'`
  is 1 within 4.4e-16, so a 1e-15 change of `Z` rotates the basis by up to 0.797. The fixture's
  result does not depend on that rotation (row 3).
  *Corrected on 2026-12-13 (R6)*: that rotation was measured on `null(S')'`. Inside the function
  `Z` is the LUSOL basis, which is not orthonormal; perturbed as in row 3 its bias basis moves by
  1.1e-14 only, so row 3 did not test a rotation, and the fixture's result does depend on the bias
  basis.
- **Path**: no file under `test/`, `deprecated/`, `binary/` or the submodules has the name of a
  function `greedyExtremeRayBasis` or `findExtremePool` calls. The second copy of
  `greedyExtremeRayBasis.m`, under `specs/20261106-213424-greedy-basis-reconcile/verification/recorder/`,
  is not on the path (`initCobraToolbox` adds tutorials, papers, binary, deprecated, src, test).
- **Conclusion**:
  - iDopaNeuroC: some of its LPs have optima that a last-bit change moves to another vertex, with
    every count unchanged, as on CI. Its basis cannot be expected to match across MATLAB releases,
    BLAS libraries or solver versions; the counts can (they matched on CI). This is the reason the
    test already gives for leaving Recon3T out. Left to the maintainer (FR-015).
  - Fixture: robust here to all of the above, so its CI difference comes from gurobi 12, from
    R2024b, or from state an earlier test of the CI session leaves. Not separable here.
- **Decision** (maintainer, 2026-12-12: "go with the diagnostic commit to #2739"): on failure, rerun
  the call with `compareSolvers = {'gurobi'}`, the function's own record of every LP solved, and
  report the LP that first returns a different ray (plan D5). Measured here: the traced rerun returns
  the plain run's basis exactly (P: 11 LPs and 11 records; D: 61 LPs and 11 records of the search
  path), in about one second. The record's objective digest of LP 1 starts with `0.417022004702574`,
  the first value of `rand` after `rng(1, 'twister')`; no LP parameter differs from its default in a
  fresh session.
- **Alternatives**: run the single test in the CI image (needs access to the runner); install
  R2024b or gurobi 12 here (licence).

## R6: the cause of the fixture failure on CI (US6, 2026-12-13)

- **The US5 trace** (CI at `564c32156`, R2024b, gurobi 12): first ray that differs 5; its LP is
  OPTIMAL, accurate and independent, with an objective other than the one of LP 5 here; the first LP
  objective is the one here; the traced rerun reproduces the run; no LP parameter is changed. So the
  random stream, the solver and the session state are as here, and rays 1 to 4 are equal: the
  objective of LP 5 was built differently from the same inputs.
- **Mechanism**: with the orthogonal bias on (the default), the objective mixes in `g = Q*r`, with
  `r` from `randn` and `Q = orth(full(Z'))`, built once in `initOrthogonalBias`. `orth` returns the
  left singular vectors of an SVD, each defined up to its sign. The search uses the coordinates in
  `Q` directly, so a negated column changes `g`, the objective, and possibly the vertex.
- **Evidence** (`verification/us6/`): the objective of LP 5, rebuilt offline for each of the 2048
  sign patterns of the 11 columns, equals the CI objective within 2.78e-17 for one pattern only,
  columns 8 and 11 negated; a full run with those two columns negated gives the CI failure exactly
  (149 entries, 6 rows, 0.333, first ray 5, the same ray 5). Ruled out: entries of rounding size in
  the rays (none), a missing LUSOL on CI (first ray 3), rounding of `Z` (the bias basis is stable
  for the LUSOL basis).
- **The other uses**: the two `orth` calls of the pooled completion only project out and test rank,
  which no sign or rotation changes. `targetedObjective` uses the leading singular vector with the
  sign the SVD gives, and retries the opposite sign only when the vertex is dependent: the same
  defect. The iDopaNeuroC comparison runs with the bias off and reaches 7 targeted objectives; that
  this sign explains its CI failure (4 rows, counts equal) is likely but not shown: the experiment
  did not finish. R5 stands for it: a 1e-15 change of its objectives also moves it.
- **Decision** (maintainer, 2026-12-13: "ok, go on fix it and push it"): plan D6. QR with a positive
  diagonal for the bias basis: unique for a basis of full rank, so it depends on `Z` only, up to
  rounding (2e-16 to 6e-15 for the perturbations of `qstab.m`), and the fixture tolerates changes of
  that size (R5, rows 2 and 3 as corrected). The targeted direction oriented by its largest entry.
- **Alternatives**: keep `orth` and fix each column's sign by its largest entry: also removes the
  sign, but leaves a rotation where singular values coincide (the `null` basis has all of them equal
  to 1); compare only counts in the test: hides a result that changes between MATLAB releases.
- **Limit**: without LUSOL, `Z` itself comes from `null`, an SVD whose basis of the nullspace is
  arbitrary, and the rays can still differ between releases. Stated in the function header.
