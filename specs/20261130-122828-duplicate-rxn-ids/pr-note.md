Duplicate reaction IDs: constrain, remove and find every copy, and stop creating them

## Summary

A COBRA model can contain two reactions with the same ID in `model.rxns`. When it does, the
toolbox's functions that work on a reaction by its ID act on the first copy only, and say
nothing. A knock-out or a constraint therefore leaves the second copy active, and the results
describe a model in which the reaction still carries flux.

This PR makes the toolbox act on every copy and tell the user. It changes six functions:

| Function | Before | After |
|---|---|---|
| `findRxnIDs` | the first position only, silently | every position, with a warning |
| `changeRxnBounds` | changes the first copy only | changes every copy, with a warning |
| `removeRxns` | removes the first copy only | removes every copy, with a warning |
| `verifyModel` | accepts duplicate IDs | new option `checkDuplicateRxns` reports them as an error |
| `addMultipleReactions` | warns, then adds the ID a second time | skips IDs that exist or repeat, with a warning |
| `checkDuplicateRxn` | removes a duplicate by its ID | removes it by position, so the kept copy stays when both share the ID |

For a model without duplicate reaction IDs, nothing changes: the same results, and no new
warnings.

## The problem

Here is a small model with two metabolites. `R1` turns A into B, `EX_A` supplies A, and `EX_B`
drains B (the objective). `R1` is listed twice, as can happen after a merge, a manual edit or
`addMultipleReactions`:

```matlab
model.rxns = {'R1'; 'EX_A'; 'EX_B'; 'R1'};
model.S    = [-1  1  0 -1;     % A
               1  0 -1  1];    % B
model.lb   = [0; -10; 0; 0];
model.ub   = [10; 10; 10; 5];
```

Before this PR (verified with R2025a):

| Call | Result |
|---|---|
| `findRxnIDs(model, 'R1')` | `1`: the first copy only, with no message |
| `changeRxnBounds(model, 'R1', 0, 'u')` | `ub = [0 10 10 5]`: the second copy keeps its bound of 5 |
| `removeRxns(model, {'R1'})` | `rxns = {'EX_A'; 'EX_B'; 'R1'}`: the second copy stays |
| `verifyModel(model, 'simpleCheck', true)` | `true` |
| FBA after "knocking out" R1 with `changeRxnBounds(model, 'R1', 0, 'b')` | objective 5, not 0 |

In terms of the LP, the two copies are two columns, v1 and v4, of S with the same ID. Before,
a knock-out set `lb(1) = ub(1) = 0` only. Mass balance (`S v = 0`) still allows
`v_EX_B = v4 <= 5`. After this PR, both v1 and v4 are fixed to 0, so `v_EX_B = 0`. The LP
itself is built exactly as before. What changes is which columns a constraint or removal
reaches.

This matters most in the most common uses of these functions: gene and reaction knock-outs,
disease modelling (for example, constraining the reaction of a causal gene in an inherited
metabolic disease), and diet or medium constraints. Nothing warned the user that the model they
analysed still contained the reaction.

Two more problems were found in `addMultipleReactions`:

- Since 2020 it contained code to skip IDs that are already in the model. That code could never
  run, because `exist('varargin','var')` is always true in a function that declares
  `varargin`. It was also wrong: `setdiff` sorted the IDs, so they no longer matched the
  columns of `Stoichiometries`, and the mask `ismember(existing, rxnIDs)` had the wrong length,
  so every column was dropped.
- `testBatchAddition` asserted that a repeated or existing ID makes `addMultipleReactions` fail.
  Both assertions called it on a model without the metabolites `A`, `b`, `c`, so they passed
  because of the "metabolites are not part of the model" error. Duplicate handling was not
  tested.

## The changes

### `findRxnIDs`: every position of a duplicated ID

**Before:**

```matlab
[~,rxnID] = ismember(rxnList,model.rxns);   % ismember gives the first match only
```

**After** (simplified):

```matlab
% one ID: strcmp finds every copy (and is faster than ismember)
if numel(rxnList) == 1 && iscellstr(model.rxns)
    rxnID = find(strcmp(model.rxns, rxnList{1}));   % 0 if absent
    ...
end
[~,rxnID] = ismember(rxnList,model.rxns);
% does any requested ID occur more than once?
if nnz(ismember(model.rxns, rxnList)) == numel(unique(rxnID(rxnID > 0)))
    return                                     % no: the output is exactly as before
end
% yes: every position of each requested ID, in the order of the list, with a warning
```

- **The output.** `findRxnIDs(model, 'R1')` now returns `[1; 4]`. For a list,
  `findRxnIDs(model, {'EX_A'; 'R1'; 'X'})` returns `[2; 1; 4; 0]`: each ID's positions in
  list order, and 0 for an ID that is not in the model.
- **The warning** names every duplicated ID with its count:
  `findRxnIDs: these reaction IDs occur more than once in model.rxns, and all their positions are returned: R1 (2 times)`.
  Its identifier is `COBRA:findRxnIDs:duplicateRxnIDs`.
- **A new optional second output, `listIndex`,** tells which ID of the list each position
  belongs to. For the list above it is `[1; 2; 2; 3]`.

**Interface change.** For a model with duplicate IDs, the output can now have more elements than
the input list. A caller that pairs the output with its input position by position will now stop
with a size error, or receive more elements, where before it silently used the first copy. On
develop, about 40 of the 116 calls in `src` do this, for example `fluxVariability` line 359 and
`setInSilicoDiet` line 395. Models without duplicates are not affected. A caller that needs to
know which element belongs to which name can use `listIndex`.

**Speed** (Recon3DModel_301, 10,600 reactions, no duplicates):
- one ID: 0.76× develop's time, so faster;
- the full list of 10,600 IDs: 2.2× (3.5 ms instead of 1.6 ms per call), the cost of the extra
  check.

### `changeRxnBounds`: every copy gets the bound

**Before:**

```matlab
rxnID = findRxnIDs(model,rxnNameList);
...
model.ub(rxnID) = value;
```

**After:**

```matlab
[rxnID, listIndex] = findRxnIDs(model,rxnNameList);
% one value and bound type per name: repeated for every copy of that name
if (length(boundType) > 1)
    boundType = boundType(listIndex);
end
if (length(value) > 1)
    value = value(listIndex);
end
```

Every copy gets the value and bound type given for its name. A warning
(`COBRA:changeRxnBounds:duplicateRxns`) says:
`changeRxnBounds: these reactions occur more than once in the model, and the bounds were changed on all copies: R1 (2 copies)`.
The "Reaction X not in model" warning is unchanged.

### `removeRxns`: every copy is removed

**Before:**

```matlab
[isValidRxn, removeInd] = ismember(rxnRemoveList, model.rxns);   % first copy only
removeInd = removeInd(isValidRxn);
```

**After:** the same two lines, and then:

```matlab
allCopies = find(ismember(model.rxns, rxnRemoveList));
if numel(allCopies) > numel(unique(removeInd))
    removeInd = [removeInd(:); setdiff(allCopies, removeInd(:))];
    warning('COBRA:removeRxns:duplicateRxns', ...)
end
```

The metabolites, coupling constraints and `irrevFlag` partners that are left behind are handled
exactly as for any removed reaction. The warning says:
`removeRxns: these reactions occur more than once in the model, and all copies were removed: R1 (2 copies)`.

### `verifyModel`: new option `checkDuplicateRxns`

```matlab
results = verifyModel(model, 'checkDuplicateRxns', true)
% results.Errors.duplicateRxns = {'R1'}
verifyModel(model, 'simpleCheck', true, 'checkDuplicateRxns', true)   % false
```

- **Why it is needed.** The field definition of `rxns` (`COBRA_structure_fields.tab`) does not
  require unique IDs, so the existing checks never flagged this.
- **What it does.** With the option on, each repeated ID is listed once in
  `results.Errors.duplicateRxns`. It is printed with the other problems, and `simpleCheck`
  returns false.
- **Default.** The option is off by default, so every model that passes `verifyModel` today
  still passes.

### `addMultipleReactions`: duplicates are no longer added

The unreachable branch was replaced. An ID that is already in `model.rxns` or `model.evars`, or
that repeats within `rxnIDs`, is skipped with a warning (`COBRA:addMultipleReactions:existingRxnIDs`).
The other reactions are added in their given order, each with its own column of `Stoichiometries`
and its own entries of every per-reaction option (`lb`, `ub`, `rxnNames`, `grRules`, `rules`, ...).
Option values are still given for every ID passed, so the size checks and their messages are
unchanged. If every ID is skipped, the model is returned unchanged.

### `checkDuplicateRxn`: removes the duplicate by position

The full test suite showed that `mergeTwoModels` depended on the old behaviour of `removeRxns`.

- **What the merge does.** When both models contain the same reaction, for example `Rcommon`,
  the merged model holds it twice under one ID. `checkDuplicateRxn` finds the identical column
  and removed it by name.
- **Why that breaks now.** Removing by name now removes both copies, so the merged model would
  lose the reaction.
- **The fix.** `checkDuplicateRxn` gives the reactions it removes a temporary unique ID first, so
  only those go:

**Before:**

```matlab
modelOut = removeRxns(model, model.rxns(removedRxnInd));
```

**After:**

```matlab
removeIDs = matlab.lang.makeUniqueStrings(strcat('checkDuplicateRxn_remove_', ...
    arrayfun(@num2str, (1:numel(removedRxnInd))', 'UniformOutput', false)), model.rxns);
model.rxns(removedRxnInd) = removeIDs;
modelOut = removeRxns(model, removeIDs);
```

The result is the same as on develop for every method, including `'rxnAbbr'`.

## What changes for users

- **Models without duplicate reaction IDs:** nothing. Every result and message is as before.
  The tests check this explicitly.
- **Models with duplicate reaction IDs:**
  - knock-outs, bound changes and removals by ID now reach every copy, so FBA and the analyses
    built on it can give different (correct) results;
  - a warning names the duplicated IDs;
  - functions that pair `findRxnIDs`' output with their input list may now stop with a size
    error instead of silently using one copy.
- **Shipped models:** of the 43 models in `test/models`, one has duplicate reaction IDs:
  `ME_matrix_GlcAer_WT.mat` (76,664 reactions), with six `DM_*_tRNA` reactions twice each. The
  others, including Recon3D, iML1515 and the two whole-body models, have none.

## Tests

| Test | What it checks | Lines of the function covered |
|---|---|---|
| `testFindRxnIDs` (new sections) | one ID, lists, row/column, repeated requests, the second output, the warning, no change without duplicates | 37/37 |
| `testChangeRxnBounds` (new sections) | one value, per-name values and bound types, a missing name, no change without duplicates | 53/53 |
| `testRemoveRxns` (new) | duplicates (and FBA afterwards: objective 0), plus the main behaviour of `removeRxns` | 70/105 (the rest is the constraint options with known defects, see below) |
| `testVerifyModel` (new sections) | the option on/off, `simpleCheck`, the printed report | 129/140 (the rest are the lines of the defects already recorded) |
| `testBatchAddition` (rewritten assertions, new sections) | existing, repeated and `evars` IDs, the options and rules of the kept reactions | 86/110 |
| `testCheckDuplicateRxn` (new section) | a duplicate that shares its ID with the kept reaction | 92/98 (the rest are two defects already recorded) |

Each test fails on develop's code and passes on this branch.

### The whole test suite

All 1,176 tests in `test/verifiedTests` were run with the change. Every failure was then rerun
with develop's versions of the changed functions, to tell which failures this PR causes.

- **Before the two follow-up fixes, two tests failed because of this change:**
  - `testMergeTwoModels`: fixed by the `checkDuplicateRxn` change above.
  - `testTest4HumanFctExt`: three of `test4HumanFctExt`'s 460 results on the test's crafted
    model change.

    | Check | develop | now | Why |
    |---|---|---|---|
    | synthesis of glutamate from ornithine | 2000 | 1000 | develop added `DM_glu-L(c)` a second time, and the objective counted both copies |
    | synthesis of proline from ornithine | 2000 | 1000 | the same for `DM_pro-L(m)` |
    | secretion of arginine | 1000 | 2000 | the crafted model has both `EX_arg_L(e)` and `EX_arg-L(e)`. The function renames the first to the second, and the objective now covers both copies |

    The first two are corrections. The third comes from the crafted model, which a real model
    would not resemble. The test's reference counts were recorded from develop's results and are
    updated, with these reasons in a comment.
- **After the fixes**, no test fails because of this PR.
- **Pre-existing failures:** four tests fail identically on develop (`testClassifySubgraphIsomorphism`,
  `testExtractBondSubgraphs`, and two BiGG tests that need the network).
- **No other test meets a duplicate reaction ID.** That includes the two tests that load
  `ME_matrix_GlcAer_WT`.

## Known defects recorded, not changed

- **`removeRxns`.** Five defects in the constraint options (`ctrsRemoveMethod`), found earlier
  by the test back-fill, are recorded in the header of the new `testRemoveRxns`, and those
  options are not asserted. The most important is that `'exclusive'` and `'inclusive'` are
  swapped.
- **`addMultipleReactions`.** An option given as a matrix stops with "Formatted arguments must
  be scalar." instead of its message (cosmetic, line 171).
- **`addMultipleReactions` line 222.** It reads `model.rules` instead of `newmodel.rules`, so a
  `rules` input leaves the new reactions' `grRules` empty. This is a separate fix, for a
  separate PR.

## Records

`specs/20261130-122828-duplicate-rxn-ids/` holds:
- the spec, plan, research and tasks;
- the verification scripts: model scan, timing, the full-suite runner and its summary;
- `review.md`;
- the implementation receipt.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
