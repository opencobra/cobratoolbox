removeRxns: constraint options that do what their names say; removeMetabolites: every removal works

> **Merge order:** this PR is built on the add-rxns-rules-input PR, which is built on #2733 (duplicate reaction IDs, which also changes `removeRxns`). Please merge it **after those two, and only if they are approved**. Until then, the diff here also shows their commits; the change of this PR is the last commit.

## Summary

`removeRxns` removes reactions from a model. A model can also carry extra linear constraints, one row each in `C v (sense) d`. The option `ctrsRemoveMethod` decides which of these rows go with the reactions. Its two main values did each other's job, its other two values were broken, and the extra-variable matrix `D` was left inconsistent. This PR fixes these, and makes the lists of removed items always lists.

The 9 call sites in the toolbox that passed `'inclusive'` now pass `'exclusive'`. **Their results are unchanged.** I checked this on every call the test suite makes, as described below.

`removeMetabolites` returned the input model unchanged when every metabolite (or any metabolite of a model without reactions) was removed. It now returns the reduced model.

## The constraint options, in plain language

Removing a reaction is the same as fixing its flux at zero. A constraint row that involves the removed reaction and other reactions can be handled in two ways:
- **keep it without the removed reaction's term**: this is exactly what the row says when that flux is zero;
- **drop it**: this loosens the model, because the remaining reactions lose a limit.

A row that involved *only* removed reactions (or nothing at all) is left as `0 (sense) d`. It no longer limits anything, so it is removed in every case.

The words describe how a row relates to the removed reactions. They have the same meaning for `metRemoveMethod` in the same function, and in the helper `getCorrespondingRows`:
- **`'exclusive'`** (default): remove the rows that involve *only* removed reactions;
- **`'inclusive'`**: also remove every row that involves *any* removed reaction.

### Example

Remove R1 from a model with these four constraints:

| Constraint | Meaning | Old default | New default (`'exclusive'`) | New `'inclusive'` |
|---|---|---|---|---|
| `mixed12: v1 + v2 <= 5` | shared by R1 and the kept R2 | removed (v2 loses its cap) | kept as `v2 <= 5` | removed |
| `mixed34: v3 + v4 <= 6` | no removed reaction | kept | kept | kept |
| `only1: v1 <= 7` | only the removed R1 | removed | removed | removed |
| `empty` | no entry | removed | removed | removed |

Before, the default did what the help calls `'inclusive'`, and `'inclusive'` did what it calls `'exclusive'`.

### Cause

The metabolite block passes the **removed** reactions to `getCorrespondingRows`, and the constraint block passed the **kept** ones:

```matlab
% metabolites (correct)
removeMets = getCorrespondingRows(model.S, true(size(model.S,1),1), ~selectRxns, 'exclusive');
% constraints (before): selectRxns are the kept reactions
selectConstraints = getCorrespondingRows(model.C, true(size(model.C,1),1), selectRxns, 'exclusive');
```

"Rows exclusively involved in the *kept* reactions" is the set the old default kept, which is the opposite reading.

### Fix

Two masks are computed for each row:
- `involvesKept`: the row has an entry on a kept reaction, or on an extra variable;
- `involvesRemoved`: the row has an entry on a removed reaction.

```matlab
involvesKept = any(model.C(:, selectRxns) ~= 0, 2);        % or an entry in D
involvesRemoved = any(model.C(:, ~selectRxns) ~= 0, 2);
switch ctrsRemoveMethod
    case {'exclusive', 'legacy'}
        selectConstraints = involvesKept;
    case 'inclusive'
        selectConstraints = involvesKept & ~involvesRemoved;
    case 'infeasible'
        % involvesKept, minus the shared rows the kept reactions cannot satisfy (below)
end
modelOut = removeFieldEntriesForType(modelOut, ~selectConstraints, 'ctrs', nCtrs);   % C, D, d, dsense, ctrs, ctrNames
```

Row for row, the new `'exclusive'` is the old `'inclusive'`, and the new `'inclusive'` is the old `'exclusive'`. So the callers that passed `'inclusive'` keep exactly their results by passing `'exclusive'`:
- `findFluxConsistentSubset`, `findSignedCyclicFluxConsistentSubset`, `findStoichConsistentSubset`;
- `findThermoConsistentFluxSubset` (twice), `thermoKernel`, `createTissueSpecificModel`;
- two scripts in `test/tutorialDerived`.

## The other defects

- **`'infeasible'` kept constraints that could no longer be met.** It is meant to remove a shared row only if the kept reactions cannot satisfy it. It tested the wrong rows (those with no kept reaction), and with the wrong coefficients: it zeroed the kept reactions' entries instead of the removed ones.
  - **Example**: with `v1 + v2 >= 15`, `v1 >= 7` and `ub = 10`, removing R1 kept both rows, `v2 >= 15` and `0 >= 7`, and FBA on the result was infeasible.
  - **Now**: each shared row is tested with the kept reactions' coefficients and bounds, and any extra variables: `v2 >= 15` with `v2 <= 10` cannot be met, so the row is removed. Both rows go, and the model is feasible.
  - **Limit**: the help now says that each row is tested on its own, against the bounds only, not together with `S v = b`.
- **`'legacy'`** stopped with "Unrecognized field name "ctrs"" on a model without `ctrs`. It also returned `{''}` as the removed list although it removed constraints. It now gives the default's rows and reports them. As before, it removes the constraint fields altogether when no constraint is left.
- **`D` was not reduced.** On a model with extra variables, removing constraints left `D` with all its rows, and `verifyModel` reported "Size of D does not match elements in ctrs". The rows are now removed from every constraint field together.
- **An unknown `ctrsRemoveMethod`** failed with "Unrecognized function or variable 'bool'", or silently did nothing on a model without `C`. It now stops with `COBRA:removeRxns:ctrsRemoveMethod`.
- **Empty lists** came back as a list with one empty name (`{''}`) or as the number `[]`. They are now empty cell arrays: `metRemovedList` with `metFlag` false, `ctrsRemovedList` when nothing was removed, and `removeMetabolites`' `rxnRemovedList` with `removeRxnFlag` false.
- **`removeMetabolites` returned the input model** when every metabolite was removed, and stopped with "Output argument "rxnRemovedList" ... not assigned" with two outputs:

  ```matlab
  % before
  if removeRxnFlag
      %if S is empty..
      if(isempty(modelOut.S))
          return          % returns the input model: the reduced one is assigned only at the end
      end
  ```

  The early return is removed. The reaction selection already works on an empty matrix.

## Does any caller's result change?

**The test suite**: the whole verified suite (1,178 tests, plus the 2 edited tutorial scripts) was run with a shim on the path. On every call to `removeRxns` and `removeMetabolites`, the shim ran the old and the fixed code on the same input and compared the outputs. For the 9 switched call sites, the old code was given `'inclusive'`. That made 491 calls, from 24 toolbox functions:

| Result | Calls |
|---|---|
| identical | 63 |
| only an empty list's form changed, in an output the caller does not request | 395 |
| the same, in an output the caller requests (`fastcore`, which passes it to `ismember`, with the same result; `regulariseMitochondrialReactions`, which does not use it) | 12 |
| model differs | 13: 12 in the tests of these two functions, and 1 in testConstraintModifciation (below) |
| error, as intended (error tests; the unknown option) | 8 |

- **The switched call sites**: all 55 of their calls give the same result as before.
- **testConstraintModifciation**: it failed with the first version of this fix. It expects `'legacy'` to remove the constraint fields when no constraint is left, and that behaviour is now kept.
- **Every other failure** in the run is the same on the base code: Python missing, two tests already failing, and two tutorials that need a missing driver script. The three tests killed by the session's memory cap pass alone.

**Whole-body models**: the suite rarely uses models with constraints, so the four distributed models with `C` were analysed directly. These are Harvey, Harvetta and two microbiome whole-body models, with 100,000-380,000 constraints. Almost all of their constraints are coupling constraints `v_r - c*v_bio (sense) d`.
- **Removing an ordinary reaction** leaves `-c*v_bio (sense) d`, which every biomass flux within its bounds satisfies. No result can change, and FBA gives the same status and objective, old and new.
- **Removing a biomass reaction** keeps the coupled reactions' limits `v_r (sense) d` (about 4,000-10,000 rows per biomass reaction). The old default dropped them, freeing those reactions. In the cases tried, the model was infeasible either way:
  - organ biomass in all four models;
  - a microbe's biomass in a microbiome model.

**Outside this repository's tests**, the following calls change behaviour:
- the `'inclusive'` calls in the `tutorials` and `papers` submodules, which are not changed here;
- `'infeasible'` callers on models with constraints, which now get the corrected option.

## Tests

- **`testRemoveRxns`** (extended): every option on the example, with `ctrNames`, without `ctrs`, with extra variables (`D` and the `'infeasible'` test with an extra variable), the empty lists, and the unknown option. FBA checks the `'infeasible'` results, including a case that shows the per-row limit. It covers 109 of 109 lines.
- **`testRemoveMetabolites`** (new): each `rxnRemoveMethod`, `removeRxnFlag` false, every metabolite removed, a model without reactions, the "dummy" rule, genes, and a model with constraints. It covers 28 of 28 lines.
- **Test first**: both tests stop at their first new assertion with the previous code.
- **Registry**: `test/known-defects.md` is regenerated; the five `removeRxns` entries are gone (918 -> 913).
