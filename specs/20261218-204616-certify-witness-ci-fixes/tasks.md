# Tasks: Fix the two CI failures of the certified zero flux pull request

**Input**: `specs/20261218-204616-certify-witness-ci-fixes/` (spec.md, plan.md, research.md,
contracts/certifyFluxSigns.md, quickstart.md)

**Tests**: requested (test-first, Principle III). All MATLAB runs go through
`~/.local/bin/matlab-safe`, from the worktree, initialised with
`initCobraToolbox(false, 'agent')` plus solver probing (never `savepath`).

`F` = `specs/20261218-204616-certify-witness-ci-fixes`

## Phase 1: Setup

- [X] T001 Write `F/verification/runTestsByName.m`: function `runTestsByName(names)`; agent-mode init of
  the worktree; probe every solver of `SOLVERS` except cplex variants and mosek with
  `changeCobraSolver(name, type{1}, 0, 1)` and set `.working`/`.installed`;
  `changeCobraSolver('gurobi', 'all', 0)`; for each name `cd(fullfile(CBTDIR, 'test'))`,
  `runScriptFile([name '.m'])` as `test/runTestSuite_Actions.m` does; print
  `RESULT <name>: <status>` and, on failure, the message and the stack (file:line) of the error
- [X] T002 [P] Write `F/verification/trace_seed3.m`: e_coli_core, seed 3, barrier without
  crossover (`'Method', 2, 'Crossover', 0, 'zeroNoise', 0`), `certifyFluxSigns` with
  `certTol = 1e-9`; print witnessFeasible, residualBefore/After, method, nUndecided, the
  largest |v| among undecided entries, and whether the certified signs match `v`
- [X] T003 [P] Write `F/verification/margins.m`: for gurobi Threads in {1, 2, 4, default} (set
  through the solver parameter passed to `solveCobraLP`, and for the QP of `cycleFreeFlux`
  through `changeCobraSolverParams('QP', ...)` or the gurobi parameter mechanism the toolbox
  offers; record which) and seeds 1:20, evaluate every tolerance-based assertion of section (b)
  of `testCertifyFluxSigns` (witness feasible; ||S w||inf vs certTol; bound violation vs
  certTol; max |v| of undecided vs feasTol; vertex case max margin vs 1e-10) and the loop-model
  results of `testCycleFreeFlux` (sections (a)-(i): ||S v - b||inf and bound violation vs their
  tolerance; recorded residuals); print one line per assertion: worst value, tolerance, ratio
  - Done: the thread count is set by a `gurobi.env` file in the current folder (gurobi reads it
    whenever it creates an environment), which also reaches the QP inside `cycleFreeFlux`.
    The runner is named `runTestsByName` (a `run_tests.m` of a submodule shadowed the first name).

## Phase 2: Foundational (test-first, on the base `cf1f85328`)

- [X] T004 Run `runTestsByName({'testCertifyFluxSigns', 'testCycleFreeFlux'})` on the base; save to
  `F/verification/tests-first.txt`. Expected: testCertifyFluxSigns fails at line 130;
  testCycleFreeFlux passes locally (the CI failure is shown by its margin in T005)
- [X] T005 Run `trace_seed3` and `margins` on the base; save to `F/verification/trace-first.txt`
  and `F/verification/margins-first.txt`

## Phase 3: User Story 1 - A feasible flux is certified when the correction touches a bound (P1)

**Goal**: FR-001, FR-002, FR-003, FR-008. **Independent test**: testCertifyFluxSigns passes;
the seed-3 witness is feasible.

- [X] T006 [US1] In `src/analysis/FBA/certifyFluxSigns.m`, line 164: `outside = free & (wNew <
  lb | wNew > ub);` and update the comment of that block; add one sentence to the help NOTE:
  an entry the correction would move outside its bounds is held at its previous value and the
  correction repeated, so the witness is never clipped
- [X] T007 [US1] Run `trace_seed3` (save `F/verification/trace-final.txt`) and
  `runTestsByName({'testCertifyFluxSigns'})`; both must pass the acceptance scenarios of US1

## Phase 4: User Story 2 - The regularised-path check has a justified margin (P1)

**Goal**: FR-004, FR-006. **Independent test**: testCycleFreeFlux passes by name.

- [X] T008 [US2] In `test/verifiedTests/analysis/testThermo/testCycleFreeFlux.m` (exact-zero
  section): add `regularisedTol = 10 * feasTol` and `meetsRegularised` with a comment giving
  the reason (the regularised QP solves S*v = b to the solver's feasibility tolerance, equal to
  feasTol, on its scaled problem; 10 is the factor of cycleFreeFlux's default eta); use it in
  section (c), and in section (i) for the pdco result when `pdcoInfo.applied` is false (keep
  `meetsConstraints` when it is true); no other assertion changes unless T010 shows it
- [X] T009 [US2] Run `runTestsByName({'testCycleFreeFlux'})`; it must pass

## Phase 5: User Story 3 - The sections that never ran on CI have a margin (P2)

**Goal**: FR-005, SC-004. **Independent test**: every worst value is at most half its
tolerance.

- [X] T010 [US3] Run `margins` after T006 and T008; save `F/verification/margins-final.txt`;
  for any assertion with worst value above half its tolerance, fix it in the test with a
  justified tolerance or an exact check, and rerun
  - Done: every worst value is within half its tolerance except `b.||S w||inf` (0.944 certTol),
    which is the function's own feasibility criterion: when `witnessFeasible` holds, the
    residual is at most certTol by construction, so the assertion cannot fail independently. No
    change.

## Phase 6: Polish & cross-cutting

- [X] T011 Line coverage of `certifyFluxSigns` by `testCertifyFluxSigns` (MATLAB profiler,
  `F/verification/coverage.m`, log `coverage.txt`); every executable line covered or listed as
  an exemption in the test header (III-Coverage)
  - Done: 155 of 172 lines ran at first; cases added to `testCertifyFluxSigns` (overshoot below
    certTol, FR-013; `lsqminnorm` fallback; senses and a coupling row without d/dsense; every
    entry forced and at its bound; a model without rows; printLevel; the sense-length error).
    The no-row case found FR-012, fixed in `certifyFluxSigns`. Final: 174 of 175, line 269
    exempted (unreachable for finite data). The new assertions fail on the base function
    (`verification/newcases-on-base.txt`).
- [X] T012 Run `runTestsByName({'testCertifyFluxSigns', 'testCycleFreeFlux',
  'testCheckModelProperties'})`; save `F/verification/test-final.txt`; all pass
- [X] T013 [P] `python3 test/known_defects.py --check`; `checkcode` on the three files (counts
  not higher than on the base); save `F/verification/checks.txt`
- [X] T014 Write `F/review.md` (what changed, why, evidence, residual risks) and `F/pr-note.md`
  (the text for the pull request: each defect, its impact, code before and after; open issue:
  the drop step zeroes entries of any magnitude, a design decision left to the function's
  author); no quotation of the request that started the work (FR-011)
- [ ] T015 Write `F/agent-runs/<UTC>-implement/implementation-receipt.md` (Prompt = the
  implement command text; Final response; Diff summary; Tests; Unresolved issues)
- [ ] T016 Stage only `src/analysis/FBA/certifyFluxSigns.m`, the changed test files and `F/`;
  never the submodule links, `CLAUDE.md` or `.specify/feature.json`; privacy scan of the
  staged diff (no machine paths, user names, keys, licences, private project names); commit as
  farid without a co-author line
- [ ] T017 Push the branch to the pull request's head branch (`rmtfleming/cobratoolbox`,
  `develop`; maintainer edits are allowed) as a fast-forward of `cf1f85328`; if refused, push to
  the maintainer's fork and give the prefilled link for a new pull request

## Dependencies

- T001-T003 before T004-T005; T004-T005 before T006 and T008 (test-first).
- US1 (T006-T007) and US2 (T008-T009) are independent; US3 (T010) after both.
- T011-T015 after T010; T016 after T011-T015; T017 last.

## Parallel opportunities

- T002 and T003 (different files). US1 and US2 touch different files and can be done in either
  order. T013 alongside T011.

## Implementation strategy

MVP: US1 and US2 together (both CI failures). US3 is required before pushing, since CI has not
run the later sections.
