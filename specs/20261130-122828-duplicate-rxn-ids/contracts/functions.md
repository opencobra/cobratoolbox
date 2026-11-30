# Interface contracts

## findRxnIDs

```matlab
[rxnID, listIndex] = findRxnIDs(model, rxnList)
```

- `rxnID`:
  - **Unchanged** when no ID in `rxnList` occurs more than once in `model.rxns`.
  - Otherwise it lists every position of each ID in `rxnList`, in list order, ascending within an
    ID, with 0 for an absent ID.
  - It is a row if `rxnList` is a row with more than one element, otherwise a column.
- `listIndex` (new, optional): same size as `rxnID`. `listIndex(k)` is the position in `rxnList` of
  the ID that `rxnID(k)` belongs to.
- Warning `COBRA:findRxnIDs:duplicateRxnIDs`:
  `findRxnIDs: these reaction IDs occur more than once in model.rxns, and all their positions are returned: R1 (2 times)`.

## changeRxnBounds

```matlab
model = changeRxnBounds(model, rxnNameList, value, boundType)
```

- The signature is unchanged.
- Every copy of a named reaction gets that name's value and bound type.
- Warning `COBRA:changeRxnBounds:duplicateRxns`:
  `changeRxnBounds: these reactions occur more than once in the model, and the bounds were changed on all copies: R1 (2 copies)`.

## removeRxns

```matlab
[modelOut, metRemovedList, ctrsRemovedList] = removeRxns(model, rxnRemoveList, varargin)
```

- The signature is unchanged.
- Every copy of a named reaction is removed.
- Warning `COBRA:removeRxns:duplicateRxns`:
  `removeRxns: these reactions occur more than once in the model, and all copies were removed: R1 (2 copies)`.

## verifyModel

```matlab
results = verifyModel(model, ..., 'checkDuplicateRxns', true)
```

- The option is new, with default `false` (behaviour as today).
- When it is true and IDs repeat, `results.Errors.duplicateRxns` is a column cell of the repeated
  IDs, each once, in order of first occurrence.
- This entry is printed like other `Errors` entries.
- With `simpleCheck`, the result is `false` when the entry is present.

## addMultipleReactions

```matlab
newmodel = addMultipleReactions(model, rxnIDs, metList, Stoichiometries, varargin)
```

- The signature is unchanged.
- **Skipped IDs**: IDs in `model.rxns` or `model.evars`, and later repeats within `rxnIDs`, are
  skipped. The kept reactions are added in their given order, each with its own `Stoichiometries`
  column and per-reaction option entries.
- **Warning** `COBRA:addMultipleReactions:existingRxnIDs`, naming the skipped IDs:
  - existing IDs: `The following reaction IDs are already IDs of variables in the model and are not added: ...`
  - repeats: `The following reaction IDs are repeated in rxnIDs; only their first occurrence is added: ...`
- **Nothing kept**: the model is returned unchanged, with the warning.
- **Option sizes**: a per-reaction option still has one entry per element of the given `rxnIDs`.
  The size errors are the same as today.
