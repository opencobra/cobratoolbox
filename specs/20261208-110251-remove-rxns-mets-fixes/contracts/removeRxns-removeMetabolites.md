# Contract: removeRxns and removeMetabolites (after this feature)

## removeRxns(model, rxnRemoveList, ...)

Signature, parameters and the positional form are unchanged.

| Output | Value |
|---|---|
| `modelOut` | the model without the removed reactions, the metabolites `metRemoveMethod` selects (if `metFlag`), and the constraint rows `ctrsRemoveMethod` selects (data-model.md) |
| `metRemovedList` | removed metabolite IDs, column cell; `cell(0,1)` when none or `metFlag` false |
| `ctrsRemovedList` | removed `ctrs`, column cell, `cell(0,1)` when none; without `ctrs`: logical vector, true for each removed row; without `C`: `cell(0,1)` |

`ctrsRemoveMethod`:
- `'exclusive'` (default): removes the constraints that involve only removed reactions (or no
  reaction at all);
- `'inclusive'`: also removes every constraint that involves a removed reaction;
- `'infeasible'`: like `'exclusive'`, and also removes a constraint that involves a removed reaction
  and cannot be met by the kept reactions within their bounds, tested row by row;
- `'legacy'`: same result as `'exclusive'`;
- anything else: error `COBRA:removeRxns:ctrsRemoveMethod`.

A kept constraint loses the removed reactions' coefficients, which is the same as fixing their flux
at 0. `D` rows are removed with `C` rows.

## removeMetabolites(model, metRemoveList, removeRxnFlag, rxnRemoveMethod)

Signature unchanged.

| Output | Value |
|---|---|
| `model` | the model without the listed metabolites, and without the reactions `rxnRemoveMethod` selects (if `removeRxnFlag`), for every input, including the removal of every metabolite |
| `rxnRemovedList` | removed reaction IDs, column cell; `cell(0,1)` when none or `removeRxnFlag` false |

The reactions are removed with `removeRxns`' default constraint option. When `rxnRemoveMethod` is
given and a listed metabolite's ID contains "dummy", no reaction is removed, and a warning says so.
