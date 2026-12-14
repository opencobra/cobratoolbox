# Implementation Plan: Restore the code a merge dropped

**Branch**: `20261210-163718-restore-merge-drops` | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)
**Base**: `upstream/develop` at `e431755b2`. Own branch and pull request (maintainer, 2026-12-10).

## Summary

Merge `8ff6ab99f` dropped one side's change in five conflicted files. Each is put back from the
version that was reviewed and merged, and nothing else changes:

1. `findRxnIDs.m` takes the opencobra-side content as it is (`0980528a4`).
2. `physiologicalConstraintsHMDBbased.m` gets back its 7-line `ExclList` block.
3. `listBiGGModels.m` and `changeGeneAssociation.m` get back the fork side's function terminators.
4. The registry is regenerated, after three test headers gain the section the generator requires.

## Technical Context

- **Language**: MATLAB R2025a. Every session runs through the memory-capping launcher
  (`MATLAB_SAFE`).
- **Solver**: the toolbox default LP solver (gurobi), as in CI.
- **Testing**:
  - the batch A runner: `specs/20261208-133922-blocker-batch-a/verification/run_tests.sh` and
    `runFeatureTests.m`;
  - coverage: `specs/20261113-142115-test-backfill-tiers/tools/run_coverage.sh`;
  - registry: `python3 .github/scripts/known_defects.py` (`--check`).
- **Line endings**: each file keeps its own:

  | File | Line endings | Final newline |
  |---|---|---|
  | `findRxnIDs.m` | CRLF | yes |
  | `physiologicalConstraintsHMDBbased.m` | CRLF | yes |
  | `changeGeneAssociation.m` | CRLF | no (kept) |
  | `listBiGGModels.m` | LF | yes |
  | the three tests | LF | yes |

- **Scope**: 4 source and 3 test files, and the generated registry.

## Constitution Check

- **I (correctness)**: the restored code is the reviewed behaviour of #2733 and #2737. No
  algorithm changes.
- **II (compatibility)**: `findRxnIDs` gets back its documented second output. `ExclList`
  behaves as its help says again. Calls that worked on `upstream/develop` keep their result, apart
  from the `ExclList` bounds, which are the fix.
- **III (testing)**:
  - test-first: the 38 tests fail on `upstream/develop` and pass on the fix;
  - coverage of `findRxnIDs` and `physiologicalConstraintsHMDBbased` is as before the merge;
  - no test assertion changes; only three headers gain the defects section, with "None found.".
- **IV (solver)**: no solver code is touched.
- **V / VI (scope, gate)**: five files restored, from this spec, plan and tasks, under
  `/speckit-implement`.
- **IX (placement)**: verification files go in this feature's `verification/`.
- **X (single source)**: the registry is generated, never edited by hand.
- **XI (dependencies)**: none added.
- **Privacy**: the staged diff is scanned before the commit.

Gate: **PASS**, with no violations.

## Design

### R1: `findRxnIDs.m`

Write the blob `0980528a4:src/analysis/exploration/findRxnIDs.m` byte for byte.

The fork side changed this file only by adding `end` (base `6de698345` → `22a9333bf`). The
opencobra version ends every function with `end`, so nothing of the fork side is lost.

### R2: `physiologicalConstraintsHMDBbased.m`

Insert the block from `0980528a4` between the last `end` of the `if ~strcmp(Type,'direct')`
block and the function's final `end`, with CRLF endings:

```matlab

%% reactions in ExclList keep the bounds of the input model
% (feature 20261208-133922-blocker-batch-a)
if ~isempty(ExclList)
    excluded = ismember(modelConstraint.rxns, ExclList);
    modelConstraint.lb(excluded) = model.lb(excluded);
    modelConstraint.ub(excluded) = model.ub(excluded);
end
```

**Check**: after the edit, the file's diff against `0980528a4` must hold only the fork side's
changes. That is, `diff(base→p1)` equals `diff(p2→fixed)`, up to line offsets.

### R3: terminators

- **`listBiGGModels.m`**: append `end` after the last line, as the fork side did, with LF
  endings.
- **`changeGeneAssociation.m`**:
  - insert `end` after the main function's last statement, before the blank lines that precede
    `function geneID = convertGeneID`;
  - append `end` after the local function;
  - CRLF endings, and no final newline, as the fork side had.

**Check**: `checkcode` reports no parse error, and each test passes.

### R4: headers and registry

- In the three test headers, insert before `% Authors:`:

  ```
  % Known defects documented (NOT tested, NOT fixed here):
  %     None found.
  %
  ```

- Run `python3 .github/scripts/known_defects.py`, then `--check`.

### Verification

1. **Merge audit** (`verification/merge-audit.txt`):
   - list the conflicted files from `git merge-tree --write-tree 8ff6ab99f^1 8ff6ab99f^2`;
   - list the files where `8ff6ab99f` differs from the automatic tree;
   - for each conflicted file, show the diff of each side from the base and whether it is present
     in the fix.
2. **Test-first** (`verification/test-first.txt`):
   - the 38 tests (`verification/failed-38.txt`) run with a baseline folder that holds the
     `upstream/develop` versions of `findRxnIDs.m` and `physiologicalConstraintsHMDBbased.m`;
   - expected: each fails, with the CI message.
3. **Fixed code** (`verification/test-final.txt`):
   - the 38 tests, and the four tests of the other touched files (`verification/touched-files-tests.txt`);
   - expected: all pass, or are skipped for a declared requirement.
4. **Coverage**:
   - `findRxnIDs` with `testFindRxnIDs`, through `run_coverage.sh`: expected full coverage, as in
     #2733;
   - `physiologicalConstraintsHMDBbased` with the profiler, as in batch A: expected only the 19
     documented dead or unreachable statements missed, at their new line numbers.

## Project Structure

```text
specs/20261210-163718-restore-merge-drops/
├── spec.md, plan.md, research.md, quickstart.md, tasks.md, review.md, pr-note.md
├── checklists/requirements.md
├── verification/   (merge audit, test lists, test-first, final, coverage)
└── agent-runs/<stamp>-implement/implementation-receipt.md
```

No `data-model.md` or `contracts/` are written: the feature adds no entity or interface. It
restores the interfaces of #2733 and #2737.

## Delivery

- Commit as the maintainer, without a co-author line.
- Push the branch to `origin`.
- Give a prefilled pull request link to `opencobra/cobratoolbox:develop`. The title and a short
  summary come first; then each dropped block, its impact, and the code before and after.

## Complexity Tracking

None.
