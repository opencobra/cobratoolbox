addMultipleReactions: a rules input sets the grRules and rxnGeneMat of the new reactions

> **Merge order:** this PR is built on #2733 (duplicate reaction IDs), which also changes `addMultipleReactions`. Please merge it **after #2733, and only if #2733 is approved**. Until then, the diff here also shows #2733's commit; the change of this PR is the last commit.

## Summary

A model keeps the gene rule of each reaction in three forms:
- `rules`: by gene index, e.g. `x(1)`;
- `grRules`: by gene name, e.g. `g1`;
- `rxnGeneMat`: a reactions × genes table of 0s and 1s.

When reactions are added with `addMultipleReactions(..., 'rules', {...})`, the new reactions get the right `rules`, but their `grRules` stay empty and their `rxnGeneMat` rows stay zero. The three forms then disagree. As a result, a gene knock-out misses the new reactions: `deleteModelGenes` finds the reactions of a gene through `rxnGeneMat`.

This PR fixes that, and two smaller defects of the same function:
- a `rules` input on a model without a `rules` field stopped with an error;
- an option given as a matrix stopped with "Formatted arguments must be scalar." instead of its own message.

## The problem, with an example

Take a model where gene `g1` catalyses `R1: a -> b`, and add a second reaction `N1: a -> b` with the rule `x(1)`, so that `g1` catalyses it too:

```matlab
model = createModel({'EX_a','R1','EX_b'}, {'','',''}, {' -> a[c]', 'a[c] -> b[c]', 'b[c] -> '}, 'grRuleList', {'','g1',''});
model = buildRxnGeneMat(model);
model = addMultipleReactions(model, {'N1'}, {'a[c]','b[c]'}, [-1; 1], 'rules', {'x(1)'});
[koModel, ~, constrained] = deleteModelGenes(model, 'g1');
```

| | before | after |
|---|---|---|
| N1: rules / grRules / rxnGeneMat row | `x(1)` / `''` / `0` | `x(1)` / `g1` / `1` |
| reactions constrained by deleting g1 | R1 | R1, N1 |
| FBA maximum of EX_b with g1 deleted | 1000 (as without the knock-out) | 0 |

Deleting `g1` should block every route from `a` to `b`. Before this fix, `N1` stayed active, so the knock-out appeared to have no effect.

The rule itself, the Boolean function in `rules`, was always right. What was wrong were the two derived forms that analyses read.

## The cause and the fix

After the new rules are stored, a block of the function is meant to "Update the corresponding grRules fields and rxnGeneMat fields" (its own comment). It referred to the wrong model in three places:

```matlab
% before
rulesToUpdate = nRxns + find(~cellfun(@isempty, model.rules(nRxns+1:end)));   % the input model: its rules were never extended
...
    cGrRules = newmodel.grRules(nRxns+1:end);                                  % the grRules, which were just reset to ''
    ...
    cGrRules = regexprep(cGrRules,'x\(([0-9]+)\)','${model.genes{str2num($1)}}');   % the input model's genes: misses the genes just added

% after
rulesToUpdate = nRxns + find(~cellfun(@isempty, newmodel.rules(nRxns+1:end)));
...
    cGrRules = newmodel.rules(nRxns+1:end);
    ...
    cGrRules = regexprep(cGrRules,'x\(([0-9]+)\)','${newmodel.genes{str2num($1)}}');
```

`model` is the model as passed in, and `newmodel` is the model with the new reactions and genes. Because of the first line, the update never ran. On a model without a `rules` field, that line stopped with "Unrecognized field name "rules"". With the three references corrected, the existing loop sets the `rxnGeneMat` rows from the rules. The grRules are written as `creategrRulesField` writes them: `&` becomes `and`, `|` becomes `or`, and `x(i)` becomes the name of gene `i`.

`grRules` and `rxnGeneMat` are updated only when the model has them, as before. They are not created.

The message fix, at line 171:

```matlab
% before: size(values) is a vector, but error() takes only scalar format arguments
error('The supplied field %s has dimension %ix%i. But should be a %ix1 vector', cfield, size(values), nGivenRxns);
% after
error('The supplied field %s has dimension %ix%i. But should be a %ix1 vector', cfield, size(values,1), size(values,2), nGivenRxns);
```

## Who is affected

No function in the toolbox calls `addMultipleReactions` with `'rules'`. The 14 that call it pass `grRules` or no gene rule, and their path is unchanged. Scripts that add reactions with `'rules'` now get consistent gene information, so gene knock-outs and gene-based queries see the new reactions.

## Tests

New sections in `testBatchAddition` (no solver needed):
- **`rules` referring to the model's genes:** the new grRules and rxnGeneMat rows are checked, and the existing reactions' entries are unchanged.
- **`rules` with a `genes` list:** the new gene is added, and the grRules and rxnGeneMat name and mark the right genes.
- **A model without `rules`:** with and without a gene list.
- **Other cases:** a dense `rxnGeneMat` is made sparse; rules of the wrong length are refused; a model without `grRules` and `rxnGeneMat` does not get them.
- **The knock-out example:** deleting `g1` constrains `R1` and `N1`. The FBA comparison is in the records.
- **The message of a matrix-shaped option.**

Results:
- **Test first:** with #2733's version of the function, the new sections fail.
- **Coverage of `addMultipleReactions`:** 106 of 110 lines (86 before). Every changed line is covered. The four uncovered lines are input checks this PR does not touch.
- **Other tests that call `addMultipleReactions`:** testGenerateRules, testMergeTwoModels, testUpdateGenes, testSetFeedingFastingConstraints and testBiomassPrecursorCheck pass. testFastFVA is skipped because it needs IBM CPLEX.
- **Defect registry:** `test/known-defects.md` is regenerated. The line-171 entry is removed (919 → 918).

## For the test back-fill

#2730 records these defects, and the duplicate-ID one, in a quarantine test for `addMultipleReactions`. Once #2733 and this PR are merged, all three are fixed: that test can be completed, and 13 functions blocked by `addMultipleReactions` can be tested.

## Records

`specs/20261206-225119-add-rxns-rules-input/` holds:
- the spec, plan and research;
- `review.md`;
- the evidence (test-first, the knock-out example before and after, coverage, callers' tests);
- the implementation receipt.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
