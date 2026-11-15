# Tasks: Seed greedyExtremeRayBasis from a LUSOL nullspace and sparsify the remaining directions

**Input**: `specs/20261115-192306-greedy-lusol-sparse-basis/` (spec.md, plan.md, research.md, data-model.md,
contracts/greedyExtremeRayBasis-interface.md, quickstart.md)

**Tests**: required by Constitution III; one test file per function. Every test task is in
`test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`.

**Files**:
- G = `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m` (the only source file edited)
- T = `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`

## Format: `[ID] [P?] [Story] Description`

## Phase 1: Setup

- [ ] T001 Record the pre-change reference outputs in `specs/20261115-192306-greedy-lusol-sparse-basis/measurements/`:
  - run the unchanged G (develop `1cf14bd32`) on the ecoli_core fixture and on the Recon3T fixture (from T002), with
    `rng(1)`, gurobi, and settings P (`sparseBasis = false`) and D (defaults);
  - save `Zpos`, `raysFound` and `nLPSolves` to `measurements/reproductionReference.mat`;
  - run the fast-mode `testAll` baseline and save its log as `measurements/testAll-before.log`.
- [ ] T002 [P] Create the fixture `test/verifiedTests/analysis/testTopology/greedyRecon3TfullRankFR.mat` holding:
  - `N = model.S(:, model.SConsistentRxnBool)` from
    `/home/rfleming/drive/sbgCloud/projects/variationalKinetics/repo/data/interim/Recon3T_problem_3_fullRankFR.mat`;
  - `provenance`: source path, bytes, date, extraction expression, `size`, `nnz`, `full(sum(abs(N(:))))`, and a
    SHA-256 of `find(N)` triples (research R5).

  Save with `-v7` and check that it is no more than 0.2 MB. Write the script that builds it to
  `specs/.../research/recordRecon3TFixture.m`.

## Phase 2: Foundational (blocking)

- [ ] T003 In G, parse and validate the new params with `isfield` defaults, raising
  `greedyExtremeRayBasis:invalidParam` on bad values:
  - `lusolSeed` (true);
  - `remainingDirections` (`'pooled'` | `'search'` | `'milp'`);
  - `remainingPoolSize` (10);
  - `milpTimeLimit` (300);
  - `testHook.lusolUnavailable`;
  - change the `sparseBasis` default to false (FR-010).

  Add every new status field to EVERY early-return path through one local function `addLusolStatus` (contract), as
  `addSparseBasisStatus` does.
- [ ] T004 In G, before the `getNullSpace` call (now around line 594):
  - compute `lusolAvailable = any(strcmp(computer('arch'), {'glnxa64','maci64'})) && ~isempty(which('lusol_obj'))`,
    false under the test hook;
  - when LUSOL is unavailable, `getNullSpace` is not called: `Z = null(full(model.S'))'` (R8);
  - when LUSOL is unavailable and the seed or `'pooled'`/`'milp'` is requested, issue ONE visible
    `warning('greedyExtremeRayBasis:noLUSOL', ...)` naming `computer('arch')` and saying the seed and the pooled
    completion are skipped.
- [ ] T005 In G, add the local function `[priv, zpriv] = privateRows(Zt)`, where `Zt` is `m x d`, the transpose of
  the existing `Z` after `Z = Z'`:
  - for each column, the row non-zero only in that column with the largest magnitude, after zeroing entries below
    `1e-9 * colmax`;
  - returns an empty `priv` if some column has none.

  Add `lam = lambdaCoordinates(W, priv, zpriv)` for `W` (`k x m`), giving `k x d`.

**Checkpoint**: params, the availability check and the coordinates are in place; behaviour is otherwise unchanged
with `lusolSeed = false, remainingDirections = 'search'`.

## Phase 3: User Story 1 - start from the LUSOL basis (P1) 🎯 MVP

**Goal**: by default, hold every sign-definite LUSOL column first (FR-001, FR-002, FR-005). Warn when LUSOL is
unavailable (FR-003). Reproduce earlier releases with the documented settings (FR-004).

**Independent test**:
- ecoli_core: `status.lusolSeedKept == 6`, complete.
- Recon3T fixture: 220 kept, complete.
- No-LUSOL hook: one warning, complete.
- Reproduction settings: equal to the T001 references.

### Tests for User Story 1

- [ ] T006 [P] [US1] In T, add the section "LUSOL seed". On the ecoli_core fixture and the Recon3T fixture
  (`rng(1)`, defaults), assert:
  - `outcome 'complete'`;
  - `status.lusolSeed == 'on'`;
  - `lusolSeedCandidates` and `lusolSeedKept` = 6 and 220;
  - `lusolSeedRejected == 0`;
  - `Zpos >= 0`;
  - every row's scaled residual at most `acceptanceTarget`;
  - rank `d`.

  For ecoli, also assert that every seed row equals a sign-definite LUSOL column up to scale (support identical).

  Update T's header (III-Coverage) with:
  - the tier;
  - why the genome-scale Recon3T fixture is used (user directive; it is the instance whose 16 mixed-sign directions
    exercise the pooled completion);
  - the new coverage exemptions.
- [ ] T007 [P] [US1] In T, add the section "no LUSOL". With `param.testHook.lusolUnavailable = true` on ecoli_core:
  - `lastwarn` id is `greedyExtremeRayBasis:noLUSOL` and the message contains `computer('arch')`; the warning
    appears exactly once (count with a warning-capturing helper that keeps it visible; no `evalc`);
  - `status.lusolSeed == 'unavailable'`;
  - complete.
- [ ] T008 [P] [US1] In T, add the section "reproduction". With `lusolSeed = false, remainingDirections = 'search'`
  and `sparseBasis` true (then false), assert `isequal` against `measurements/reproductionReference.mat` copied into
  the test folder as `greedyReproductionReference.mat`: `Zpos`, `raysFound`, `nLPSolves`.

  Keep the existing `greedyBiasOffBaseline.mat` section, adding `lusolSeed = false, remainingDirections = 'search'`
  to its params.
- [ ] T009 [P] [US1] In T, add the section "initialBasis precedence". Supply 2 exact rays of ecoli_core, one of them
  equal to a LUSOL seed. Assert:
  - they are the leading rows unchanged;
  - `initialBasisKept == 2`;
  - `lusolSeedDependent >= 1`;
  - complete.

  Also run in right mode on `S'` and assert symmetry: same weight, transposed shape.

### Implementation for User Story 1

- [ ] T010 [US1] In G, after the supplied-basis partition (now around lines 598-626), build the seed:
  - sign-definite columns of `Zt` at relative tolerance 1e-9;
  - flip the all-non-positive ones;
  - zero entries below the tolerance.

  Then pass `[keptBasis; seedRows]` through `partitionInitialBasis(..., model.S, acceptanceTarget)`. Map the result
  so the supplied vectors keep precedence (indices `> nKept` are seeds), and set `keptBasis`/`nKept` and the
  `lusolSeed*` status counts. The `status.initialBasis*` fields still describe only the caller's vectors.
- [ ] T011 [US1] In G, make sure restarts, the checkpoint, `biasC` (orthogonal bias), `nonZeroColumnsBool` and the
  sparseBasis state all start from the extended `keptBasis`. They already read `keptBasis`/`nKept`; verify by
  reading lines 626-760 and fix any that read the supplied partition instead.
- [ ] T012 [US1] Run T sections T006-T009 with `matlab -batch` (worktree `src` first on the path) and fix until they
  pass. Record the commands and output in the receipt.

**Checkpoint**: US1 independently testable; MVP.

## Phase 4: User Story 2 - sparse remaining directions (P2)

**Goal**: the default `'pooled'` completion (option (g)) and the opt-in `'milp'` exchange (FR-006, FR-013, FR-014).

**Independent test**:
- ecoli_core default weight is 238, the exact minimum, for seeds 1-3.
- The Recon3T fixture's weight is at most the Gate 2 margin.
- `'milp'` on ecoli is certified at 238.

### Tests for User Story 2

- [ ] T013 [P] [US2] In T, add the section "pooled completion".
  - ecoli_core fixture, `rng(s)` for s = 1:3, defaults: `nnz(Zpos) == 238` (`F.exactWeight`), complete,
    `remainingDirections == 'pooled'`, `raysPooled == 5`.
  - Recon3T fixture, `rng(1)`: complete, `nnz(Zpos) <= <Gate 2 margin>`, `raysPooled + lusolSeedKept == 236`.
  - A comment states the tolerance and that 238 is the enumerated exact minimum.
- [ ] T014 [P] [US2] In T, add the section "MILP exchange". On ecoli_core with `remainingDirections = 'milp'`
  (`prepareTest` requires a MILP solver; skip otherwise), assert:
  - `globalMinimumCertified`;
  - `nnz(Zpos) == 238`;
  - `nMilpSolves > 0`.

  Then run `'milp'` with `testHook.noPoolGreedy = true`, so the completion stops short of the minimum. Assert:
  - `nMilpExchanges > 0`;
  - the weight reaches 238;
  - every exchanged ray passed the exact support check (`status.nMilpSolves` at least the number of exchanges).

### Implementation for User Story 2

- [ ] T015 [US2] In G, add the local function `pooledCompletion` (plan step 4). Inputs: `Zt`, `priv`, `zpriv`, the
  held rows, `K`, `maxTime`, the solver args, `printLevel`. It runs:
  - rounds on uncovered metabolites, `randperm` draws only;
  - λ-space LPs via `solveCobraLP`: `A = [Zt; Zt(i,:)]`, `csense` `'G'` then `'E'`, `lb = -inf`, `c = Zt'*ones`;
  - unreachable marking;
  - acceptance of the sparsest candidate per round by rank of `[Λ; λ]`, with tolerance `1e-8 * max(1, norm(·,inf))`;
  - orthogonal-complement completion with sign retry;
  - the final pool greedy (skippable only through `testHook.noPoolGreedy`).

  Returns rows, counts and `nPooledLPs`. Clip with `max(Zt*λ, 0)` and zero entries below `1e-12*max`.
- [ ] T016 [US2] In G, call `pooledCompletion` after the seed when `remainingDirections` is `'pooled'` or `'milp'`,
  LUSOL is available, `priv` is non-empty, and `nKept < d`. Pass the result through `partitionInitialBasis` against
  the current `keptBasis` (rejected rays are left for the search), and extend `keptBasis`. Set:
  - `status.raysPooled`;
  - `nLPSolves += nPooledLPs`;
  - `'pooledFellBack'` when `priv` is empty.
- [ ] T017 [US2] In G, add the local function `milpExchange` (plan step 5; research R4). It runs only for `'milp'`
  and acts on the rays after the caller's kept vectors and the seed:
  - in decreasing support, for each ray build `g_k = B'((BB')\e_k)` scaled to unit mass;
  - solve two MILPs via `solveCobraMILP` with `timeLimit = milpTimeLimit`, `relMipGapTol = 0` and
    `feasTol = intTol = 1e-9` (R7);
  - verify each candidate exactly on its support `S` (`z > 0.5`): `null(full(N(S,:)'))` non-empty, then an LP for a
    non-negative vector there with coordinate `>= δ`; use that vector, never the MILP's `w` (R4);
  - accept a strictly sparser verified vector that passes the acceptance test;
  - repeat passes until there is no replacement or `maxTime`.

  Sets `globalMinimumCertified` only if the last pass had every MILP at `stat == 1` and no replacement. Without
  LUSOL it runs on the basis the search returned (after the search loop).
- [ ] T018 [US2] Run the T sections of T013 and T014 and fix them until they pass. Then set the Recon3T margin in
  T013 from the T020 benchmark, as approved at Gate 2.

## Phase 5: User Story 3 - benchmark (P3)

**Goal**: one reproducible benchmark that decides and records the default (FR-007, FR-012).

- [ ] T019 [P] [US3] Write `specs/20261115-192306-greedy-lusol-sparse-basis/measurements/benchmark.m`. It runs, on
  the full Recon3T fullRankFR instance and the ecoli_core fixture, with seeds 1:5 and gurobi:
  - P (`lusolSeed = false, remainingDirections = 'search', sparseBasis = false`);
  - D (the same with `sparseBasis = true`);
  - S (`remainingDirections = 'search'`);
  - the new default;
  - `'milp'` with seed 1 only.

  It records outcome, rays, `nnz`, `maxRowSupport`, time, `nLPSolves`, `lusolSeedKept`, `raysPooled`, residual and
  `globalMinimumCertified`, and writes `measurements/benchmark.csv` and `.log`.
- [ ] T020 [US3] Run T019 and write `measurements/benchmark.md` with:
  - the medians;
  - SC-001 (median time at most 2 × the P median);
  - SC-002 (median weight strictly below S, and against the margin);
  - SC-003 (ecoli 238).

  Add the research R4 certificate result for Recon3T.

## Phase 6: Polish & cross-cutting

- [ ] T021 In G's help text, add:
  - OPTIONAL INPUT entries for every new param;
  - OUTPUTS entries for every new status field;
  - the NOTE "CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, November 2026, feature 20261115-192306-greedy-lusol-sparse-basis",
    with the measured T020 effect, the `sparseBasis` default change and the reproduction settings (FR-009);
  - a printLevel 1 summary line (seeded, pooled, LPs).
- [ ] T022 [P] Static check of G and T with `checkcode`, and the MATLAB standards (VII):
  - no `evalc`;
  - warnings have identifiers and are visible;
  - try/catch rethrows with stack;
  - no `nargin`.
- [ ] T023 Run `testGreedyExtremeRayBasis`, `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis` and
  `testNullspaceAccuracyTarget`, then the fast-mode `testAll`. Compare with T001: no test that passed before may fail
  after. Save `measurements/testAll-after.log`.
- [ ] T024 Write the implementation receipt
  `specs/20261115-192306-greedy-lusol-sparse-basis/agent-runs/<UTC>-lusol-pooled/implementation-receipt.md`
  (Prompt, Final response, Diff summary, Tests, Unresolved issues). Update `human-loop.md`.

## Dependencies

- T002 first, then T001, which uses T002's fixture.
- Then T003 → T004 → T005.
- US1 (T006-T012) depends on Phase 2.
- US2 (T013-T018) depends on US1, because the completion starts from the seed.
- US3 (T019-T020) depends on US2.
- Polish (T021-T024) is last.
- T018's margin depends on T020 and Gate 2.

## Parallel opportunities

- Test sections T006-T009 ∥ each other. They are separate `%%` sections of the same file, so write them in one
  edit pass.
- T013 ∥ T014.
- T019 ∥ T015-T017, because it depends only on the contract.
- T022 ∥ T023.

## Implementation strategy

- **MVP = US1**: the seed with the warning and reproduction. That alone gives a 2.6× speed-up on Recon3T at the same
  weight.
- **Then US2**: pooled completion (exact on ecoli, 31,700 on Recon3T), and the opt-in MILP.
- **Then US3**: the benchmark that fixes the margins.
- Each phase ends with its T sections passing.
