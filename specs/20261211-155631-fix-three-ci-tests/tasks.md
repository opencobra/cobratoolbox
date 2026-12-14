# Tasks: Fix the three tests still failing after #2738

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [quickstart.md](quickstart.md)
**Tests**: test-first, as Principle III requires. The three failing tests are the checks; the
negative controls of D2 are added to the greedy tests.

`V` = `specs/20261211-155631-fix-three-ci-tests/verification`
`NAMES` = `{'testCheckThermodynamicConsistency', 'testGreedyExtremeRayBasis', 'testGreedyExtremeRayBasisResume'}`

Every MATLAB session runs through `MATLAB_SAFE` (`--mem 8G`), with `initCobraToolbox(false)` first
and `addpath('V')` after it, never before (the init saves the path).

## Phase 1: Setup

- [X] T001 Write the driver `V/runByName.m`. It must run tests the way
  `test/runTestSuite_Actions.m` does:
  - `cd(fullfile(CBTDIR, 'test'))`, then `runScriptFile([name '.m'])` for each name;
  - print `RESULT <name>: <status>`, then `RESULT   message: <first line>` on failure;
  - restore the working directory after each test.

## Phase 2: Foundational (test-first)

- [X] T002 On the base (`e431755b2`, before any edit), run `runByName(NAMES)` and
  `which('testCheckThermodynamicConsistency', '-all')`. Expected:
  - the three tests fail with the CI messages: "Incorrect size(model.sense)", "ecoli, P: ... bit
    for bit." and "absent options do not reproduce ... (iDopaNeuroC)";
  - `which -all` lists the `src/` script first.

  Write the path-free summary to `V/test-first.txt`; raw logs stay outside the repository.

## Phase 3: User Story 1 - The thermodynamic test that CI runs is the real one (P1)

**Goal**: the name resolves to the test under `test/verifiedTests/`.
**Independent test**: `runByName({'testCheckThermodynamicConsistency'})` passes, and `which -all`
lists the real test first.

- [X] T003 [US1] `git mv src/analysis/thermo/thermoFBA/testCheckThermodynamicConsistency.m
  deprecated/_additionalTests/testThermo/testCheckThermodynamicConsistency.m`, then check that the
  blob is unchanged (`git diff -M --stat --cached` shows a 100% rename).
- [X] T004 [US1] After `initCobraToolbox`, record `which('testCheckThermodynamicConsistency',
  '-all')` in `V/which.txt`, with the repository prefix stripped. Expected: the test under
  `test/verifiedTests/analysis/testThermo/` first, and the file in `deprecated/` after it.

## Phase 4: User Story 2 - The greedy reproduction checks pass wherever the basis is the same (P2)

**Goal**: the stored references are compared up to rounding (plan D2).
**Independent test**: both greedy tests pass by name, and their negative controls hold.

- [X] T005 [P] [US2] In `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`:
  - add the local function `sameBasisUpToRounding(A, B)` at the end of the file. It returns true
    when A and B have the same size, the same support (`abs(.) > tol`) and
    `max(abs(A(:) - B(:))) <= tol`, with `tol = 1e-12 * max(1, max(abs(B(:))))`. Use `full` on the
    differences only where needed, and keep the matrices sparse when they are;
  - in the reproduction section (about line 1298), replace `isequal(Zpos, expected.Zpos)` with
    `sameBasisUpToRounding(Zpos, expected.Zpos)`. Keep `raysFound` and `nLPSolves` with `==`, and
    keep the message;
  - add the negative controls on a copy of `expected.Zpos`, once, after the loop: one non-zero
    entry `+ 10*tol`; one non-zero entry set to 0; one zero entry set to `10*tol`; one column
    removed. Each must give false, and the unchanged copy true;
  - rewrite the section title and comment: "up to rounding", the tolerance, and why (research R2).
    The comment keeps the provenance of the reference.
- [X] T006 [P] [US2] In `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m`:
  - add the same local function at the end of the file;
  - at about line 77, replace `isequal(ZposD, reference.Zpos) && isequal(ZD, reference.Z)` with the
    helper on both pairs. Keep the message and the exact count checks;
  - add the same negative controls on a copy of `reference.Zpos`, inside the iDopaNeuroC branch
    (it is skipped without the `papers` submodule, like the comparison);
  - update the comments: the 1b paragraph says the stored baseline is compared up to rounding, and
    why; the header line on `isequal` adds that the stored baseline is the exception, compared up
    to rounding.
- [X] T007 [US2] Run `checkcode` on both tests: no new error-level message. Write it to
  `V/checkcode.txt`.

## Phase 5: User Story 3 - The record of #2739 is correct (P3)

**Goal**: the maintainer has corrected text for #2739.
**Independent test**: the text names the cause of each of the three failures and this pull request.

- [X] T008 [P] [US3] In `specs/20261211-155631-fix-three-ci-tests/pr-note.md`, after this pull
  request's description, write a section "Replacement for #2739, 'Not fixed here'". It must:
  - say the greedy tests and references arrived with #2738 from the fork side, untouched by the
    hand resolution, and fail by rounding against references from R2026a and gurobi 13.0.3;
  - say the thermodynamic failure is a stale `src` script of the same name run by CI instead of
    the test;
  - refer to this pull request for both fixes.

## Phase 6: Polish and delivery

- [X] T009 Run `runByName(NAMES)` on the fixed branch. Expected: three passed. Write the summary
  to `V/test-final.txt`.
- [X] T010 [P] Run `python3 .github/scripts/known_defects.py --check`: exit 0. Append the result to
  `V/test-final.txt`.
- [X] T011 [P] Write `git diff --stat -M upstream/develop -- src test deprecated` to
  `V/diff-scope.txt`. Expected: the rename and the two greedy tests only.
- [X] T012 Write the records:
  - `specs/20261211-155631-fix-three-ci-tests/review.md`;
  - `pr-note.md`: the title, a short summary first, then each defect with its impact and the code
    before and after;
  - the receipt `agent-runs/<UTC>-implement/implementation-receipt.md`.

  Mark this file's tasks [X].
- [X] T013 Stage only the rename, the two tests and this feature's directory. Do not stage
  `CLAUDE.md`, `.specify/feature.json`, the submodule pointers (`papers`, `tutorials`,
  `external/analysis/octave-networks-toolbox`) or `specs/20261125-161147-blocker-fixes-two/pr-note.md`.
  Scan the staged diff for machine details, paths, keys, licences and private names.
- [X] T014 Commit as the maintainer, with no co-author line. The subject is "Fix the three tests
  still failing after #2738", in present tense and at most 72 characters.
- [X] T015 Push the branch to `origin`. Write the prefilled compare link for
  `opencobra/cobratoolbox` `develop...farid-zare:cobratoolbox:20261211-155631-fix-three-ci-tests`
  (under about 8000 characters), with the title and body from `pr-note.md`, and report it with the
  #2739 replacement text.

## Phase 7: User Story 4 - A greedy reproduction failure says what differs (P2, added 2026-12-12)

**Goal**: the next CI run of #2739 says what differs (plan D4).
**Independent test**: both greedy tests pass by name, and altered copies give descriptions that
name their difference.

- [X] T016 [P] [US4] In `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`, add
  the local functions `basisDifference(A, B)` and `runEnvironment()` after `sameBasisUpToRounding`;
  append to the reproduction message (about line 1303) the difference, `raysFound` and `nLPSolves`
  with their reference values, and the environment, through `assert(cond, '%s', message)`; extend
  `assertSameBasisControls` with the description checks of D4; update the section comment.
- [X] T017 [P] [US4] The same in
  `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m` (about line 84):
  differences for `Zpos` and `Z`, the three counts with their reference values, the environment.
- [X] T018 [US4] Run `checkcode` on both tests: no new message. Append to `V/checkcode.txt`.
- [X] T019 [US4] In one MATLAB session: `runByName({'testGreedyExtremeRayBasis',
  'testGreedyExtremeRayBasisResume'})`, then print the descriptions of the altered copies of both
  references and `runEnvironment()` (through a copy of the two functions in `V/describeAltered.m`,
  checked identical to the test's). Expected: two passed, and each description names its change.
  Write the summary to `V/test-us4.txt`.
- [X] T020 [US4] Update `V/diff-scope.txt`, `review.md` (US4, the coverage exemption of
  `runEnvironment`), `pr-note.md` (corrected #2739 text: 39 of 41 fixed so far, the diagnostics),
  and a receipt `agent-runs/<UTC>-implement-us4/implementation-receipt.md`. Mark T016-T021 [X].
- [X] T021 [US4] Stage only the two tests and this feature's directory (not `CLAUDE.md`,
  `.specify/feature.json`, the submodule pointers or `specs/20261125-161147-blocker-fixes-two/pr-note.md`);
  scan for machine details, paths, keys, licences and private names; commit as the maintainer
  without a co-author line ("Report what differs when a greedy reproduction check fails"); run
  `known_defects.py --check`; push `20261210-163718-restore-merge-drops` to `origin` (updates #2739).

## Phase 8: User Story 5 - A failed fixture reproduction traces the LP that diverged (P2, added 2026-12-12)

**Goal**: the next CI run of #2739 names the LP whose ray first differs on the fixture (plan D5).
**Independent test**: the greedy test passes by name, and the controls' traces name the altered ray
and its LP.

- [X] T022 [US5] In `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`: build
  the options once per configuration in the reproduction loop (about line 1302), compute the check,
  append `' Trace: '` and `reproductionTrace(...)` to the message only when it fails, then
  `assert(reproduced, '%s', reproMessage)`; add `reproductionTrace`, `nonDefaultLPParameters`,
  `parameterValue` and `assertTraceControls` after `runEnvironment`; call
  `assertTraceControls(sparseModel, optionsP, ZposP, reference.ecoli.P.Zpos)` after
  `assertSameBasisControls`; update the section comment (US5).
- [X] T023 [US5] Run `checkcode` on the test: no new message. Append to `V/checkcode.txt`.
- [X] T024 [US5] In one MATLAB session: `runByName({'testGreedyExtremeRayBasis'})`, then print the
  controls' traces and the objective digests of the P search on this machine (through
  `V/traceControls.m`, which calls the test's functions copied verbatim and checked identical).
  Expected: passed; each trace names its ray; the digests recorded. Write `V/test-us5.txt`.
- [X] T025 [US5] Update `V/diff-scope.txt`, `review.md` (US5, the coverage exemption of the trace
  line), `pr-note.md` (the #2739 text: what the US4 messages showed and the trace), and a receipt
  `agent-runs/<UTC>-implement-us5/implementation-receipt.md`. Mark T022-T026 [X].
- [X] T026 [US5] Stage only the test and this feature's directory (not `CLAUDE.md`,
  `.specify/feature.json`, the submodule pointers or `specs/20261125-161147-blocker-fixes-two/pr-note.md`);
  scan for machine details, paths, keys, licences and private names; commit as the maintainer
  without a co-author line ("Trace the LP that diverges when the greedy reproduction fails"); run
  `known_defects.py --check`; push `20261210-163718-restore-merge-drops` to `origin` (updates
  #2739); fast-forward `20261212-004140-defect-fixes` to it.

## Phase 9: User Story 6 - No sign left to the library (P1, added 2026-12-13)

**Goal**: the same call gives the same rays on another MATLAB release (plan D6).
**Independent test**: the greedy tests pass by name here; CI passes the fixture reproduction.

- [X] T027 [US6] Copy the experiments that reproduce the CI failure (`signsearch.m`, `flip811.m`,
  `qsign.m`, `qrot.m`, `qstab.m` and their outputs) to `verification/us6/`; write research R6 and
  correct the sentence of R5 about the rotation of the bias basis.
- [X] T028 [US6] In `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`: QR with
  a positive diagonal in `initOrthogonalBias`; always-oriented direction in `targetedObjective`
  (remove `canonical`/`canonicalDirection`); header history, hook description, comments.
- [X] T029 [US6] Run by name `testGreedyExtremeRayBasis`, `testGreedyExtremeRayBasisResume`,
  `testNullspaceAccuracyTarget`, `testCheckNullspaceBasis`. Regenerate each stored reference whose
  comparison fails (generator in `verification/us6/`), update the test comments, rerun until all
  pass. Write `verification/test-us6.txt`.
- [X] T030 [US6] `checkcode` on the changed files (no new message), `known_defects.py --check`,
  `verification/diff-scope.txt`, `review.md`, `pr-note.md`, receipt
  `agent-runs/<UTC>-implement-us6/implementation-receipt.md`.
- [X] T031 [US6] Stage only the changed source, tests, references and this feature's directory;
  privacy scan; commit as the maintainer without a co-author line; push to `origin`.

## Dependencies

- T001 comes before T002; T002 comes before T003, T005 and T006 (test-first).
- US1 (T003-T004), US2 (T005-T007) and US3 (T008) are independent of each other.
- T009-T015 come after all three stories, in order, except the [P] pairs.
- US4 (T016-T021) comes after T015, on the branch of #2739: T016 and T017 in parallel, then T018 to
  T021 in order.
- US5 (T022-T026) comes after T021, on the branch of #2739, in order.

## Parallel opportunities

- T005 and T006 (different files), and T008.
- T010 and T011.
- The MATLAB runs share one machine, so they run one at a time, under the memory cap.

## Implementation strategy

US1 alone clears the oldest failure, and is the MVP. US2 clears the other two. All of it ships in
one pull request, because all of it fixes the CI report of #2738.
