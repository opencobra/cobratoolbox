---
description: "Task list for feature 20261216-143300-certified-zero-flux"
---

# Tasks: Certified zero flux entries

**Input**: Design documents from `specs/20261216-143300-certified-zero-flux/`

**Prerequisites**: plan.md, spec.md, research.md (R1–R9), data-model.md, contracts/classifyFluxSign.md, contracts/cycleFreeFlux.md, quickstart.md

**Tests**: required (constitution III). Each story's test asserts constraint satisfaction, exact zeros and classification. No test compares against stored vectors. Run tests by name, narrowest first: `testClassifyFluxSign` → `testCycleFreeFlux` → `testCheckModelProperties`. Verification output goes in `FD/verification/` and is written from captured console output, not a diary.

**Organization**: by user story. In spec.md, US1 (P1) is exact zeros, US2 (P1) is loops reported infeasible, and US3 (P2) is the per-reaction rule. US3's function is foundational, because US1 uses it to choose the polishing support. It is therefore built in Phase 2, and its story phase holds only its own test and acceptance.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an incomplete task)
- **[Story]**: US1, US2, US3 (spec.md)

## Path Conventions

- `FD` = `specs/20261216-143300-certified-zero-flux`
- `TF` = `src/analysis/thermo/thermoFBA`
- `TT` = `test/verifiedTests/analysis/testThermo`
- `CMP` = `test/verifiedTests/reconstruction/testCheckModelProperties/testCheckModelProperties.m`
- `FTS` = `src/analysis/thermo/findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m`
- `OCT` = `src/analysis/thermo/optCardThermo/optCardThermo.m`
- Line numbers are those of develop at 513df9744. Re-locate them by the quoted text, since earlier edits shift them.

---

## Phase 1: Setup (baseline evidence, no src or test edits)

- [ ] T001 Run `FD/verification/loopResidue.m` (R2026a, gurobi) in a fresh session after `clear functions; rehash`. Write the table to `FD/verification/loop-residue-before.txt` with MATLAB release, gurobi version and feasTol. Expect regularised residue 4.7e-7 to 5.1e-6 and `'lp'` residue 0.
- [ ] T002 [P] Write `FD/verification/baselineThermo.m` and run it on the unmodified branch. Then write the results to `FD/verification/ecoli-before.txt`. The script:
  - runs `checkModelProperties` on e_coli_core (`test/models/mat/ecoli_core_model.mat`) with `rng(0)`;
  - runs the PR #2742 loop model (built as in `loopResidue.m`) with seeds 1–5;
  - saves `thermoFluxConsistentRxnBool`, `thermoFwdFluxConsistentRxnBool` and `thermoRevFluxConsistentRxnBool` to `FD/verification/thermo-before.mat`. This is verification evidence only. It is not a test fixture and is not committed if it exceeds 1 MB.
- [ ] T003 [P] Run `checkModelProperties` on `test/models/mat/Recon3DModel_301.mat`, the `findThermoConsistentFluxSubset` path, with `rng(0)`. Write to `FD/verification/recon3d-before.txt`:
  - the counts of thermo flux consistent, forward and reverse reactions;
  - the wall time of `findThermoConsistentFluxSubset`, measured with `tic`/`toc` around a direct call using the same params as `checkModelProperties.m:458–472`.
- [ ] T004 [P] Run `mcp__matlab__check_matlab_code` on `TF/cycleFreeFlux.m`, `FTS` and `OCT`, and record the messages in `FD/verification/checkcode-before.txt`.
- [ ] T005 [P] Run `testCycleFreeFlux` and `testCheckModelProperties` by name on the unmodified branch. Record pass/fail and times in `FD/verification/baseline-tests.txt`. Both must pass before any edit; if either fails, stop and report it as pre-existing (III-Defects).

---

## Phase 2: Foundational — `classifyFluxSign` (blocks US1, US2)

**Purpose**: the per-reaction zero rule (contracts/classifyFluxSign.md, research R3 and R4).

- [ ] T006 Write `TT/testClassifyFluxSign.m` first (TDD; it must fail before T007 because the function does not exist). Use `prepareTest` with no solver requirement. Use a fixed toy S with columns of coefficient scale 100 and 0.01, one all-zero column, one reaction with lb > 0, and coupling rows `C`, `d`. Sections:
  - (a) Each entry in the zero set satisfies |v_j| ≤ `info.eps(j)` and its bounds admit 0 within τ, and `info.jointResidual ≤ info.tau`.
  - (b) A single scalar threshold misclassifies one of the two scaled columns, while the per-reaction rule classifies both correctly; the expected signs are integers, so use an exact assert.
  - (c) The all-zero column gets eps = τ.
  - (d) Bounds that exclude zero are never classified zero.
  - (e) Several small entries in one row pass individually but fail jointly: `info.nRestored ≥ 1` and the joint residual is ≤ τ.
  - (f) `nonZeroRule = 'scalar'` with epsilon = 0 returns `sign(v)` exactly.
  - (g) Coupling rows are included only when `useCoupling` is true.
  - (h) Errors: `verifyCobraFunctionError` for a non-finite `v` and for a length mismatch.
- [ ] T007 Implement `TF/classifyFluxSign.m` per contracts/classifyFluxSign.md. Requirements:
  - **Help header**: in COBRA format (USAGE, INPUTS, OUTPUTS, OPTIONAL INPUTS, EXAMPLE, author line).
  - **Optional arguments**: use `exist('param','var')` and `isfield`, never nargin (VII-D).
  - **Arithmetic**: sparse throughout. Compute `max(abs(A),[],1)`; set τ = `zeroMargin * getCobraSolverParams('LP','feasTol')`.
  - **Joint-check restoration**: sort the candidate entries by `max_i |A_ij v_j|` in descending order, then restore them one at a time, updating the residual incrementally, until the joint residual is ≤ τ.
  - **Errors**: error identifiers `COBRA:classifyFluxSign:nonFinite` and `COBRA:classifyFluxSign:dimension`.
  - **Verification**: run `testClassifyFluxSign` by name until it passes; save the log as `FD/verification/test-classify.txt`.

**Checkpoint**: the rule exists and is tested, so US1 and US2 can start.

---

## Phase 3: User Story 1 — Cycle-free fluxes have exact zeros (Priority: P1) 🎯 MVP

**Goal**: default `cycleFreeFlux` returns exact zeros for cycle-free entries and satisfies the constraints to τ (FR-001 to FR-004, FR-013).

**Independent Test**: `testCycleFreeFlux` loop section. With 9 input loop sizes, LOOP1–3 are exactly 0, R1 > τ, ‖Sv − b‖∞ ≤ τ, and the bounds hold to τ.

### Tests for User Story 1

- [ ] T008 [US1] Add sections to `TT/testCycleFreeFlux.m`, after the existing ones and using the same `prepareTest` solver requirements (LP and QP). Build the loop model as in `FD/verification/loopResidue.m`. Sections:
  - (a) **Loop section**: L ∈ {0, 1e-8, 1e-6, 1e-4, 1e-3, 5e-3, 1e-2, 1, 100}, default param. Assert `all(v(4:6) == 0)`, `v(3) > tau`, `norm(S*v - b, inf) <= tau`, `all(v >= lb - tau & v <= ub + tau)`, `polishInfo.polished == true`, and that `polishInfo.residualSteadyState` matches the recomputed residual to 1e-12.
  - (b) **Forced section**: LOOP1 lb = 0.5, L = 1. Assert v(4) ≥ 0.5 − τ and the constraints hold.
  - (c) **`exactZero = false` section**: L = 1e-3. Assert `polishInfo.polished == false` and `isnan(polishInfo.stat)`, which documents the historical path. Do not assert the residue value.
  - (d) **Fallback section**: build an input whose polishing LP is infeasible (research R6 candidate: an input off steady state by 1e-4 on one metabolite). Assert `polishInfo.polished == false` with a non-optimal `stat`, and that `Vthermo` equals the same call with `exactZero = false`, element by element, compared with `==` because they are identical computations. If no such input can be built, record the evidence in `FD/verification/fallback-probe.txt` and leave (d) out (a deviation recorded in the receipt). Do not add a test hook to src.
  - (e) **Two-output call**: still works.
  - Run the test now and confirm that sections (a), (b) and (d) fail before T009.

### Implementation for User Story 1

- [ ] T009 [US1] In `TF/cycleFreeFlux.m`, add the parameters and the output:
  - **Help text**: add `param.exactZero` (default true) and `param.zeroMargin` (default 10). Under a "Changed behaviour (2026-12)" note, explain the default change and that `exactZero = false` restores it (FR-013).
  - **Defaults**: set them in the defaults block near lines 95–130.
  - **Output**: add the optional third output `polishInfo` (1 × k struct, fields in data-model.md), preallocated next to `Vthermo`.
  - **Calls**: the serial loop at lines 256–312 passes these to `computeCycleFreeFluxVector`. The parallel branch, which errors as "not fully supported", is left unchanged.
- [ ] T010 [US1] In `computeCycleFreeFluxVector` (`TF/cycleFreeFlux.m`), after the regularised solution and before `v1 = solution.full(1:n)` (line ~996), build and solve the exact-zero LP (research R2). Steps:
  1. **Support**: get it from `classifyFluxSign(v_qp, struct('S',model_S,'b',model_b,'lb',model_lb,'ub',model_ub,'C',model_C,'d',model_d), struct('zeroMargin',param.zeroMargin,'useCoupling',~isempty(model_C)))`, plus all exchanges and every bounds-excluding-zero reaction.
  2. **LP**: variables `[v; x]`, objective `min 1'x`. Rows: Sv = b (`model_csense`); Cv ≤ d (`model_dsense`) if enforced; the objective condition relaxed by feasTol·|c0'v0| in the correct direction; ±v − x ≤ 0.
  3. **Bounds on v**: the same as the QP (lines 404–415), with off-support internal entries fixed at lb = ub = 0.
  4. **Solve**: with `solveCobraLP`. On stat 1 or 3, return `solution.full(1:n)` with off-support entries set exactly to 0. Otherwise return the QP result, and print a warning at printLevel ≥ 1 that names the vector index and solver status. Fill `polishInfo`.
  5. **Leave alone**: the `'lp'`/`'lp0'` branches and the existing QP rows, including known defects 1–3.
  6. **Errors**: catch blocks rethrow with `ME.stack` (VII-C), and nothing uses evalc (VII-A).
- [ ] T011 [US1] Update the coverage-exemption line numbers and the "Assertions check" paragraph in the header of `TT/testCycleFreeFlux.m` to match the edited `cycleFreeFlux.m`. Add the new sections to the header. Then run `testCycleFreeFlux` by name until it passes; save the log as `FD/verification/test-us1.txt`.
- [ ] T012 [US1] Re-run `FD/verification/loopResidue.m` and write the result to `FD/verification/loop-residue-after.txt`. SC-001: the regularised residue is 0 for all 9 sizes.

**Checkpoint**: US1 passes on its own. `cycleFreeFlux` gives exact zeros.

---

## Phase 4: User Story 2 — Loops reported infeasible regardless of loop size (Priority: P1)

**Goal**: thermo flux consistency uses exact-zero repaired flux and the per-reaction rule (FR-007, FR-008, FR-013).

**Independent Test**: `testCheckModelProperties` loop section, seeds 1–5. LOOP1–3 are thermo-inconsistent and R1 is consistent, with both the default rule and `'scalar'` with epsilon = 0.

### Tests for User Story 2

- [ ] T013 [US2] Add a loop-model section to `CMP`. Build the model as in `FD/verification/loopResidue.m` and run `checkModelProperties(model, 0)` with seeds 1–5. Assert:
  - `thermoFluxConsistentRxnBool` is false for LOOP1–3 and true for R1, EX_A and EX_D, with integer/logical exact asserts;
  - every reaction reported thermo-consistent is in `fluxConsistentRxnBool`.

  Then repeat seed 1 through `findThermoConsistentFluxSubset` with `param.nonZeroRule = 'scalar'` and `param.epsilon = 0`, and assert the same loop result. That result is independent of the threshold because the zeros are exact. Run the test now. Record whether this section passes before T014 (whether it does depends on epsilon = 10·feasTol in `checkModelProperties`, research R8); either way, record it in `FD/verification/test-us2-before.txt`.

### Implementation for User Story 2

- [ ] T014 [US2] In `FTS`:
  - add `param.nonZeroRule` (default `'perReaction'`) and `param.exactZero` (default true) to the help text, with the "Changed behaviour" note, and to the defaults near lines 72–75;
  - pass both to `optCardThermoParam`;
  - at lines 470–476, replace `solution.v > 0` / `< 0` (and the `vUnrepaired` pair) with `classifyFluxSign(solution.v, model, struct('nonZeroRule',param.nonZeroRule,'epsilon',param.epsilon))`, so forward = sign > 0 and reverse = sign < 0.

  Do not change any other use of `param.epsilon`.
- [ ] T015 [US2] In `OCT`:
  - add `param.nonZeroRule` and `param.exactZero` to the help text and defaults (near line 155);
  - set `cycleFreeFluxParam.exactZero = param.exactZero` next to lines 1444–1447;
  - replace line 1524, `nonZeroFluxBool = abs(solution.v)>=param.epsilon;`, with `classifyFluxSign(solution.v, model, ...) ~= 0` using `param.nonZeroRule`. Under `'scalar'`, keep `>=` semantics by passing the threshold as is: document that `'scalar'` in `optCardThermo` means `|v| >= epsilon`, as on develop, and verify it in T018.

  The formulation uses of `param.epsilon` (lines 787–826, 968–970, 1110–1112, 1303–1305) must stay unchanged.
- [ ] T016 [US2] Run `testCheckModelProperties` by name until it passes; save the log as `FD/verification/test-us2.txt`.

**Checkpoint**: US1 and US2 pass. The PR #2742 defect is fixed by construction.

---

## Phase 5: User Story 3 — Per-reaction zero tolerance (Priority: P2)

**Goal**: acceptance of the per-reaction rule in its real callers (FR-005, FR-006, SC-006).

**Independent Test**: `testClassifyFluxSign` (T006) together with the SC-006 equivalence check below.

- [ ] T017 [US3] Re-run `testClassifyFluxSign` by name after the US1 and US2 edits (regression); append to `FD/verification/test-classify.txt`.
- [ ] T018 [US3] SC-006: write and run `FD/verification/sc006.m`, then write `FD/verification/sc006.txt`. It runs `cycleFreeFlux` with `exactZero = false` on the loop model and on an e_coli_core FBA flux, and runs `findThermoConsistentFluxSubset` with `nonZeroRule = 'scalar'`, `epsilon = 0` and `exactZero = false` on e_coli_core with `rng(0)`. Assert that each result equals the T002 baseline in `thermo-before.mat`: logical vectors compared with `isequal`, flux vectors within 1e-9. The baseline was made on develop code, so this checks the old behaviour is restored, as a verification script, not a committed test.

  To resolve the `optCardThermo` `'scalar'` question in T015: if equality with the baseline needs `>=`, record that.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [ ] T019 [P] Run `mcp__matlab__check_matlab_code` on the edited and new files, and write the results to `FD/verification/checkcode-after.txt`. There must be no new messages compared with T004 (a new file must have none).
- [ ] T020 Re-run `FD/verification/baselineThermo.m` after the change (`FD/verification/ecoli-after.txt`). SC-003: the e_coli_core thermo flux consistent set must be identical to T002's. SC-002: the loop model is reported infeasible for 5/5 seeds.
- [ ] T021 Re-run T003 after the change (`FD/verification/recon3d-after.txt`). Record the counts and the time ratio. SC-004 allows a ratio of at most 1.25; if it is over, report it at Gate 3 and do not hide it.
- [ ] T022 Run the remaining affected tests by name: `test/tutorialDerived/analysis/vonBertalanffy/findThermoConsistentFluxSubset/tutorial_findThermoConsistentFluxSubset.m` and any other test that calls `cycleFreeFlux`, `optCardThermo` or `findThermoConsistentFluxSubset` (find them with `grep -rl` under `test/`). Write the results to `FD/verification/test-final.txt` (SC-005).
- [ ] T023 Regenerate `test/known-defects.md` with `python3 .github/scripts/known_defects.py`. The count must not increase (SC-005). Record the before/after counts in `FD/verification/known-defects.txt`.
- [ ] T024 [P] Draft the PR description in `FD/verification/pr-description.md`. It states:
  - the behaviour change and the switches that restore the old behaviour (FR-013);
  - the relationship to PR opencobra#2742 (research R8, FR-012);
  - the measured residue table before and after;
  - the Recon3D counts and time.
- [ ] T025 Report the files edited, checks run, pass/fail results and unverified behaviour. Create the implementation receipt in `FD/agent-runs/<UTC-timestamp>-certified-zero-flux/implementation-receipt.md` with the sections the constitution requires, copying the actual final user-facing completion response verbatim into `Final response`. Point `FD/human-loop.md` at it.

---

## Dependencies & Execution Order

### Phase Dependencies

- Phase 1 (T001–T005) has no dependencies and must finish before any src/test edit, because it records the baselines.
- Phase 2 (T006–T007) depends on Phase 1 and blocks US1 and US2.
- US1 (T008–T012) depends on Phase 2.
- US2 (T013–T016) depends on Phase 2. In practice it also depends on US1: the exact zeros make the loop result threshold-independent (T013's `'scalar'`, epsilon = 0 assertion).
- US3 (T017–T018) depends on US1 and US2 (it regression-tests them in the real callers).
- Polish (T019–T025) depends on everything else.

### Within Each Story

Write the tests first and see them fail; then implement; then run the tests by name.

### Parallel Opportunities

- T002, T003, T004 and T005 run in parallel with T001 in separate sessions. Recon3D (T003) is the long one.
- T019 and T024 can run in parallel.
- T014 and T015 edit different files, but both need `classifyFluxSign`. They are not marked [P] because T016 tests them together.

## Parallel Example: Phase 1

```text
Session A: T001 loopResidue → T004 checkcode
Session B: T003 Recon3D baseline (long)
Session C: T002 e_coli_core/loop baseline → T005 baseline tests
```

## Implementation Strategy

### MVP First (User Story 1)

Phases 1 and 2, then US1: `cycleFreeFlux` returns exact zeros. This alone fixes the residue for every caller with `acceptRepairedFlux = 1`. Stop and validate with `testCycleFreeFlux`.

### Incremental Delivery

1. US1: exact zeros at the source.
2. US2: classification in `findThermoConsistentFluxSubset` and `optCardThermo`, with the loop test in `checkModelProperties`.
3. US3: equivalence and regression evidence.
4. Polish: Recon3D, known defects, PR text, receipt.

## Notes

- The constitution's MATLAB rules apply to every edit: no evalc (VII-A), visible warnings (VII-B), `ME.stack` (VII-C), no nargin (VII-D).
- The MCP MATLAB can run stale code after edits on the sbgCloud drive. Run `clear functions; rehash` before every test run.
- Commit only when the user asks.
