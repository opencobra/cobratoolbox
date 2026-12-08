Blocker batch A: 13 functions, 20 recorded defects

> **Merge order:** this work is on the same branch as the `removeRxns`/`removeMetabolites` fix, which is built on the add-rxns-rules-input PR and #2733. Please merge it **after those two, and only if they are approved**.

## Summary

These 13 functions each had recorded defects that kept the back-fill from testing the functions that call them. This batch fixes 19 of the defects in code, and resolves 1 by correcting the help (`issueConfirmationWarning`, the maintainer's decision). Each fix has a test that fails on the previous code. Each touched test now covers its whole function, apart from documented dead code.

## The fixes, in plain language

### `convertToIrreversible`: coupling constraints keep their meaning

A model can carry extra constraints `C v (sense) d`. When a reaction can only run backwards, the function "flips" it: it reverses the reaction, so its new flux is `-v`. `S`, the objective and the bounds were negated for this, but `C` was not. So the constraint `v1 + 2 v2 + 3 v3 <= 5` silently became `v1 - 2 v2 + 3 v3 <= 5`.

```matlab
% after (flip block)
if isfield(model,'C')
    model.C(:,backReacs) = -model.C(:,backReacs);
end
```

With `orderReactions`, the old code multiplied `C` by a direction vector. This either stopped with a size error, or negated the new backward columns a second time. They were already negated when they were created, so the columns are now only reordered.

A `C` with as many rows as the model has reactions was also extended with rows instead of columns, because the dimension was guessed from the sizes. `C` is now handled by name.

**Check:** for random fluxes `v` within the bounds, the irreversible model gives `C_irr v_irr = C v`, `S_irr v_irr = S v` and the same objective. This was checked for every combination of options, and for 1, 2, n and nIrrev constraints.

### `calcdGHT`: the enthalpy is computed

The documented output `dHf0` (the standard transformed enthalpy of formation) was always NaN. One line set `dHzero = []` "to make the script faster", so the enthalpy formulas never ran.

- **Now:** when `dHzero` is given and the reactant has 1-3 species, the formulas run. With 4 or more species there is no closed form, and the result is NaN without an error. If the formula overflows in double precision, the result is NaN with the warning `COBRA:calcdGHT:dHf0NaN`, where it used to be an error.
- **Check:** the enthalpy must satisfy the Gibbs-Helmholtz relation `H = -T^2 d(G/T)/dT`.
  - The closed forms match a numerical derivative of the function's own `dGf0` to 1e-6 kJ/mol. In 50-digit arithmetic they match to 15 significant digits.
  - They also match Alberty's species enthalpies, averaged with the mole fractions, to 1e-9 kJ/mol.

### `physiologicalConstraintsHMDBbased`: `ExclList` is honoured

The help says the reactions in `ExclList` "should not receive an updated bound", but no branch fully did this:
- the blood branch ignored `ExclList`;
- the kidney, urine and CSF branches changed one bound of these reactions;
- the milk and literature branches ignored it.

**Now:** the input bounds of every `ExclList` reaction are restored at the end. Every rule sets the bounds one reaction at a time, so restoring at the end gives the same result as skipping the reaction in each branch. A row cell `ExclList`, which used to stop with a concatenation error, also works now. Calls without `ExclList` are unchanged, and no caller in the toolbox passes one.

### `readGeneRules`: every rule is read, and the map points at the right terms

`readGeneRules` reads the gene-reaction rules for gene-deletion design (TrimGdel).

- **Errors:** a rule in parentheses, such as `(g1 or g2)` (common in distributed models), or a gene in parentheses, stopped with an index error.
- **Operators matched as substrings:** a gene whose name contains `or` or `and` (such as `gor`) was taken for an operator.
- **No rules:** a model without any rule stopped.
- **The map:** `reactionKO2term` pointed into the term list before it was reordered, so it named the wrong terms.

**Now:**
- operators are matched as whole words;
- parentheses around a single name are dropped;
- a model without rules gives an empty list;
- the map is rebuilt after the reordering, with one entry per reaction.

Valid rules give the same terms in the same order as before.

### `minCardinalityConservationRelaxationVector`: the consistency check no longer stops the relaxation

This function finds the fewest reactions to relax so that every metabolite can have a positive mass (`x + S' z = 0`, `1 <= z <= 1/epsilon`).

- **The check:** with the consistency check on, which is the default when `param` is given, every inconsistent network stopped with an error. The relaxation now runs when the check fails.
- **The bounds:** the upper bounds of `x` and `z` were built with their lengths swapped. With more reactions than metabolites, some relaxations were capped at `1/epsilon`, so a feasible problem could be reported as failed.

```matlab
% before
cardProblem.ub=[inf*ones(nlt,1);(1/param.epsilon)*ones(mlt,1)];
% after: x (one per reaction) is free, z (one per metabolite) is at most 1/epsilon
cardProblem.ub=[inf*ones(mlt,1);(1/param.epsilon)*ones(nlt,1)];
```

### Smaller fixes

- **`useDiet`:**
  - a diet with fewer rows than columns stopped, because the loop ran to the larger dimension;
  - a bound given as a number became NaN.
- **`relaxFBA_cappedL1`:**
  - a given `minLB` was overwritten, because the code tested `maxLB`;
  - omitting `toBeUnblockedReactions` stopped; its default is now `zeros(n,1)`, as in `relaxedFBA`.
- **`SteadyComSubroutines('initialize')`:** it read `indCom` before building it from `infoCom`.
- **`position`:**
  - an attribute name that also occurs inside another (`id` in `metaid`) stopped the function; the name is now matched whole;
  - debug output was printed on every call.
- **`findRXNFiles`:** its third output was unassigned when every reaction had an RXN file.
- **`parsave`:** a structure without `rxns` was silently not saved. It is now saved as `data`.
- **`mapFormula`:** it stopped when no listed reaction was in the map. It now returns empty lists.
- **`issueConfirmationWarning`:** the help now says what the code does. It asks for confirmation only on a Jenkins CI machine (HOME contains `jenkins`), and elsewhere it only warns.

## Tests

- **Test-first:** each test fails on the previous code at its new assertion.
- **Coverage:** every executable line is covered, apart from documented exemptions:
  - dead `if 0` / `if 1` code;
  - `calcdGHT`'s multiple-precision branch, which cannot run;
  - lines reachable only through a newly recorded defect.
- **Stand-ins:** two tests put a stand-in function first on the path, `input` and `solveCobraLP`, to reach a prompt and a solver status that nothing else produces.
- **New defects:** 11 were found while covering. They are recorded in the test headers, not fixed.
- **Registry:** 913 -> 906.

## Callers

The 142 verified tests that call one of the 13 functions, or one of their direct callers, were run on the fixed code. **138 pass, and none fail.** The 4 skipped tests need things this machine does not have:
- the toolbox's full test mode, for two heavyweight XomicsToModel tests;
- MOSEK;
- the Statistics Toolbox.

The results are unchanged except where the defect itself was the result:
- the enthalpy;
- the `C` signs after `convertToIrreversible`;
- a file now written by `parsave`;
- the `ExclList` bounds.

No toolbox caller passes an `ExclList`. `reactionKO2term` is not read by any caller.
