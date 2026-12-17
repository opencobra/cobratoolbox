---
description: "Task list for feature 20261216-143300-certified-zero-flux (re-scoped; amendment 2)"
---

# Tasks: Certified zero entries in optimisation solutions

**Input**: Design documents from `specs/20261216-143300-certified-zero-flux/`

**Prerequisites**: plan.md, spec.md, research.md (R1–R16), data-model.md, contracts/zeroSolutionNoise.md, contracts/certifyFluxSigns.md, quickstart.md. Earlier task lists are in `superseded/` (`tasks.md` before the re-scope, `tasks-amendment1.md` before amendment 2).

**Tests**: required (constitution III). Tests use exact asserts for zeros and classifications and tolerance asserts for residuals, and never compare against stored vectors. Run tests by name, narrowest first: `testSolutionNoiseZeros` → `testBasicSolution` → `testCertifyFluxSigns` → `testCycleFreeFlux` → `testCheckModelProperties`; then the full testAll. Evidence goes in `FD/verification/` and is written from captured console output, not a diary. Run `clear functions; rehash` before every run.

**Organization**: by user story (spec.md):
- US1 (P1): solver-layer noise zeros. It is the foundation the others rely on.
- US2 (P1): exact zeros in `cycleFreeFlux`.
- US3 (P1): certified nonzero signs per reaction, and basic (vertex) solutions on request, with the gurobi method labels fixed. Split in two phases: the solver part (before US2, which uses it) and the certificate.
- US4 (P1): certified signs in the thermo callers.
- US5 (P2): the toolbox-wide change, measured and explained.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an incomplete task)
- **[Story]**: US1–US5

## Path Conventions

- `FD` = `specs/20261216-143300-certified-zero-flux`
- `SV` = `src/base/solvers`
- `TF` = `src/analysis/thermo/thermoFBA`
- `OCT` = `src/analysis/thermo/optCardThermo/optCardThermo.m`
- `FTS` = `src/analysis/thermo/findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m`
- `TS` = `test/verifiedTests/base/testSolvers`
- `TT` = `test/verifiedTests/analysis/testThermo`
- `CMP` = `test/verifiedTests/reconstruction/testCheckModelProperties/testCheckModelProperties.m`
- `TFC` = `test/verifiedTests/analysis/testFASTCORE`
- `VK` = `~/drive/sbgCloud/projects/variationalKinetics/repo`
- Line numbers are those of develop at 513df9744. Re-locate by the quoted text, since earlier edits shift them.

---

## Phase 1: Setup (baselines; no src or test edits)

- [X] T001 Run `FD/verification/loopResidue.m` (R2026a, gurobi). Write `FD/verification/loop-residue-before.txt` with the MATLAB release, gurobi version and feasTol. Expect regularised residue between 4.7e-7 and 5.1e-6, and 0 for `'lp'`.
- [X] T002 [P] Write and run `FD/verification/baselineThermo.m`. It runs `checkModelProperties` on `test/models/mat/ecoli_core_model.mat` with `rng(0)`, and on the loop model (built as in `loopResidue.m`) with seeds 1–5. It saves `rxns`, `thermoFluxConsistentRxnBool`, `thermoFwdFluxConsistentRxnBool`, `thermoRevFluxConsistentRxnBool`, and the e_coli_core FBA `solution.full` (gurobi, and mosek if installed), plus the gurobi `solution.lpmethod` for `Method` −1…5 (showing the current labels), to `FD/verification/thermo-before.mat`. This is evidence only, not committed if over 1 MB. Summarise it in `FD/verification/ecoli-before.txt`.
- [X] T003 [P] On `test/models/mat/Recon3DModel_301.mat`:
  - run `findThermoConsistentFluxSubset` with the params `checkModelProperties.m:458–472` uses, with `rng(0)`, and record the counts (thermo consistent, forward, reverse) and wall time in `FD/verification/recon3d-before.txt`;
  - time FBA (`optimizeCbModel`, gurobi) 5 times and record the median in `FD/verification/solver-overhead-before.txt`.
- [X] T004 [P] Run the full testAll in fast mode (research R10): `global CBT_TEST_MODE; CBT_TEST_MODE='fast'`, with `COBRA_CI` unset, `initCobraToolbox(false)`, then `runTestSuite()`, without `testAll.m` and its `input()` prompt. Write the per-test pass/fail/skip and times to `FD/verification/testall-before.txt`, and name the solvers used.
- [X] T005 [P] Run `mcp__matlab__check_matlab_code` on every src file in the plan's Edit list, and record the messages in `FD/verification/checkcode-before.txt`.
- [X] T006 [P] Run `testCycleFreeFlux`, `testCheckModelProperties`, `testFASTCC`, `testLP10` and `testFindSparseMode` by name, and record the results in `FD/verification/baseline-tests.txt`. They must all pass before any edit; otherwise stop and report the failure as pre-existing (III-Defects).

---

## Phase 2: Foundational — solver-layer noise zeros (US1; blocks US2 and US3)

**Goal**: every optimal LP/QP/MILP/MIQP solution reports solver noise as exact zeros (FR-001 to FR-004).

**Independent Test**: `testSolutionNoiseZeros` passes for every available solver.

### Tests for User Story 1

- [X] T007 [US1] Write `TS/testSolutionNoiseZeros.m` with a header in the repository's test format (Purpose, Function under test, Tier, Coverage exemptions, Known defects, Authors). Use `prepareTest('needsLP', true)`; the QP and MILP sections are skipped when no such solver is present. Sections (research R8):
  - **(a) Direct helper.** On a hand-built LP (3 rows, 6 columns, coefficients 1 to 100) with a known optimum x*, give `zeroSolutionNoise` x* + δ, with δ on entries free in the optimal face and |δ_j|·a_j ≤ feasTol. Assert those entries `== 0`, the others bit-identical (`isequal`), and the contract guarantees 2 and 3.
  - **(b) Jointly needed entries.** Three entries of 0.6e-6 in one equality row, each needed: at least one is kept, and the row moves by at most feasTol.
  - **(c) Bounds.** A variable with lb = 2e-7 > 0 is not zeroed.
  - **(d) Integers.** A vartype 'I' entry is not zeroed.
  - **(e) Inequalities.** Moving a row into the interior is allowed; making a violation worse is not.
  - **(f) Errors.** `verifyCobraFunctionError` for a dimension mismatch and for a non-finite x.
  - **(g) End to end.** For each available solver, run `solveCobraLP`, `solveCobraQP` and `solveCobraMILP` on the hand-built problems. Assert:
    - `solution.zeroNoise.applied`;
    - the FR-001 conditions on `solution.full`;
    - `abs(solution.obj - (c'*x + 0.5*x'*F*x)) <= optTol*max(1,abs(solution.obj))`;
    - `solution.stat == 1`.
  - **(h) Switch off.** `zeroNoise = 0` gives `solution.zeroNoise.applied == false`.
  - **(i) Non-optimal.** An infeasible LP is returned unchanged and `applied` is false.

  Run it and confirm it fails, since the function does not exist yet.

### Implementation for User Story 1

- [X] T008 [US1] Implement `SV/zeroSolutionNoise.m` to contracts/zeroSolutionNoise.md and research R2:
  - a COBRA help header;
  - `exist`/`isfield` for optional fields (VII-D);
  - sparse throughout: `a = full(max(abs(A),[],1))'` with all-zero columns set to 1;
  - restoration by descending row effect, ties broken by index, with incremental updates;
  - error identifiers `COBRA:zeroSolutionNoise:dimension` and `COBRA:zeroSolutionNoise:nonFinite`.

  Run sections (a)–(f) of `testSolutionNoiseZeros`.
- [X] T009 [US1] Register `zeroNoise`:
  - in `SV/param/getCobraSolverParams.m`, add `valDef.zeroNoise = 1;` with a comment, next to `feasTol`/`optTol`, and to the help text;
  - in `SV/param/getCobraSolverParamsOptionsForType.m`, add `'zeroNoise'` to the LP, QP, CLP, MILP and MIQP lists.

  Check that `parseSolverParameters('LP')` returns `zeroNoise = 1`, and that `'zeroNoise', 0` is accepted per call.
- [X] T010 [US1] In `SV/solveCobraLP.m`, after `x`, `f`, `stat` are known and before the slack block at lines 1554–1569: if `stat == 1`, `problemTypeParams.zeroNoise` is set and x is non-empty, call `zeroSolutionNoise` with the problem in the interface's form (`A`, `b`, `csense`, `lb`, `ub`, `c`), using `problemTypeParams.feasTol` and `.optTol`. Then:
  - set `f = f + c'*(xNew - xOld)`;
  - recompute any slack the solver returned as `b - A*x` on rows that are not 'E';
  - assign `solution.zeroNoise` (with `applied = false` otherwise). The `cplex_direct` path assigns its solution separately: apply the helper there too if it returns a `full` vector; the `mps` path returns no solution and is skipped (analyze L2).

  Add the parameter and the field to the help text, with the behaviour-change note (FR-013).
- [X] T011 [P] [US1] In `SV/solveCobraQP.m`, call the helper with `F` before the objective recomputation (lines 1125–1176), so `obj`, `objLinear` and `objQuadratic` reflect the zeroed vector. Add `solution.zeroNoise` and help text.
- [X] T012 [P] [US1] In `SV/solveCobraMILP.m` (lines 476–499), call the helper with `vartype`, update `x`, `xCont` and `f` (by c'Δx), and set `solution.zeroNoise`. Add help text.
- [X] T013 [P] [US1] In `SV/solveCobraMIQP.m` (lines 328–337), do the same as T012, with the quadratic objective change. Add help text.
- [X] T014 [US1] Run `testSolutionNoiseZeros` by name for every available solver (gurobi, mosek, glpk) until it passes, and save `FD/verification/test-us1.txt`. Re-run `testCycleFreeFlux` and `testCheckModelProperties` unchanged, and record any change in `FD/verification/test-us1-neighbours.txt`. A change found here is resolved in US2/US3 or in T031.

**Checkpoint**: the one rule is live and on by default.

---

## Phase 3: User Story 3 (solver part) — basic solutions on request, solution type, gurobi labels (P1)

**Goal**: FR-017, FR-018, FR-020 (research R15, R16). Needed by US2 (the exact-zero LP requests a basic solution).

**Independent Test**: `testBasicSolution` passes for every available LP solver.

### Tests for User Story 3 (solver part)

- [X] T015 [US3] Write `TS/testBasicSolution.m` (repository test header; `prepareTest('needsLP', true)`; solver-specific sections skipped when the solver is absent). Problem: e_coli_core FBA via `buildOptProblemFromModel`, and a 3×6 hand-built LP. Sections:
  - **(a) solutionType everywhere.** For every available LP solver, `solution.solutionType` is one of 'basic', 'interior', 'unknown'; glpk/dqqMinos → 'basic'; pdco → 'interior'.
  - **(b) gurobi.** `Method` 2, `Crossover` 0, `basicSolution` 1 → 'basic', and `solution.basis.vbasis` present; same without `basicSolution` → 'interior'.
  - **(c) mosek.** `basicSolution` 1 → 'basic'; `basicSolution` 0 → 'interior' (develop's preference kept). Develop-equality of the vector is checked in T034 against the T002 baseline, not here.
  - **(d) unavailable.** pdco (if installed) with `basicSolution` 1 → `verifyCobraFunctionError` with `COBRA:solveCobraLP:basicSolutionUnavailable`.
  - **(e) gurobi labels.** For `Method` ∈ {−1,0,1,2,3,4,5}: `solution.lpmethod` equals 'automatic', 'primal simplex', 'dual simplex', 'barrier', 'concurrent', 'deterministic concurrent', 'deterministic concurrent simplex'; and the `lpmethod` names 'AUTOMATIC', 'PRIMAL', 'DUAL', 'BARRIER', 'CONCURRENT', 'DETERMINISTIC_CONCURRENT' give the matching labels.

  Run it and confirm (b)–(e) fail.

### Implementation for User Story 3 (solver part)

- [X] T016 [US3] Register `basicSolution`: `valDef.basicSolution = 0;` with a comment and help text in `SV/param/getCobraSolverParams.m`; add `'basicSolution'` to the LP list only in `SV/param/getCobraSolverParamsOptionsForType.m`. Check `parseSolverParameters('LP')` returns it.
- [X] T017 [US3] In `SV/solveCobraLP.m`, when `problemTypeParams.basicSolution` is 1 (research R15): gurobi — set `gurobiParam.Crossover = -1` if it is 0; mosek — set `MSK_IPAR_INTPNT_BASIS` to `'MSK_BI_ALWAYS'` and pass the prefer-basic option to `parseMskResult`; ibm_cplex/cplexlp/tomlab_cplex/cplex_direct — set barrier crossover to automatic if it is −1; glpk, dqqMinos, quadMinos, lp_solve — nothing; every other solver — `error('COBRA:solveCobraLP:basicSolutionUnavailable', ...)` naming the solver, raised before the solve. Help text for the parameter.
- [X] T018 [US3] In `SV/mosek/parseMskResult.m`, add an optional input (name-value or a field of an options struct, checked with `exist`/`isfield`, VII-D) that prefers `res.sol.bas` when it exists with an optimal or near-optimal status; default preference unchanged. Report which solution was used (`'bas'`/`'itr'`) as an extra output used by T019. Update its help text.
- [X] T019 [US3] In `SV/solveCobraLP.m`, set `solution.solutionType` after the solve (research R15 rules) on every path that assigns a solution, including `cplex_direct`; in `solveCobraQP.m`, `solveCobraMILP.m`, `solveCobraMIQP.m` set it to `'unknown'`. Help text in all four.
- [X] T020 [US3] Replace the gurobi label mapping at `SV/solveCobraLP.m:918–940` with one that reads the effective `gurobiParam.Method` (default −1) and uses Gurobi's numbering (research R16); unknown values → 'unknown'. Run `testBasicSolution` by name until it passes and save `FD/verification/test-us3-solver.txt`.

**Checkpoint**: callers can ask for and check vertex solutions.

---

## Phase 4: User Story 2 — exact zeros in `cycleFreeFlux` (P1)

**Goal**: FR-005 to FR-007.

**Independent Test**: with the 9 loop sizes, LOOP1–3 are exactly 0 and ‖Sv − b‖∞ ≤ feasTol.

### Tests for User Story 2

- [X] T021 [US2] Probe the fallback (research R9). Write `FD/verification/fallbackProbe.m` and run it with inputs off steady state by 1e-4 (both directions) and with a min-sense positive objective. Record which inputs, if any, make the exact-zero LP infeasible in `FD/verification/fallback-probe.txt`. This is done before T022, so T022(d) can use the input it finds.
- [X] T022 [US2] Add sections to `TT/testCycleFreeFlux.m` (loop model as in `FD/verification/loopResidue.m`, same `prepareTest` requirements):
  - **(a) Loop.** L ∈ {0, 1e-8, 1e-6, 1e-4, 1e-3, 5e-3, 1e-2, 1, 100}. Assert `all(v(4:6) == 0)`, `v(3) > 0`, `norm(S*v-b,inf) <= feasTol`, bounds within feasTol, and `exactZeroInfo.applied`.
  - **(b) Forced.** LOOP1 lb = 0.5: v(4) ≥ 0.5 − feasTol and the constraints hold.
  - **(c) Switch off.** `exactZero = false`: `applied == false`.
  - **(d) Fallback.** With the input from T021: `applied == false`, the warning identifier `COBRA:cycleFreeFlux:exactZeroFallback` is caught with `lastwarn` after the call (not suppressed), and Vthermo equals the `exactZero = false` call exactly. If T021 found no such input, leave (d) out and record it.
  - **(e) Two vectors at once.** A 1×2 `exactZeroInfo`, each column checked.
  - **(f)** `relaxBounds = true`.
  - **(g)** `approach = 'lp'`: `applied == false`, with exact zeros.
  - **(h)** The two-output call still works.
  - **(i) Basic solution (FR-019).** With gurobi, `exactZeroInfo.basic` is true; with a solver that has no basis (pdco, if installed) the call succeeds, `basic` is false, and no error escapes.

  Run it and confirm (a) fails before T023.

### Implementation for User Story 2

- [X] T023 [US2] In `TF/cycleFreeFlux.m`:
  - add `param.exactZero` (default true) to the help text and defaults, with the behaviour-change note;
  - add the optional third output `exactZeroInfo` (1×k), preallocated;
  - pass `exactZero` to `computeCycleFreeFluxVector` in the serial loop at lines 256–312. The parallel branch, which errors "not fully supported", stays unchanged.
- [X] T024 [US2] In `computeCycleFreeFluxVector`, after a regularised solution with stat 1 or 3 and before line ~996, build and solve the exact-zero LP (research R5):
  - **Variables and objective**: `[v; x]`, `min 1'x`.
  - **Rows**: steady state; coupling if enforced; the objective condition relaxed by feasTol·|c0'v0| in the correct direction; ±v − x ≤ 0.
  - **Bounds**: those of the QP, with internal entries fixed at 0 where `v_qp_j == 0` or |v_qp_j| ≤ feasTol — except where the bounds exclude zero. This rule only chooses the support (analyze L1): `min 1'x` removes larger loop residue left in the support, and a support that is too small only causes the fallback, whose frequency `exactZeroInfo` records.
  - **Solve**: `solveCobraLP` with `basicSolution` = 1 (FR-019); on `COBRA:solveCobraLP:basicSolutionUnavailable`, catch it (keeping `ME.stack` for the record), solve again without the request, and set `exactZeroInfo(i).basic = false`; otherwise `basic = strcmp(solution.solutionType,'basic')`. On stat 1 or 3, return `full(1:n)`. Otherwise return the QP result and emit `warning('COBRA:cycleFreeFlux:exactZeroFallback', ...)` naming the vector index and `origStatText`.
  - **Record**: fill `exactZeroInfo`.
  - **Leave alone**: the existing QP/LP rows and known defects 1–3. Catch blocks keep `ME.stack` (VII-C).
- [X] T025 [US2] Update the coverage-exemption line numbers and the summary paragraph in the `TT/testCycleFreeFlux.m` header. Run `testCycleFreeFlux` by name until it passes, and save `FD/verification/test-us2.txt`. Re-run `loopResidue.m` and save `FD/verification/loop-residue-after.txt` (SC-002).

---

## Phase 5: User Story 3 (certificate) — per-reaction certified signs (P1)

**Goal**: FR-016, SC-008 (research R14).

**Independent Test**: `testCertifyFluxSigns` passes.

### Tests for User Story 3 (certificate)

- [X] T026 [US3] Write `test/verifiedTests/analysis/testFBA/testCertifyFluxSigns.m` (repository test header; `prepareTest('needsLP', true)`). Sections:
  - **(a) Vertex witnesses.** e_coli_core, gurobi (skipped if absent), random objectives (5 reactions, `randn`, seeds 1–3), solved with default gurobi settings: `report.nUndecided == 0`, `max(margin(signClass==1 | signClass==-1)) <= 1e-10`, every nonzero entry certified with its own sign.
  - **(b) Barrier witnesses.** `Method` 2, `Crossover` 0, `zeroNoise` 0: `report.correctedFlux` meets the rows and bounds to `certTol` and has the same sign as v on every certified entry; every undecided entry has `abs(v(j)) <= feasTol`.
  - **(c) Hand-built.** Forced by bounds (lb = 2 > 0) → +1 with `nForcedByBounds` 1; an entry needed only through a row violated by 1e-7 with no free partner → undecided; an active coupling row is respected; a rank-deficient support (two identical columns) still certifies.
  - **(d) Errors.** `COBRA:certifyFluxSigns:dimension`, `COBRA:certifyFluxSigns:nonFinite`.

  Run it and confirm it fails (function absent).

### Implementation for User Story 3 (certificate)

- [X] T027 [US3] Implement `src/analysis/FBA/certifyFluxSigns.m` to contracts/certifyFluxSigns.md and research R14 (COBRA help header with the class codes; sparse Q-less `qr` on the support columns, `lsqr` fallback; `exist`/`isfield` for optional inputs; error identifiers). Return the corrected vector as `report.correctedFlux` (contract). Run `testCertifyFluxSigns` by name until it passes; save `FD/verification/test-us3-certificate.txt`.
- [X] T028 [P] [US3] Time `certifyFluxSigns` on the Recon3D FBA vector from T003 (median of 5) against the FBA solve; record in `FD/verification/certify-cost.txt` (SC-008, at most 10%).

---

## Phase 6: User Story 4 — certified signs in the thermo callers (P1)

**Goal**: FR-008 and FR-009.

**Independent Test**: the loop model gives LOOP1–3 infeasible for 5/5 seeds with 0 undecided entries; sub-ε bounds are excluded without error; `certifySigns = false` restores develop's tests.

### Tests for User Story 4

- [X] T029 [US4] Add sections to `CMP`:
  - **(a) Loop model, seeds 1–5.** `checkModelProperties(model, 0)`: `thermoFluxConsistentRxnBool` is false for LOOP1–3 and true for R1, EX_A and EX_D; every thermo-consistent reaction is flux consistent; and, calling `findThermoConsistentFluxSubset` directly with the same params, `nnz(model.thermoUndecidedRxnBool) == 0`.
  - **(b) Sub-ε bounds.** Loop model plus an internal reaction R2: A→D with bounds [0, 5e-6], which cannot reach ε. Call `findThermoConsistentFluxSubset` with `param.epsilon = 1e-5` (as `checkModelProperties` sets it). Assert that it returns without error, that R2 is not reported thermodynamically consistent, and that R1 still is. This documents the known limitation (FR-009).
  - **(c) Switch.** `param.certifySigns = false` on the loop model returns the same logical outputs as develop's `v > 0` / `v < 0` applied to the same cycle-free vector (computed in the test).
  - **Header.** Add a known-defect entry: SEVERITY limitation; internal reactions whose bounds cannot reach `param.epsilon` are never tested for thermodynamic consistency; `optCardThermo` lines 792–794 and similar.

  Run it. Record in `FD/verification/test-us4-before.txt` which sections pass before T030; (b) is expected to pass, because it documents existing behaviour.

### Implementation for User Story 4

- [X] T030 [US4] Thermo callers (research R6, R14):
  - In `FTS`: add `param.certifySigns` (default true; help text with the behaviour-change note). At lines 470–476, when true, call `certifyFluxSigns(model, solution.v, struct('feasTol', feasTol))` and set forward/reverse from `signClass == 1` / `== -1`; store `signClass == 2` (restricted to `model.SConsistentRxnBool`) as `model.thermoUndecidedRxnBool` in the returned `model` (third output; documented in the help text), and print its count at printLevel > 0. The same applies to `solution.vUnrepaired` at lines 474–476 when present. When false, keep `v > 0` / `v < 0`.
  - In `OCT`: at line 1524, when `param.certifySigns` (default true) is set, `nonZeroFluxBool = signClass == 1 | signClass == -1` from `certifyFluxSigns`; otherwise the existing `abs(solution.v) >= param.epsilon`. Leave the bound tests (lines 792–794, 968–970, 1110–1112, 1303–1305) and `bl`, `bu`, `lbz`, `lbr` unchanged (analyze H1). Correct both help-text descriptions of `epsilon` (lines 77 and 408) to "minimum flux imposed on active reactions and on the production of present metabolites; reactions whose bounds cannot reach it are not tested. A modelling threshold: it no longer decides what is nonzero (see certifySigns)."
- [X] T031 [US4] Run `testCheckModelProperties` by name until it passes, and save `FD/verification/test-us4.txt`. Re-run `FD/verification/baselineThermo.m` and save `FD/verification/ecoli-after.txt`. Compare with T002: if the e_coli_core thermo set changed, explain each reaction (SC-004). The loop model must be infeasible for 5/5 seeds with 0 undecided (SC-003).

---

## Phase 7: User Story 5 — the toolbox-wide change, measured (P2)

**Goal**: FR-011, SC-005, SC-006.

- [X] T032 [US5] Run the full testAll in fast mode as in T004, and save `FD/verification/testall-after.txt`. Write `FD/verification/testall-diff.md` with every transition (pass→fail, fail→pass, changed skip). For each pass→fail:
  - if an assertion relied on noise, correct it in that test file, record the file, the line and the reason in testall-diff.md, and re-run that test by name;
  - otherwise it is a regression: fix it in the feature's src scope, or stop and report it at Gate 3.

  Repeat until no unexplained transition remains.
- [X] T033 [P] [US5] Re-run T003 and save `FD/verification/recon3d-after.txt` (counts; the time ratio must be at most 1.25) and `FD/verification/solver-overhead-after.txt` (FBA median of 5; overhead at most 5%, SC-006). If a limit is exceeded, report it and do not hide it.
- [X] T034 [US5] SC-007 and SC-009: write and run `FD/verification/sc007.m`. With `changeCobraSolverParams` setting `zeroNoise` to 0 for LP, QP, MILP and MIQP, `basicSolution` 0, `exactZero = false` and `certifySigns = false`, the loop-model and e_coli_core results must equal `thermo-before.mat`: logicals with `isequal`, and `solution.full` within 1e-12 (the same computation). Save `FD/verification/sc007.txt`, then restore the parameters.

---

## Phase 8: Polish, records and cross-cutting

- [X] T035 [P] FR-014: add known-defect entries in the III-Defects header format:
  - in `TFC/testFASTCC.m`, add a "Known defects documented" section with two entries: reactions whose bounds exclude zero but lie below `0.99*epsilon` never enter the consistent set (wrong-result; trigger: Harvey `Diet_EX_vitd3[d]`, `Diet_EX_adpcbl[d]`; lines 122, 180); and the noise allowance `0.99*epsilon` is absolute whatever the coefficient scale (limitation);
  - in `TFC/testLP10.m`: adaptive scaling sets the threshold to 10·min(v(K)) and can put the support test at noise level, giving models that are inconsistent although each sparse mode is optimal (wrong-result);
  - in `TFC/testFindSparseMode.m`: the support test `abs(v) >= 0.99*epsilon` at line 71 (limitation).

  Do not edit the functions. Regenerate `test/known-defects.md` with `python3 .github/scripts/known_defects.py`, and record the counts before and after in `FD/verification/known-defects.txt`.
- [X] T036 [P] Write `FD/follow-up-fastcc.md` (research R7): the proposed fastcc/LP7/LP10/findSparseMode changes, the evidence (Harvey exploration E9–E14, the adaptive-scaling result), the tests (`ME_matrix_GlcAer_WT`, a multi-model set), and coordination with the rFASTCORMICS developers. Include no correspondence text, names or contact details.
- [X] T037 [P] FR-012: write `VK/requests/from-cobratoolbox/REQ-004-solveCobraCLP-zero-noise.md` in the REQ-003 format (research R11: the rule, cone membership, the `zeroNoise` parameter, acceptance). Do not commit in that repository; report it to the maintainer.
- [X] T038 [P] Run `mcp__matlab__check_matlab_code` on every edited or new src and test file, and save `FD/verification/checkcode-after.txt`. There must be no new messages compared with T005, and none in the new files.
- [X] T039 [P] Draft `FD/verification/pr-description.md`. It covers:
  - the behaviour changes and their switches (FR-013);
  - the relationship to PR opencobra#2742 (FR-015, research R13);
  - the zero / certified nonzero / undecided classes and the per-reaction margin, with the e_coli_core measurement;
  - `basicSolution` and `solutionType`, and the finding that mosek LP results are interior-point solutions by default;
  - the gurobi `solution.lpmethod` label fix (FR-020);
  - the loop-residue table before and after;
  - the testAll comparison summary;
  - the Recon3D counts and time;
  - pointers to the follow-up note and to REQ-004.
- [ ] T040 Run quickstart.md end to end, and confirm every SC-001 to SC-010 has its evidence file. (Not run end to end, 2026-12-17: the PR was requested first; evidence files exist for SC-001 to SC-010, several measured before the last fixes, see the receipt.)
- [ ] T041 Report the files edited, the checks run, pass/fail, and any unverified behaviour (e.g. T021/T022(d)). Create the receipt in `FD/agent-runs/<UTC-timestamp>-certified-zero-flux/implementation-receipt.md` with the constitution's sections, with the actual final user-facing completion response copied verbatim into `Final response`. Point `FD/human-loop.md` at it.

---

## Dependencies & Execution Order

### Phase Dependencies

- Phase 1 (T001–T006): before any edit. T004 (testAll, ~30 min) and T003 (Recon3D) are the long ones.
- Phase 2 (US1, T007–T014): after Phase 1. Blocks everything after it: the exact-zero LP and the tests run through the solver interfaces.
- Phase 3 (US3 solver part, T015–T020): after Phase 2 (same files as T010–T013). Blocks US2, whose exact-zero LP requests a basic solution.
- Phase 4 (US2, T021–T025): after Phase 3.
- Phase 5 (US3 certificate, T026–T028): after Phase 2; independent of US2, so it can run in parallel with Phase 4 (different files). T028 needs T003.
- Phase 6 (US4, T029–T031): after Phases 4 and 5.
- Phase 7 (US5, T032–T034): after Phases 2–6.
- Phase 8: T035–T037 can run any time after Phase 1. T038–T041 come last.

### Within Each Story

Write the tests first and confirm they fail; then implement; then run the tests by name.

### Parallel Opportunities

- Phase 1: T002, T003, T004, T005 and T006 run in separate sessions. RunMat is not used here, and MATLAB sessions are limited by memory, not by a process cap.
- US1: T011, T012 and T013 edit different files once T008–T010 are done.
- Phase 4 (US2, `cycleFreeFlux` and its test) and Phase 5 (certificate, new files) in parallel.
- Phase 8: T035, T036, T037, T038 and T039.

## Parallel Example: User Story 1

```text
After T010 (solveCobraLP wired):
  T011 solveCobraQP  |  T012 solveCobraMILP  |  T013 solveCobraMIQP
then T014 runs testSolutionNoiseZeros for every solver.
```

## Implementation Strategy

### MVP First

Phases 1–2 (US1): the one rule in the solver layer. This makes the zero class exact for every caller; claims of nonzero need US3. Validate with `testSolutionNoiseZeros` and the neighbouring tests (T014).

### Incremental Delivery

1. US1: solver-layer rule.
2. US2: exact zeros in `cycleFreeFlux`, which fixes the loop residue at its source.
3. US3: basic solutions on request, solution type, gurobi labels; then the per-reaction certificate.
4. US4: certified signs in the thermo callers.
5. US5: testAll comparison and performance evidence.
6. Records: known defects, follow-up note, REQ-004, PR text, receipt.

## Notes

- MATLAB rules: no evalc (VII-A), warnings visible (VII-B), `ME.stack` (VII-C), no nargin (VII-D).
- Commit only when the user asks. Do not commit in the variationalKinetics repository.
