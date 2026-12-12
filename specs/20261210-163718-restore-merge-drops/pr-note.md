Restore the code the merge of #2738 dropped

## Summary

This PR fixes 38 of the 41 tests that fail on `develop` since #2738. It puts back what the hand resolution of that merge dropped: the second half of `findRxnIDs`, the `ExclList` block of `physiologicalConstraintsHMDBbased`, and the function terminators of two files. It also regenerates the defect registry. Each restored block is the version already reviewed and merged, and no behaviour is new.

## What happened

Commit `8ff6ab99f` merged opencobra `develop` (#2730, #2733, #2734, #2735, #2737) into the fork's `develop` for #2738. Seven files conflicted. Recomputing the merge with `git merge-tree` shows that every file without a conflict equals git's automatic merge. In five of the seven conflicted files, though, the hand resolution kept one side and dropped the other side's change. The CI report of #2738 has 41 failures; every PR before it had 1.

## The dropped code, and its impact

### `findRxnIDs`: the second output (37 failing tests)

#2733 gave `findRxnIDs` a second output, `listIndex`, and the expansion of duplicated reaction IDs. The merge kept only the first half of the function. So any call with more than one ID and two outputs stopped with:

> Output argument "listIndex" (and possibly others) not assigned a value in the execution with "findRxnIDs" function.

`changeRxnBounds` and other functions changed by #2733 ask for `listIndex`, so most FBA set-ups, gene deletions, OptKnock, SteadyCom and the microbiome tests stopped.

- **Before** (`develop` now): the file ends after `ismember`; there's no `listIndex` for a list, and no `warnDuplicates`, the local function the single-ID path calls.
- **After**: the file is the reviewed version of #2733, byte for byte. The fork side had only added the function terminator, and that version already has it. The restored part is:

```matlab
% a requested ID is duplicated when model.rxns holds more entries of the
% requested IDs than there are distinct positions found
if nnz(ismember(model.rxns, rxnList)) == numel(unique(rxnID(rxnID > 0)))
    listIndex = reshape(1:numel(rxnList), size(rxnID));
    return
end
% expand: every position of each requested ID, in the order of the list
...
warnDuplicates(dupIDs, dupCounts(firstPos));
end

function warnDuplicates(dupIDs, dupCounts)
...
```

### `physiologicalConstraintsHMDBbased`: `ExclList` (1 failing test)

#2737 made the documented `ExclList` work: the reactions in it keep the bounds of the input model. The merge dropped the block that does this, so `ExclList` was ignored again, silently.

- **Before** (`develop` now): no block; an `ExclList` reaction gets the bounds computed by the branches.
- **After**: the block is back, before the function's final `end`. The fork's own changes to the file are kept: the row separators, the `catch` lines and the terminator.

```matlab
%% reactions in ExclList keep the bounds of the input model
if ~isempty(ExclList)
    excluded = ismember(modelConstraint.rxns, ExclList);
    modelConstraint.lb(excluded) = model.lb(excluded);
    modelConstraint.ub(excluded) = model.ub(excluded);
end
```

The fixed file equals the opencobra version plus exactly the fork side's changes: their diffs are identical.

### `listBiGGModels`, `changeGeneAssociation`: function terminators (no failing test)

The fork side ended every function with `end`, for RunMat compatibility. In these two files the merge took the opencobra version and lost the terminators. MATLAB doesn't need them, but RunMat does. They're added back; nothing else changes.

### `test/known-defects.md`: regenerated

The registry is generated from the test headers, but it was merged by hand. It listed 906 defects: it kept 8 entries for defects #2737 fixed, and missed entries recorded on the fork side. Regenerated, it lists 1037, and `known_defects.py --check` passes.

The generator stopped on three test headers that had no "Known defects documented" section; that gap predates the merge, one on each side. Each now says "None found.":

- `testListBiGGModels`, `testLoadBiGGModel` (#2734 recorded no defect);
- `testCheckModelPropertiesSkip` (the defects of `checkModelProperties` are recorded in `testCheckModelProperties`).

No assertion changes.

## Tests (R2025a, gurobi)

- **The 38 tests**:
  - all fail on `develop` (`e431755b2`): 37 with the `listIndex` message, and the physio test on its `ExclList` assertion, as in CI;
  - all pass with this change.
- **The tests of the other touched files** pass: `testListBiGGModels`, `testLoadBiGGModel`, `testChangeGeneAssociation`, `testCheckModelPropertiesSkip`.
- **Coverage**:
  - `findRxnIDs`: 37 of 37 lines;
  - `physiologicalConstraintsHMDBbased`: 411 of 430 statements, the same 19 dead or unreachable statements as before the merge.
- **To check on this PR's CI report**: no failure from the dropped code remains.

## Not fixed here (3 failures, not from the merge)

- **`testGreedyExtremeRayBasis` and `testGreedyExtremeRayBasisResume`**:
  - they compare gurobi output bit for bit with references recorded on another machine;
  - the merge brought nothing into this function or its tests, so a solver or machine difference on the CI runner is the likely cause.
- **`testCheckThermodynamicConsistency`** ("Incorrect size(model.sense)") has failed on every CI run since 2026-11-25, before these merges.

Details: `specs/20261210-163718-restore-merge-drops/` (`review.md`, and `verification/merge-audit.txt` for the audit of all seven conflicted files).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
