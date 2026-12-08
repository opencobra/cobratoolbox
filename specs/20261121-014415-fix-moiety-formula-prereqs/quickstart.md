# Quickstart: Conserved moiety formulas on a model with real data

**Feature**: `20261121-014415-fix-moiety-formula-prereqs` | **Date**: 2026-11-21

How to see each defect, and how to see it gone. The three checks below are the ones the regression
tests automate; the fourth needs a model that is not in this repository and is therefore recorded
here as a manual reproduction, not as a test.

## Reproduce the defects on the parent commit

```matlab
initCobraToolbox(false)
```

**Defect 2 — the elemental matrix builder cannot run at all.** Nothing more than this is needed:

```matlab
[E, elements] = constructElementalMatrix({'C6H12O6'});
% before: Unable to find file or directory "atomicNumbers.mat"
% after:  E is 1 x p, elements lists the symbols
```

**Defect 3 — an unknown formula aborts it.** Once defect 2 is fixed:

```matlab
numAtomsOfElementInFormula('', 'C')
% before: Index exceeds array bounds
% after:  0

constructElementalMatrix({'C6H12O6'; ''; 'H2O'});
% before: Index exceeds array bounds
% after:  a 3 x p matrix whose middle row is zero
```

**Defect 1 — a malformed rxnfile aborts the run.** Write two rxnfiles into a scratch directory,
one well formed and one whose substrate and product atom elements disagree, then:

```matlab
[modelOut, nTransitions] = checkRXNFiles(model, scratchDir);
% before: Unrecognized function or variable 'RXNfileName'
% after:  returns, and prints
%         <rxn> <formula> contains <n> atom transitions violating elemental conservation.
```

## The end-to-end check (SC-004), by hand

This needs iDopaNeuroC, which lives outside this repository, so it is not a test here. With the
model to hand:

```matlab
loaded = load('iDopaNeuroC_VK_withL.mat', 'model');
model = loaded.model;
[E, elements] = constructElementalMatrix(model.metFormulas, model.metCharges);
[moietyFormulas, M] = estimateMoietyFormulas(model.L', E, elements);
numel(moietyFormulas)   % one formula per moiety; 104 for this model
```

Expect it to complete with no error. `estimateMoietyFormulas` does `M = round(L\E)`, solving per
element and rounding, so a useful second look is how far the rounded integer solution reproduces
the elemental matrix:

```matlab
keep = ~ismember(elements, 'e');
residual = model.L' * M - E(:, keep);
max(abs(residual(:)))                     % 0 where the decomposition is exact
mean(all(abs(residual) < 1e-9, 2))        % share of metabolites reproduced exactly
```

That residual is a property of the model's own moiety matrix, not of this feature. A poor one means
`model.L` is a basis of the left nullspace rather than a decomposition into conserved moieties —
which was the case for the `L` that prompted this work — and it is reported, not fixed here.

## Run the tests

```matlab
runtests('test/verifiedTests/dataIntegration/testChemoInformatics/testCheckRXNFiles.m')
runtests('test/verifiedTests/analysis/testTopology/testConstructElementalMatrix.m')
runtests('test/verifiedTests/reconstruction/testModelGeneration/testNumAtomsOfElementInFormula.m')
```

Each should fail on the parent commit and pass on this branch (SC-005). Then the full suite, to
confirm nothing that passed before fails now (SC-006).
