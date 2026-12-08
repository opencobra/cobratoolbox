# Quickstart: validating the rules-input fix

Prerequisites: MATLAB with the toolbox initialised (`initCobraToolbox(false)`).

## 1. The test

```matlab
runScriptFile('testBatchAddition.m')
```

Expected: it passes. With the base branch's `addMultipleReactions` first on the path
(`verification/extract_baseline.sh`), the new sections fail.

## 2. The three fields agree

```matlab
m = createModel({'R1','R2'}, {'',''}, {'a[c] -> b[c]', 'b[c] -> '}, 'grRuleList', {'g1',''}, 'printLevel', 0);
m = buildRxnGeneMat(m);
m2 = addMultipleReactions(m, {'N1','N2'}, {'a[c]','b[c]'}, [1 0; -1 1], ...
    'rules', {'x(1) | x(2)', ''}, 'genes', {'g9'; 'g1'}, 'printLevel', 0);
m2.rules{3}               % 'x(2) | x(1)'
m2.grRules{3}             % 'g9 or g1'
full(m2.rxnGeneMat(3,:))  % [1 1]
```

## 3. A gene knock-out reaches the new reaction

See research R2. `deleteModelGenes(m2, 'g1')` constrains R1 and N1, and FBA gives 0
(`verification/knockout.txt`).
