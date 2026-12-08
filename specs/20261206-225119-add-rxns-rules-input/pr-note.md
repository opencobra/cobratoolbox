addMultipleReactions and addReaction: consistent gene rules, kept subsystems, documented coefficients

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

It also fixes `addReaction`, the single-reaction counterpart (details in the second part below):
- **A new reaction given by a metabolite list without coefficients** stopped with an index error. It now gets -1 for every metabolite, as the help always said.
- **Changing an existing reaction with a metabolite list but no coefficients** silently paired the reaction's old coefficients with the new list by position. For example, R1: a → b with the list {b, a} became b → a. It now stops with an error that asks for the coefficients.
- **Changing any property of an existing reaction**, such as a bound or the formula, erased its subsystem. It is now kept.
- **The help of the second output** said it holds an ID; it holds a position, and the help now says so.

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
- **Coverage of `addMultipleReactions`:** 110 of 110 lines (86 before). Besides the changed lines, the remaining input checks and the excluded-field warning are now covered too.
- **Other tests that call `addMultipleReactions`:** testGenerateRules, testMergeTwoModels, testUpdateGenes, testSetFeedingFastingConstraints and testBiomassPrecursorCheck pass. testFastFVA is skipped because it needs IBM CPLEX.
- **Defect registry:** `test/known-defects.md` is regenerated. The line-171 entry is removed (919 → 918).

## Part 2: addReaction

The examples use a model with R1: a → b, R2: b → and R3: c →.

### 1. A metabolite list without coefficients

The help of `stoichCoeffList` said: "if not provided, all stoichiometries are assumed to be -1 (Exchange, or consumption)". In fact the default was an empty list, and the function read one coefficient per metabolite from it:

| Call | Before | After |
|---|---|---|
| `addReaction(m, 'N1', 'metaboliteList', {'a[c]','b[c]'})` | error "Index exceeds array bounds." | N1: -1 a, -1 b |
| `addReaction(m, 'EX_c', 'metaboliteList', {'c[c]'})` | the same error | EX_c: -1 c |
| changing R1 with `{'a[c]','c[c]'}` | R1 becomes a → c (its old coefficients -1, +1 paired by position) | error, model unchanged |
| changing R1 with `{'b[c]','a[c]'}` | **R1 silently reversed** to b → a | error, model unchanged |
| changing R1 with `{'a[c]','b[c]','c[c]'}` | error "Index exceeds array bounds." | error that asks for the coefficients |

For an existing reaction, the maintainer chose an error over the -1 default, because someone who changes a reaction's metabolites rarely means "all consumed":

```matlab
% after reading the options
metsGiven = ~any(strcmp(parser.UsingDefaults, 'metaboliteList'));
coefsGiven = ~any(strcmp(parser.UsingDefaults, 'stoichCoeffList')) && ~isempty(stoichCoeffList);
if metsGiven && ~coefsGiven && isempty(reactionFormula)
    if oldRxnFlag
        error('COBRA:addReaction:missingStoichCoeffs', ...
            ['addReaction: %s is already in the model. Give stoichCoeffList with the ', ...
            'metaboliteList (or use reactionFormula) to change its metabolites.'], rxnID);
    end
    stoichCoeffList = -ones(numel(metaboliteList), 1);
end
```

The error comes before the model is changed. A metabolite list with coefficients, a formula, or a change that does not touch the metabolites works as before. The deprecated positional signature already required coefficients and is unchanged.

### 2. Changing an existing reaction erased its subsystem

When an existing reaction is changed, its old values are the defaults: bounds, objective, name, gene rule and metabolites. The subsystem default, however, was read from the legacy field `subSystem`. On a model with `subSystems`, the default `{''}` was therefore written over the reaction's subsystem. Changing only R1's lower bound left `subSystems{1}` empty. On a model whose subsystems are stored as text, the entry also changed from text to a cell.

```matlab
% before
if (isfield(model,'subSystems'))
    model.subSystems{rxnPos,1} = subSystem;
end
% after: an existing reaction keeps its subsystem unless subSystem is given
if isfield(model,'subSystems') && ~(oldRxnFlag && any(strcmp(parser.UsingDefaults,'subSystem')))
    model.subSystems{rxnPos,1} = subSystem;
end
```

The entry is now left exactly as it was, in value and type. An explicit `subSystem` still replaces it, and a new reaction without `subSystem` still gets `{''}`.

### 3. The second output

`[model, rxnIDexists] = addReaction(..., 'checkDuplicate', true)` returns the **position** in `model.rxns` of a reaction with the same stoichiometry. The help said "ID". Four functions in the toolbox use it as a position (`getOrgansFromHarvey`, `testATPYieldFromCsources`, `testPathway`, `addSinkReactions`), so the value stays and the help is corrected.

### 4. Two errors that were swallowed

Covering the whole function turned up two more defects, both on invalid input, and both are fixed here:

- **An inconsistent model.** On a model whose `S` has more rows than `mets`, the step that appends the new column fails. It was wrapped in `try ... catch disp('test')`: the function printed `test` and returned a corrupted model, with the new reaction in `rxns` and the bounds but not in `S`. The `try`/`catch` is removed, so the error now stops the call.
- **The deprecated signature.** A parse error was swallowed unless the first extra argument was text. `addReaction(m, 'N1', {'a[c]','b[c]'}, 'x')`, with a text coefficient, ignored `'x'`. With fix 1 alone it would then have used -1, -1. The parse error is now rethrown.

```matlab
% before
catch ME
    if oldStyle
        ... % only the "not a valid parameter name" case raised an error
    else
        rethrow(ME)
    end
end
...
        try
        model.S = [Stmp Scolumn];
        model = extendModelFieldsForType(model,'rxns');
        catch
            disp('test')
        end
% after
catch ME
    if oldStyle
        ... % unchanged
    end
    rethrow(ME)
end
...
        model.S = [Stmp Scolumn];
        model = extendModelFieldsForType(model,'rxns');
```

Valid calls are unchanged. All the tests that use `addReaction` were rerun after these two changes.

### Documentation

The help of `addReaction` now states the exact behaviour:
- `metaboliteList` (metabolites not in the model are added);
- `stoichCoeffList` (-1 for a new reaction; required to change an existing reaction's metabolites, with the error identifier);
- `subSystem` (kept for an existing reaction unless given);
- the model fields `.subSystems` and `.subSystem`;
- `rxnIDexists`;
- `reactionFormula`: for a new reaction, giving both a formula and a metabolite list stops with an error, while for an existing reaction the formula takes precedence. The old help said both must never be given, which did not match the code.

A dated NOTE describes the before and after.

### Tests

The new `test/verifiedTests/reconstruction/testRefinement/testAddReaction.m` needs no solver. It covers:
- new reactions without coefficients: two metabolites, one, an empty list, and a metabolite new to the model;
- given coefficients and formulas;
- the error for an existing reaction, with four lists, and the change made once coefficients are given;
- a bound change that keeps the metabolites;
- subsystems kept on bound and formula changes, with cell and with text subsystems;
- an explicit `subSystem`, and a new reaction's empty subsystem;
- `rxnIDexists` as a position, and empty.

With the previous `addReaction` the test fails at its first call. It covers **all 185 lines** of `addReaction`: besides the fixes, it covers the deprecated positional signature and its errors, an ID that is already a variable, missing stoichiometry, the creation of missing `rxnNames` and `subSystems` fields, the legacy `subSystem` field, repeated metabolites, gene name translation, `printLevel` output, several identical reactions, and an inconsistent model. The other verified tests that use `addReaction`, directly or through a model-building helper (36 more, rerun after all changes), pass. Two are skipped because they need the Image Processing Toolbox or IBM CPLEX.

## For the test back-fill

#2730 records these defects, and the duplicate-ID one, in a quarantine test for `addMultipleReactions`. It also records the three `addReaction` defects, in a quarantine-only `testAddReaction.m` at the same path as the new test here. Whichever PR merges second gets a conflict on that file: keep this PR's version.

Once #2733 and this PR are merged, both functions are free of recorded defects. 28 functions blocked by them can then be tested.

## Records

`specs/20261206-225119-add-rxns-rules-input/` holds:
- the spec, plan and research;
- `review.md`;
- the evidence (test-first, the knock-out example before and after, coverage, callers' tests);
- the implementation receipt.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
