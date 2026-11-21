---

description: "Task list for running testAll under RunMat with optSolver_gurobi and optSolver_mosek"
---

# Tasks: Run testAll under RunMat with optSolver_gurobi and optSolver_mosek

**Input**: design documents in `specs/20261115-173718-runmat-testall-optsolver/` (spec, plan, research R0-R8,
data-model, contracts, quickstart).

**Tests**: required by the spec (FR-015, SC-003, SC-004). Order: baselines, then MATLAB-side tests before solver
code, then the harness, then the requests.

**Working rules for every task**:
- **Edit only** the files listed in plan.md's Project Structure, plus this feature directory.
- **In other repositories**, add only `requests/from-cobratoolbox/REQ-NNN-<slug>.md` files and leave them
  uncommitted (FR-016).
- **MATLAB checks**: each runs in a fresh `matlab -batch` process; logs go to
  `results/20261115-runmat-testall-optsolver/` (gitignored).
- **RunMat runs**: they use `LD_LIBRARY_PATH` from the local configuration, for that process only.
- **No MATLAB process is ever stopped by these tasks.** Check before running anything heavy.
- **Coding**: no `evalc`, no `nargin`, warnings visible, no `{}` literals in new code, full argument lists in new
  calls, no shadowed built-ins.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup (baselines)

- [X] T001 Record the MATLAB fast-mode `testAll` baseline on this branch's merge base with develop (`22d753ccc`;
  analyze I1; re-take it if the branch is rebased) with the existing
  snapshot driver. Store per-test statuses in `results/20261115-runmat-testall-optsolver/baseline/`
  (SC-004 reference).
- [X] T002 [P] Write `test/runtimeCompatibility/RunMat/runmat.env.template`: one documented line each for
  `RUNMAT_BIN`, `OPTSOLVER_LIB_DIR`, `OPTSOLVER_INCLUDE_DIR`, `OPTSOLVER_MEX_DIR`, `GUROBI_HOME`, `GRB_LICENSE_FILE`, `MOSEK_BINDIR`, `MOSEKLM_LICENSE_FILE` and
  `COBRA_MODELS_DIR`. No values from this machine. Create the maintainer's local copy at
  `~/.config/cobratoolbox/runmat.env` from the values in research R0 and R5 (outside the repository).
- [X] T003 [P] Create `requests/README.md` in this feature directory: the register table (data-model), empty, with
  the request-location rule (FR-016) and the class-to-target routing (R6).

---

## Phase 2: Foundational (opt-in hooks; blocking for US1)

- [X] T004 [US1] In `test/runTestSuite.m`, behind `COBRA_RUNMAT_RESULTS` (unset means no change):
  - append one tab-separated line per finished test (test, status, seconds, reason);
  - write the starting test's name to `<file>.current`;
  - with `COBRA_RUNMAT_LIST_ONLY=1`, write the selected test names to `<file>.list` and return.
  - Map `COBRA:RequirementsNotMet` to `skipped` and other errors to `failed`, using the error identifier and
    message as the reason.
- [X] T005 [US1] In `test/testAll.m`, pass the hooks through and make the list-only mode return before running any
  test. Nothing changes when the variables are unset.
- [X] T006 [US1] In MATLAB, run `testAll` with `COBRA_TESTS` set to three small tests: once with the hooks unset
  (output identical to before), once with `COBRA_RUNMAT_RESULTS` (the lines are correct), and once list-only.
  Save the logs.

**Checkpoint**: MATLAB can write the result format that the comparison uses.

---

## Phase 3: US1 + US3, the harness and the RunMat start-up (P1)

- [X] T007 [US3] Write `test/runtimeCompatibility/RunMat/runmatStartup.m` (R5):
  - add the toolbox root;
  - run `initCobraToolbox(false, 'runmat')`;
  - select `optSolver_gurobi` (LP, QP) and `optSolver_mosek` (CLP) when available, else leave the defaults;
  - print one line per problem type naming the solver, or the reason it is missing.
  - No machine paths.
- [X] T008 [US1] Write `test/runtimeCompatibility/RunMat/runTestAllRunMat.sh` to the harness contract:
  - source the configuration; check every path; refuse a MATLAB `RUNMAT_BIN`;
  - identify the binary by `RUNMAT_BIN --version` printing `runmat` (analyze A1);
  - write `run.json`; get the test list (list-only mode, or the fallback glob with a note);
  - run `runmatStartup` then `testAll` in RunMat; watch `<file>.current` for the time limit;
  - restart after a crash or time-out with the remaining tests; record `not runnable`;
  - write `results.tsv`, `failures.tsv` (class `unclassified`) and `console/`;
  - `--out`, `--time-limit`, `--tests`, `--no-solvers`.
- [X] T009 [P] [US1] Write `test/runtimeCompatibility/RunMat/compareRunMatMatlab.sh` (awk): status differences and
  tests present in only one file. Test it on two small hand-made files with known differences.
- [X] T010 [US1] Run the harness on a 5-test subset (`--tests`), then twice on the full fast-mode suite
  (`--no-solvers`; SC-001, SC-002). Confirm that no MATLAB process is started by the harness and that every test
  has one line. Store the runs under `results/runmat-testAll/`.
- [X] T011 [US1] Run the comparison against T001 (FR-005) and save the report in this feature directory under
  `measurements/runmat-vs-matlab-1.md`.
- [X] T012 [US1] Write or extend `test/runtimeCompatibility/RunMat/README.md`: set-up, commands, output files and the
  comparison. Reference VIII-Runtime; do not restate it.

**Checkpoint**: one command measures `testAll` under RunMat; the first measurement exists.

---

## Phase 4: US2, the optSolver solvers in the solver layer (P1)

- [X] T013 [US2] Write `research/recordOptSolverReference.m` and run it in MATLAB (R7). Solve 3 LPs (feasible,
  infeasible, unbounded), the ecoli_core FBA LP and 2 convex QPs with `gurobi` and `mosek` through the vendor
  interfaces. Save problems and references (status, objective, x, y, w, solver versions) to
  `test/verifiedTests/base/testSolvers/optSolverReference.mat`.
- [X] T014 [US2] Write `test/verifiedTests/base/testSolvers/testOptSolverInterface.m`.
  - `prepareTest` requires `optSolver_gurobi` or `optSolver_mosek`, so the test skips in MATLAB.
  - For each available optSolver solver and each fixture problem, it asserts the same `stat` and objective as the
    reference, and x, y, w within `feasTol`.
  - It asserts `stat` 0 or 2 on the infeasible and unbounded problems.
  - It asserts that `origStat`/`origStatText` are filled in.
  - For each backend that supports a memory limit, it solves one LP with a limit far below its need and asserts
    `stat = -1` with the native out-of-memory
    status kept, with the RunMat process still running (FR-019).
- [X] T015 [US2] Extend `test/verifiedTests/base/testSolvers/testMapSolverStatus.m` with the data-model status
  table, for both names and types LP and QP, including `Optimal` with `Failed` verification → -1. It must fail
  before T017.
- [X] T016 [US2] In `src/base/solvers/getSetSolver/changeCobraSolver.m`, add availability cases for
  `optSolver_gurobi` and `optSolver_mosek`: available when `exist('optsolver_solve','file') == 3` and
  `optsolver_solve('capabilities')` reports the backend available (`try`/`catch`; the reason is printed at
  `printLevel > 0`, including a MEX file found on MATLAB's path that MATLAB cannot load; analyze E1). Leave the substring vendor-path checks unchanged (Gate 2 revision).
- [X] T017 [US2] In `src/base/solvers/statusMapping/mapSolverStatus.m`, add the `optSolver_gurobi` and
  `optSolver_mosek` cases for LP and QP (data-model table). T015 passes.
- [X] T018 [US2] In `initCobraToolbox.m`:
  - add `optSolver_gurobi` (LP, QP) and `optSolver_mosek` (LP, QP, CLP) to `SOLVERS`, with `.categ`;
  - add them to the agent/runmat presence check;
  - leave the default solver selection unchanged (FR-010).
- [X] T019 [US2] Write `src/base/solvers/optSolver/solveOptSolverProblem.m` (data-model): COBRA LP or QP fields and
  parameters → `optsolver_solve` input; output → `x, f, y, w, s, stat, origStat, origStatText`. Unsupported
  parameters raise `COBRA:optSolver:unsupportedParameter` warnings. Include H1 help with the sign conventions.
  `memLimitGB` is read from the solver-specific parameter struct that `solveCobraLP` and `solveCobraQP` already pass
  through; `getCobraSolverParams.m` is not edited (analyze U3).
- [X] T032 [US2] Write `src/base/solvers/optSolver/optsolver_solve.c`, the C MEX gateway, per
  `contracts/optsolver-mex.md`, against optSolver's C interface header (REQ-001):
  - `'capabilities'` call, ABI-version check (`optsolver:abi`), solve call, MEX errors with the contract's
    identifiers;
  - borrowed pointers into the input arrays, no copy of its own (FR-019);
  - one backend environment per backend kept in static storage, freed in a `mexAtExit` handler;
  - `memLimitGB` passed through.
  Blocked until optSolver's C interface is delivered; T019 and T020 do not wait for it.
- [X] T033 [US2] Write `src/base/solvers/optSolver/buildOptSolverMex.sh`: reads the local configuration, runs
  `runmat mex` with `-I$OPTSOLVER_INCLUDE_DIR -L$OPTSOLVER_LIB_DIR -l<optSolver C library>` and the Gurobi and MOSEK
  link flags, writes the binary to `$OPTSOLVER_MEX_DIR`, never into the repository. `shellcheck` clean.
- [ ] T034 (DISCONTINUED 2026-11-21: RunMat developers take over RunMat work; see human-loop.md) [US2] Under RunMat, measure the memory cost of one solve of the largest fixture problem: whether RunMat's
  MEX conversion copies sparse A (RunMat's host-copy accounting), peak memory against nnz(A). Record the result in
  `measurements/optsolver-mex-memory.md`.
- [X] T020 [US2] Add the `optSolver_gurobi` / `optSolver_mosek` cases to `solveCobraLP.m` and `solveCobraQP.m`,
  calling `solveOptSolverProblem`; the existing post-processing and residual checks run unchanged.
- [X] T021 [US2] In MATLAB, run `testMapSolverStatus`, `testChangeCobraSolver`, `testSolveCobraLP`,
  `testSolveCobraQP`, `testCobraSolverState` and `testOptSolverInterface`. The last must skip. Run `checkcode` on
  every edited and new `.m` file; there must be no new messages.
- [X] T022 [US2] Run MATLAB fast-mode `testAll` on this branch and compare with T001 (SC-004): identical per-test
  statuses. List any difference and stop if one appears.

**Checkpoint**: MATLAB is unchanged; the solver layer is ready for the `optsolver_solve` MEX gateway.

---

## Phase 5: US4, requests and closure (P1)

- [X] T023 [US4] REQ-001, optSolver C interface: carried by a user-authorised subagent as an optSolver feature under
  optSolver's constitution (dispatched 2026-11-15). Write the prompt to
  `../optSolver/requests/from-cobratoolbox/REQ-001-c-interface.md` (it is the subagent's brief), copy it to
  `requests/`, register it as open, and record the feature branch and the gate it stopped at. Acceptance: T032 and
  T033 build, and `testOptSolverInterface` passes under the harness.
- [X] T035 [US4] REQ-002, `mfilename` inside a function (R0): carried by a user-authorised subagent, first as a
  specification in `matlab-interface-spec`, then as a RunMat fix, each under its repository's constitution, with
  RunMat rebuilt against the system HDF5 (dispatched 2026-11-15). Write the prompt in both repositories'
  `requests/from-cobratoolbox/` (RunMat's without MATLAB output), copy and register it. Acceptance: the
  initialisation probe passes the path step under the new binary, and `ldd` shows `libhdf5_serial.so.103`.
- [X] T036 [US4] With the T035 binary, run `recheckRunMat.sh`. If D6 and D24 are reported removable, remove the
  RunMat-only root branch of `initCobraToolbox.m` (:129-135) together with its register entries and reproducers
  (VIII-Runtime), and confirm `initCobraToolbox(false,'runmat')` and MATLAB's fast-mode results are unchanged.
- [X] T024 [US4] Write REQ-003 in
  `../../projects/variationalKinetics/repo/requests/from-cobratoolbox/REQ-003-solveCobraCLP-optsolver.md`:
  route `solveCobraCLP` to `optSolver_mosek` (and `optSolver_gurobi` for quadratic-only cones) through
  `optsolver_solve`. Copy it to `requests/` and register it (target confirmed at Gate 2).
- [X] T025 [US4] Classify every failure of the T010 runs into `failures.tsv` (R6 classes), using the console
  output. Group the failures by builtin or by defect.
  - Write one request per builtin to `../matlab-interface-spec/requests/from-cobratoolbox/` (RunMat behaviour only).
    The user has authorised subagents to carry builtin requests through `matlab-interface-spec` and then RunMat,
    under each repository's constitution; dispatch them as for REQ-002.
  - Never request a function that is not a MATLAB builtin from RunMat (constitution VIII-Runtime).
  - Write one per RunMat language or runtime defect to `../runmat/requests/from-cobratoolbox/`, referencing
    existing defect IDs (D26-D30, RunMat defect report rows) instead of duplicating them.
  - Record COBRA defects under "This repository" in the register.
  - The R0 initialisation stop is already REQ-002 (T035).
  - Copy every request and register it. SC-006 and SC-007.
- [X] T026 [US4] Extend `specs/20261104-134231-runmat-init-exploration/findings.md` with one row per new finding, each
  pointing to its failure record and request (FR-011: extend, not compete). Commit that inbox in a separate commit
  that notes its provenance (it was created by the RunMat exploration session; analyze C1).
- [ ] T027 (DISCONTINUED 2026-11-21: RunMat developers take over RunMat work; see human-loop.md) [US4] Closure loop (FR-018).
  - For each request that the target repository reports delivered: rebuild RunMat if needed, rerun the affected
    tests with the harness, and mark the request met with the delivering commit and the run path, or keep it open
    with the reason and write a follow-up request.
  - When REQ-001 is met, build the gateway (T032-T033), run T034, then `testOptSolverInterface` under the harness (SC-003, SC-008), then the full harness with
    and without `--no-solvers` (SC-005).
  - Repeat until SC-001 and SC-008 hold. Each pass updates `requests/README.md` and adds a
    `measurements/runmat-vs-matlab-N.md`.

---

## Phase 6: Polish

- [X] T028 Run `test/runtimeCompatibility/RunMat/recheckRunMat.sh` with the current RunMat binary (FR-014): markers
  and register entries match. Add a register entry only if a workaround was unavoidable.
- [X] T029 Run the `matlab-core:matlab-review-code` checklist on the MATLAB diff and `shellcheck` (if installed) on
  the two shell scripts. Record the results.
- [X] T030 Write the implementation receipt at
  `specs/20261115-173718-runmat-testall-optsolver/agent-runs/<UTC>-runmat-testall-optsolver/implementation-receipt.md`
  and point `human-loop.md` at it. If the closure loop is still open, write one receipt per implementation
  session, each stating which requests are open.
- [X] T031 Commit locally on the feature branch. Push or PR only with the maintainer's explicit confirmation.
- [X] T037 Scope addition approved by the user on 2026-11-15 ("Add to this feature"): the harness found two test
  files named `testCreateBIGraph`. Delete `test/verifiedTests/analysis/testTopology/testCreateBIGraph.m`, whose
  assertions are a subset of `test/verifiedTests/analysis/testReactingMoieties/testCreateBIGraph.m` (the folder of
  `src/analysis/topology/reactingMoieties/createBIGraph.m`'s other tests; III-Naming). Regenerate
  `test/known-defects.md` with `python3 .github/scripts/known_defects.py` and run the remaining test.
- [ ] T038 (DISCONTINUED 2026-11-21: RunMat developers take over RunMat work; see human-loop.md) Scope addition approved by the user on 2026-11-15 ("Yes, add it"; the RunMat start-up need not mirror
  MATLAB's and should use RunMat's advantages): add a RunMat project manifest `runmat.toml` at the repository root
  (RunMat only; MATLAB ignores it) whose source roots cover the toolbox code the tests need, so RunMat indexes and
  compiles them ahead of time instead of resolving each call through a ~1000-folder search path (REQ-020). Adapt
  `runmatStartup.m` and the harness to rely on it; measure call cost and start-up time before and after; request
  from RunMat whatever project mode needs (e.g. tolerate files it cannot parse until they are called, as MATLAB
  does). Record the placement under constitution IX in the receipt.
- [X] T039 Scope addition approved by the user on 2026-11-16 ("yes add it in preparation for getting to the stage you
  can actually run tests"): `runTestAllRunMat.sh --jobs N` runs the suite in N RunMat processes at once. The test
  list is made once; tests are sharded by folder (so tests that write files in their own folder never run
  concurrently), balanced by test count; each shard is a normal harness run with its own output folder, restarts
  and time limit; the shard results are merged into one `results.tsv`, `failures.tsv` and `run.json`. Default 1
  (unchanged behaviour). Update the README and the harness contract.
- [X] T040 Scope addition approved by the user on 2026-11-17 ("Accept proposal"): re-save
  `test/verifiedTests/analysis/testFVA/refData_distributedFBA.mat` (the only v7.3 MAT-file COBRA's tests load;
  read by `testFastFVA.m`) as v7, with identical variables and values (checked with `isequaln` in MATLAB), so that
  RunMat's `load` needs no MATLAB-written v7.3 fixtures; matlab-interface-spec specifies only the v7.3 round trip
  of files RunMat itself saves.

---

## Dependencies & Execution Order

- **Phase 1**: T001 runs in the background; T002 and T003 are independent.
- **Phase 2**: T004 → T005 → T006.
- **Phase 3**: T007 and T008 after T006; T009 is independent; T010 after T007-T008; T011 after T001 and T010;
  T012 any time after T008.
- **Phase 4**: T013 → T014; T015 before T017; T016-T020 run in order (shared files); T021 after T020; T022 after
  T021 and T001. T032-T034 wait for REQ-001; T033 can be written before.
- **Phase 5**: T023, T024 and T035 any time after Gate 2; T036 after T035; T025 after T010; T026 after T025; T027 after T023 and T025,
  repeating.
- **Phase 6**: T028-T029 after T022 and T025; T030 and T031 last in each session.

## Parallel Opportunities

- T002, T003 and T009 can run alongside other tasks.
- T013 (MATLAB) runs while the harness work (Phase 3) proceeds.
- The RunMat harness and MATLAB runs use separate processes. Keep heavy MATLAB runs apart from timing-sensitive
  work.

## Implementation Strategy

1. **MVP**: Phases 1-3. One command runs `testAll` under RunMat without MATLAB; the first classified measurement
   exists.
2. **Then**: Phase 4. The solver layer is ready, and MATLAB is proven unchanged.
3. **Then**: Phase 5. Requests are written and the closure loop starts. SC-008 depends on REQ-001 being met in
   optSolver and on the gateway built from it.
