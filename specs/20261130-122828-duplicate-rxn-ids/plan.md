# Implementation Plan: Duplicate reaction IDs: find and act on every copy

**Branch**: `20261130-122828-duplicate-rxn-ids` | **Date**: 2026-11-30 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261130-122828-duplicate-rxn-ids/spec.md`

## Summary

Five functions change:

- `findRxnIDs` returns every position of a duplicated ID and warns.
- `changeRxnBounds` and `removeRxns` act on every copy and warn.
- `verifyModel` gains an optional duplicate check.
- `addMultipleReactions` skips IDs that already exist or are repeated, with a warning.

Models without duplicates take the same code path as today. Then the whole verified test suite runs
with the change. Every failure is classified, and every test that meets a duplicate ID is listed.

## Technical Context

**Language/Version**: MATLAB R2024b+ (tested on R2025a)

**Primary Dependencies**: none new. The suite run uses `test/runScriptFile.m`, and
`getEnvironment`/`restoreEnvironment` as `runTestSuite` does.

**Storage**: run records (JSON lines, per-test diaries) in this feature folder and the session
scratch space. Only the summary tables are committed.

**Testing**: the changed and new tests of the five functions, with coverage
(`specs/20261113-142115-test-backfill-tiers/tools/run_coverage.sh`). Then every
`test/verifiedTests/**/test*.m` through a resumable runner, in two memory-capped sessions.

**Target Platform**: Linux reference machine. CI runs the change-selected tests.

**Project Type**: MATLAB toolbox (library)

**Performance Goals**: `findRxnIDs` at most 2x its current time on a model of at least 10,000
reactions without duplicates (SC-004).

**Constraints**:
- MATLAB only through the memory-capped wrapper of the reference machine. At most two suite sessions at a time with 5G each,
  because 11G was free when planned and two long-running user sessions are open.
- No warning suppression (VII-B).

**Scale/Scope**: 5 source functions, 4 existing tests extended, 1 new test, 1,175 test files run.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality**: the change makes constraints and deletions by reaction ID reach every
  reaction with that ID, so FBA after a knock-out no longer carries flux through a left-over copy.
  No formulation or solver interface changes. Principle II: `findRxnIDs`' output size changes for
  duplicated IDs only. This is approved in the spec, with a migration path (second output). New
  options and outputs default to the historical behaviour (`checkDuplicateRxns` false; the second
  output is optional).
- **Testing and reproducibility**: tests on small hand-built models (no solver except one FBA check
  in `testRemoveRxns` through the default LP solver). `testBatchAddition`'s vacuous assertions are
  rewritten. The full suite runs with duplicate-warning detection, and failures are classified
  against develop by shadowing the five functions with their develop versions (Design 7).
- **User experience and diagnostics**: one warning per call, naming each duplicated ID and its count,
  with warning identifiers (`COBRA:findRxnIDs:duplicateRxnIDs`,
  `COBRA:changeRxnBounds:duplicateRxns`, `COBRA:removeRxns:duplicateRxns`,
  `COBRA:addMultipleReactions:existingRxnIDs`). Existing messages are unchanged.
- **Performance and numerical integrity**: one extra `ismember` of `model.rxns` against the found IDs
  per `findRxnIDs` call. This is measured on Recon3DModel_301 (SC-004). There is no numerical
  change. No check is made skippable.
- **External-solver configuration audit**: N/A. No solver is invoked by the changed code. The
  suite run uses the machine's default solvers as CI does.
- **Dependency minimisation**: None.
- **Spec-driven scope control**: edit only `src/reconstruction/modelGeneration/checkDuplicateRxn.m`
  (FR-013, added after the suite run), `src/analysis/exploration/findRxnIDs.m`,
  `src/analysis/FBA/changeRxnBounds.m`, `src/reconstruction/refinement/removeRxns.m`,
  `src/reconstruction/modelGeneration/modelVerification/verifyModel.m`,
  `src/reconstruction/refinement/addMultipleReactions.m`, their tests, and this folder. No caller of
  `findRxnIDs` is changed (spec: out of scope).
- **MATLAB coding standards**: no evalc, warnings visible, try/catch in the runner records
  `ME.stack(1)`, no new `nargin` (`changeRxnBounds`' existing `nargin < 4` stays, being its
  contract), help headers updated with dated NOTEs, diary per test in the suite run.
- **Parameter-setting fidelity**: N/A.
- **Artifact placement**: tests beside their peers in `test/verifiedTests/...`. The runner, scan
  scripts and summaries go in this feature folder (`verification/`). Raw diaries and JSON stay in
  scratch, and only the summaries are committed.

**Gate result**: PASS.

## Project Structure

### Documentation (this feature)

```text
specs/20261130-122828-duplicate-rxn-ids/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md, tasks.md
├── contracts/functions.md      # the changed signatures and behaviours
├── checklists/requirements.md
├── verification/               # runner, scan, timing scripts and their summaries
├── review.md                   # results: suite classification, scan, timing
├── pr-note.md                  # PR description
└── agent-runs/<stamp>-implement/implementation-receipt.md
```

### Source Code (repository root)

```text
src/analysis/exploration/findRxnIDs.m
src/analysis/FBA/changeRxnBounds.m
src/reconstruction/refinement/removeRxns.m
src/reconstruction/refinement/addMultipleReactions.m
src/reconstruction/modelGeneration/modelVerification/verifyModel.m
test/verifiedTests/analysis/testExploration/testFindRxnIDs.m              (extended)
test/verifiedTests/reconstruction/testModelManipulation/testChangeRxnBounds.m (extended)
test/verifiedTests/reconstruction/testRefinement/testRemoveRxns.m         (new)
test/verifiedTests/reconstruction/testModelGeneration/testVerifyModel.m   (extended)
test/verifiedTests/reconstruction/testModelManipulation/testBatchAddition.m (assertions fixed, extended)
```

**Structure Decision**: existing layout. A new test is placed by Principle III-Naming beside the
other `testRefinement` tests.

## Design

1. **findRxnIDs**:
   - One requested ID with a text `model.rxns`: `find(strcmp(model.rxns, id))` gives every copy
     directly, and is faster than `ismember` (measured: 0.76x develop's time).
   - Otherwise keep `[~, rxnID] = ismember(rxnList, model.rxns)` and the numeric fallback. If
     `nnz(ismember(model.rxns, rxnList))` exceeds `numel(unique(rxnID(rxnID > 0)))` (a numeric
     unique, cheaper than a unique over the IDs), some requested ID is duplicated.
   - Only then, for each element of `rxnList`, take `find(strcmp(model.rxns, id))` (or 0), and
     concatenate them. Use a row if `rxnList` is a row with more than one element, a column
     otherwise. Build `listIndex` alongside, and warn once with ID(count) pairs.
   - Without duplicates, `listIndex` is `(1:numel(rxnList))` shaped like `rxnID`.
2. **changeRxnBounds**:
   - Call `[rxnID, listIndex] = findRxnIDs(model, rxnNameList)`.
   - Map `value` and `boundType` (when per reaction) through `listIndex` before the existing
     filtering of missing reactions. The filtering then acts element by element, as now.
   - Warn with each duplicated name, its copy count and the bound type changed.
   - The char-input branch (single name) also covers several copies.
3. **removeRxns**:
   - `removeInd = find(ismember(model.rxns, rxnRemoveList))`, which takes every copy (the order does
     not matter, because `selectRxns` is a mask).
   - Count copies per requested name, and warn when any has more than one.
   - The rest is unchanged.
4. **verifyModel**:
   - Add the parameter `'checkDuplicateRxns'` (default false).
   - After the field checks and before the empty-Errors reset: if it is on and `model.rxns` is a
     cellstr, compute the IDs that occur more than once (in order of first occurrence). If any,
     set `results.Errors.duplicateRxns`.
   - The existing printing (cell branch) and `simpleCheck` then work unchanged. Update the help.
5. **addMultipleReactions**:
   - Replace the unreachable branch. Compute
     `keep = ~ismember(rxnIDs, existingIDs) & firstOccurrence(rxnIDs)`.
   - If anything is skipped, warn with the existing IDs and the repeated IDs (separately named). If
     nothing is kept, return the model unchanged.
   - Pare `Stoichiometries(:, keep)`.
   - For per-reaction options: in the varargin loop, check the length against the original
     `rxnIDs` count (existing message), then take `values(keep)`.
   - The `rules` (with or without `genes`) and `grRules` paths use the pared values. `genes` is
     not per reaction and is not pared.
   - `rxnIDs = rxnIDs(keep)` before the model is extended, so the rest of the function sees only
     kept reactions.
6. **Tests**: hand-built 3-metabolite models, including a model with `R1` twice, built by assigning
   fields directly so that the test does not depend on `addMultipleReactions`. Coverage for each of
   the five functions through `run_coverage.sh`.
7. **Suite run** (`verification/runSuite.m` + `verification/run_suite.sh`):
   - Shards from `git ls-files 'test/verifiedTests/*'` (files named `test*.m`), split in two.
   - Each test runs through `runScriptFile` after `restoreEnvironment`, with a diary per test.
   - A `started` line is written before each test, and a result line after it. On restart, a test
     with a start but no result is recorded as `killed` (time-out or memory) and skipped.
   - Duplicate warnings are found in the diary by their message prefixes, and recorded per test.
   - The wrapper loop restarts a killed session until the shard is done.
   - **Classification**: every failed or killed test is rerun with a folder holding the five develop
     versions first on the path (`verification/baseline/`, extracted with `git show`), so that
     develop's code runs without a checkout. Results:
     - the same status on develop means pre-existing;
     - passed on develop means caused by this feature.
   - Killed tests are rerun alone with a 10G cap.
8. **Model scan** (`verification/scanModels.m`): load every `test/models/mat/*.mat` and
   `test/models/xml/*.xml` (`readCbModel`), and report the duplicated `rxns` per model.
9. **Timing** (`verification/timeFindRxnIDs.m`): Recon3DModel_301 with the develop version and the
   new version (by path shadowing), timing one ID ×1000 and the full list ×20 (median of 5).
11. **checkDuplicateRxn** (FR-013, added after the suite run):
    - before `removeRxns`, give the reactions at `removedRxnInd` temporary IDs that occur nowhere
      else in `model.rxns` (`matlab.lang.makeUniqueStrings`, base MATLAB);
    - then remove those IDs;
    - the kept copy keeps its ID, and `modelOut` holds no temporary ID.

    Test: a section in `testCheckDuplicateRxn` with a model holding the same reaction twice under
    one ID; `testMergeTwoModels` passes again. The header's line numbers move with the help.
12. **testTest4HumanFctExt** (FR-014): the two reference counts and a comment with the reasons,
    from `verification/compareTest4HumanFctExt.m`.
13. **Records**: review.md (impact, suite table, scan, timing), receipt, pr-note.md (problem, impact,
    code before/after per function, plain language, no change to the maths).

## Complexity Tracking

None.
