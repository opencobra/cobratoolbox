# Tasks: Why the conservation basis has a few dense rows

**Input**: spec.md (narrowed at Gate 1; amended 2026-12-18 with User Story 4), plan.md, research.md (R1–R8), data-model.md, quickstart.md
**Folder**: FD = `specs/20261218-071016-dense-conservation-rows/`. Every file below is under FD; no file outside FD is created or changed (SC-005).
**Tests**: no toolbox test is added (exploration). Each script prints `RESULT` lines and its rerun must reproduce the recorded `*-expected.md` (FR-011).
**MATLAB rules (constitution VII)**: no `evalc`; warnings visible; `catch ME` reports `ME.stack`; optional inputs by `~exist(..,'var') || isempty(..)`; printLevel-gated output; openCOBRA function headers.

## Phase 1: Setup

- [ ] T001 Create FD/results/.gitignore containing `*` and `!.gitignore`, so run output (diaries, .mat) is never committed (R7)

## Phase 2: Foundational

- [ ] T002 (FR-001) Write FD/loadInternalNetwork.m: `net = loadInternalNetwork(modelName, printLevel)` for `'ecoli'` (`ecoli_core_model.mat`, variable `model`) and `'dopa'` (`~/drive/sbgCloud/projects/variationalKinetics/data/iDopaNeuro/iDopaNeuroC.mat`, variable `iDopaNeuroC`). For E. coli core compute the Booleans per R1: drop the reactions flagged by `findSExRxnInd` and run `findStoichConsistentSubset`. For both models, return N = S(SConsistentMetBool, SConsistentRxnBool), mets, rxns, metFormulas, metCharges (empty if absent) and the Booleans. Print `RESULT network <model> m n nullity certificate <max|m'N|/max m>` using an LP certificate m ≥ 1, mᵀN = 0 (gurobi, feasTol 1e-9)
- [ ] T003 Run T002 for both models with `matlab -batch "cd('<absolute FD>'); ..."` started from the repository root (research R7; this form applies to every run task) (diary in FD/results/); record the RESULT lines in FD/analyseDenseRows-expected.md under "Networks"

## Phase 3: User Story 1 - Is the dense tail forced by element conservation? (P1)

**Goal**: the H1 verdict per model with its numbers (FR-002–FR-006, FR-009). **Independent test**: `analyseDenseRows('ecoli', 1)` prints the H1 RESULT lines.

- [ ] T004 [US1] (FR-002, FR-003) Write FD/elementVectors.m: `ev = elementVectors(net, printLevel)`, per R2. `computeElementalMatrix(model, mets, false, true)` gives counts for C, H, O, N, P, S, plus charge from metCharges. Exclusions are listed: empty formula, non-element symbol, non-integer count, or more than 1,000 atoms of one element. For each vector report the residual and number of unbalanced reactions on the full N and on the restricted N, `isConserved` (full-N residual ≤ 1e-9) and the support size. Print one `RESULT element ...` line per vector and `RESULT excluded <count>`
- [ ] T005 [US1] (FR-004, FR-005, FR-006, FR-009) Write part 1 of FD/analyseDenseRows.m: `analyseDenseRows(modelName, printLevel)` loads the network (T002) and the element vectors (T004).
  - **Basis:** `[Z, rankN, residual] = getNullSpace(N', 0)`.
  - **Supports and dense columns:** per R3 (zero cut-off 1e-12·max|z|; dense when the support exceeds 0.1·m). Print the sorted supports.
  - **Distances:** per R4, the distance from each element vector to the span of the dense columns and of all of Z (orthonormal bases by `orth`); for each dense column, its fraction outside the span of the conserved element vectors; r_E.
  - **Verdict:** the H1 decision rule of R4. Print `RESULT H1 <model> <verdict> nDense <k> rE <r> maxDistConservedToDense <d>`
- [ ] T006 [US1] Run `analyseDenseRows('ecoli', 1)`; check the code with the code checker; record the H1 lines in FD/analyseDenseRows-expected.md

## Phase 4: User Story 2 - Does the elimination order put the hubs last? (P2)

**Goal**: the H2 verdict per model (FR-007, FR-007a, FR-008). **Independent test**: `analyseDenseRows('ecoli', 1)` prints the H2 RESULT lines.

- [ ] T007 [US2] Add part 2 to FD/analyseDenseRows.m, per R5.
  - **Unpivoted metabolites:** `nullS = nullSpaceOperator(N', 1, 0)`. The unpivoted metabolites are `nullS.p(nullS.rank+1:end)`; column j of Z corresponds to `p(rank+j)`. Assert that rank and size match getNullSpace.
  - **Degree:** nnz of each row of N, with the degree percentile of each column's unpivoted metabolite; print their names for the dense columns.
  - **Correlation:** Spearman ρ between column support and degree, computed in base MATLAB (a local function that ranks with ties averaged, then takes the Pearson correlation of the ranks), so no toolbox is needed (Principle XI).
  - **L rows:** support of `nullS.L` rows for unpivoted and pivoted metabolites (median, max).
  - **Second rule:** repeat with `nullSpaceOperator(N', 1, 0, struct('pivot','TRP','Ltol1',1.5))` and `nullSpaceOperatorApply(nullS_TRP, speye(m - rank))` to get Z_TRP; report the dense count and supports; flag a change above 10%.
  - **Verdict:** the H2 decision rule of R5. Print `RESULT H2 <model> <verdict> rho <ρ> denseHubPercentiles <...> TRPdense <k>`
- [ ] T008 [US2] Run `analyseDenseRows('ecoli', 1)` again; check the code with the code checker; record the H2 lines in FD/analyseDenseRows-expected.md

## Phase 5: User Story 3 - Does the picture hold on both models? (P3)

**Goal**: the same report for iDopaNeuroC (spec User Story 3). **Independent test**: both models in the expected file.

- [ ] T009 [US3] Run `analyseDenseRows('dopa', 1)` (≤ 5 min, SC-004); record all its RESULT lines and run time in FD/analyseDenseRows-expected.md

## Phase 6: Benchmark (FR-010; serves US1)

- [ ] T010 [US1] Write FD/denseTailBenchmark.m: `denseTailBenchmark(modelName, printLevel)`, per R6.
  - **Rays:** write the H-representation of {y ≥ 0, Nᵀy = 0} (Nᵀy = 0 as linearities) to FD/results/<model>.ine; run the shipped `lrs` with `system` and a 1,800 s `timeout`; parse the rays.
  - **MILP:** if the enumeration completed, solve the MILP over the rays (binary per ray; |λ| ≤ M·x with M = 10 × the largest least-squares coefficient; objective Σ support·x; gurobi FeasibilityTol 1e-9, IntFeasTol 1e-9, MIPGap 0, TimeLimit 1,800 s). Refit the chosen rays by least squares and report the residual.
  - **Bounds:** upper = total support of the conserved element vectors; lower = |∪ supp(e)|.
  - Print `RESULT benchmark <model> nRays <n|incomplete> exactOverRays <s|none> status <...> gap <...> refit <...> upper <u> lower <l>`
- [ ] T011 [US1] Run `denseTailBenchmark('ecoli', 1)`, then `('dopa', 1)`; record both in FD/denseTailBenchmark-expected.md with run times. If the iDopaNeuroC enumeration does not finish, record `bounds only` (the Gate 2 decision of R6)

## Phase 6a: User Story 4 - Does seeding the greedy basis with element vectors make it sparser? (P4; amendment 2026-12-18)

**Goal**: the element-seeded and default non-negative greedy bases compared on both models (FR-012, SC-006, R8). **Independent test**: `elementSeedGreedy('ecoli', 1)` prints 6 `RESULT seed` lines, all complete with residual ≤ 1e-9.

- [ ] T016 [US4] Add an optional third input `allElements` (default false, set by `~exist('allElements','var') || isempty(allElements)`) to FD/elementVectors.m: when true, return a vector for every element `computeElementalMatrix` reports, except the generic symbols R and X, and no charge; R2's metabolite exclusions apply unchanged (excluded metabolites carry 0). With the default, T004's output is unchanged
- [ ] T017 [US4] Write FD/elementSeedGreedy.m: `elementSeedGreedy(modelName, printLevel)`, per R8.
  - **Seed:** `net = loadInternalNetwork(modelName, 0)`; `ev = elementVectors(net, 0, true)`; keep the conserved (residual ≤ 1e-9 on the full N), non-zero vectors as E (m × k). Print `RESULT seedElements <model> kept <names> rank <rank(E)> dropped <name:nUnbalanced ...> excludedMets <count>`.
  - **Network:** `nModel` with `S = N`, `mets`, `rxns`, `lb`, `ub`, `c = zeros(n,1)`, `b = zeros(m,1)`, `SConsistentRxnBool = true(n,1)` (required; without it the function returns `missingField`).
  - **Runs:** for seed = 1:3 and elementSeed = false, true: `rng(seed)`; `param = struct('printLevel', 0, 'leftRight', 'left')`; if elementSeed, `param.initialBasis = E'`; `[Zpos, ~, status] = greedyExtremeRayBasis(nModel, param)`; `Zpos = full(Zpos)`.
  - **Report per run:** `RESULT seed <model> seed <s> elementSeed <0|1> rays <size(Zpos,1)>/<nullity> nnz <nnz(Zpos)> elementRows <status.initialBasisKept> elementNnz <nnz of those rows> maxRow <max row support> denseRows <support > 0.1·m> time <s> residual <max|Zpos·N|/max|Zpos|>`; warn (visible) if rays < nullity or residual > 1e-9.
  - **Summary:** `RESULT seedSummary <model> defaultNnz <min–max> seededNnz <min–max> change <%> sparser <yes|no>`
- [ ] T018 [US4] Run `elementSeedGreedy('ecoli', 1)` and `('dopa', 1)` in the R7 form (diary in FD/results/); check the code with the code checker; record the RESULT lines and run times in FD/elementSeedGreedy-expected.md

## Phase 7: Findings and polish

- [ ] T012 Write FD/findings.md:
  - a table per hypothesis with one row per model: verdict and deciding numbers (SC-001);
  - the span distances of every conserved element vector (SC-002);
  - the benchmark per model, labelled exact over ray sets, upper bound or lower bound (SC-003);
  - a comparison with the certified non-negative basis of iDopaNeuroC and the LUSOL density table of feature 20261217-001148;
  - what the result means for that feature's dense tail;
  - a User Story 4 section: the seed comparison table per model (T018), whether seeding lowered the total nonzeros (SC-006), the E. coli core result against the certified minimum 238, and what it says about H1.
- [ ] T013 Run the code checker on FD/loadInternalNetwork.m, FD/elementVectors.m, FD/analyseDenseRows.m, FD/denseTailBenchmark.m and FD/elementSeedGreedy.m (no findings, or each explained); rerun the quickstart steps and confirm the RESULT lines match the expected files
- [ ] T014 Scope check: `git status --short` lists only paths under FD, apart from the two other features' untracked folders, which are not this feature's (SC-005); confirm SC-004 times from the expected files
- [ ] T015 Write the implementation receipt FD/agent-runs/<UTC>-dense-conservation-rows/implementation-receipt.md (Prompt, Final response, Diff summary, Tests, Unresolved issues) and point FD/human-loop.md at it

## Dependencies

- T001 → T002 → T003.
- T004 after T002; T005 after T004; T006 after T005.
- T007 after T005 (same file, so sequential); T008 after T007.
- T009 after T008.
- T010 after T004 (it needs the element vectors); T011 after T010.
- T016 after T004 (same file); T017 after T016 and T002; T018 after T017. User Story 4 does not depend on US1–US3 results.
- T012 after T009, T011 and T018; T013–T015 last.

## Parallel Opportunities

- T010 (denseTailBenchmark.m) can be written in parallel with T005–T008 (different file), once T004 is done.
- T017 (elementSeedGreedy.m) can be written in parallel with T005–T011 once T016 is done.

## Implementation Strategy

- **MVP:** T001–T006, the H1 verdict on E. coli core. That alone answers the main question on one model.
- **Then:** H2 (T007, T008), iDopaNeuroC (T009), the benchmark (T010, T011), the element seed (T016–T018), findings and polish.
