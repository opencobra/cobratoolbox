# Research: removeRxns constraint options; removeMetabolites removals

## R1 - The fix is an exact exchange of the two options' row sets

**Decision**: `'exclusive'` keeps the rows with a coefficient on a kept reaction; `'inclusive'` keeps
those that also have none on a removed reaction.

**Rationale**: the old code computed `keep = getCorrespondingRows(C, all, selectRxns, mode)`:
- old `'exclusive'`: keep = any kept & ~any removed, so remove = (any removed) or (empty row): what
  the help calls `'inclusive'`, plus empty rows;
- old `'inclusive'`: keep = any kept, so remove = rows with no kept reaction (only removed, or
  empty): what the help calls `'exclusive'`, plus empty rows.

So new `'exclusive'` = old `'inclusive'`, and new `'inclusive'` = old `'exclusive'`, row for row. The
9 call sites that switch from `'inclusive'` to `'exclusive'` therefore remove the same rows as
before. There is one exception: a model with extra variables, where a row with a `D` entry and only
removed reactions is now kept (R3). The comparison run checks this on every call the suite makes.

**Alternatives considered**: keeping the old helper calls with `~selectRxns`, as the metabolite
block does. That gives the help's sets but keeps empty rows, which would change the 9 callers'
results (old `'inclusive'` removed empty rows). Rejected.

## R2 - Rows left without any entry are removed by every option

**Decision**: a row with no coefficient on a kept reaction and no extra-variable coefficient is
removed by every option, including `'infeasible'`.

**Rationale**: such a row reads `0 (sense) d`. It either holds trivially or can never hold; in both
cases it no longer constrains any flux. Old `'exclusive'`, `'inclusive'` and `'legacy'` removed it
already. Old `'infeasible'` kept it, because it never tested rows that way: it zeroed the wrong
columns, and its feasibility test saw the removed reactions.

**Alternatives considered**: keeping a trivially true empty row under `'infeasible'`. Rejected: it
contradicts the other three options and serves no purpose.

## R3 - Constraint rows are removed with removeFieldEntriesForType(..., 'ctrs', n)

**Decision**: one call removes the rows from every constraint-sized field.

**Rationale**: `COBRA_structure_fields.tab` defines `C` (ctrs x rxns), `D` (ctrs x evars), `d`,
`dsense`, `ctrs` and `ctrNames` as ctrs-indexed. The old code updated five of them by hand and
missed `D`. On this branch, a model with one extra variable gives `size(D) = [4 1]` with one
constraint left, and `verifyModel` reports "Size of D does not match elements in ctrs". The helper
takes the row count as an argument, so it works without a `ctrs` field.

## R4 - removeCOBRAConstraints and getEmptyConstraints are not used

**Decision**: `'legacy'` no longer calls them.

**Rationale**: both read `model.ctrs`, which is the cause of defect 3, and `removeCOBRAConstraints`
also deletes all constraint fields when no row is left. The old `'exclusive'` and `'inclusive'` kept
a 0 x n `C` instead. Changing those two functions is out of scope; they have other callers.

## R5 - removeMetabolites works without the early return

**Decision**: delete `if isempty(modelOut.S) return`.

**Rationale**:
- The reaction selection runs on the input model's `S`, which is not empty, so
  `getCorrespondingCols` gives the right reactions for 'inclusive' and 'exclusive'.
- For 'legacy', `~any(modelOut.S ~= 0)` on a 0 x n matrix gives a 1 x n true row: every reaction
  is empty and is removed, which is right.
- For an m x 0 model every selection is empty.
- `removeRxns` on a 0 x n model then removes the reactions.

The test-first step confirms each case.

## R6 - 'infeasible' tests each affected row alone

**Decision**: one LP per row that involves both kept and removed reactions, built from that row's
kept coefficients (and `D` entries), its right-hand side and sense, and the bounds of the kept
reactions (and extra variables).

**Rationale**:
- This is the help's definition ("remove that constraint, unless the constraint is still
  feasible").
- It is how the old code was meant to work: it solved one LP per row but zeroed the kept columns
  instead of the removed ones.
- A joint test with `S v = b` and the other constraints would decide differently, and would be a
  new feature.
- The help states the per-row test.

## R7 - The comparison shim lets both calls print

**Decision**: the shim does not capture or hide the base call's output.

**Rationale**:
- Constitution VII-A forbids `evalc` used to silence output, and VII-B forbids swallowing warnings.
- The duplicated text ("N model.C constraints removed", the duplicate-ID warning) only lengthens
  the logs.
- The JSON records, not the console, are the result.

## R8 - Submodules are not changed

**Decision**: `tutorials` and `papers` are separate repositories and are not edited.

**Impact**: their calls change behaviour.
- The two tutorials that pass `'inclusive'` will remove more constraints on models with `C`.
- The `papers` scripts that pass `'infeasible'` get the fixed `'infeasible'`.

The PR lists them, so their owners can switch the word.

## R9 - Empty lists are 0 x 1 cell arrays

**Decision**: `cell(0, 1)` for `metRemovedList`, `ctrsRemovedList` (with `ctrs`, or without `C`)
and `rxnRemovedList`.

**Rationale**:
- The non-empty lists are columns: `model.mets(...)`, `model.ctrs(...)` and `model.rxns(...)` on
  column fields.
- `removeMetabolites` with `removeRxnFlag` true and nothing removed already returns a 0 x 1 cell.

**Callers that read these outputs**:
- `fastcore` uses `ismember(model_orig.ctrs, ctrsRemoveList)`: same result for `{''}` and an empty
  cell.
- `regulariseMitochondrialReactions` returns the list.
- The others ignore it (`~`) or use it as a list of names.

The comparison run records every call where only the list form changed (`listOnly`).

## R10 - The 'dummy' rule of removeMetabolites is documented, not changed

**Decision**: when `rxnRemoveMethod` is given and a metabolite to remove has "dummy" in its name,
reactions are not removed, and a warning says so. The help now states this.

**Rationale**: it is existing behaviour (Principle II). Coverage needs it to be exercised, and its
help to be exact.

## R11 - Where the default's change matters

**Analysis**: on a model without `C`, nothing changes except the list form (R9). On a model with
`C`, the default now keeps a shared constraint without the removed reaction's term, where it used
to drop it. `removeMetabolites` is such a default caller. Models with `C` in the toolbox come from
coupling constraints (microbiome and whole-body models) and from `addCOBRAConstraints`.

- **A coupling constraint**, `v_r - c v_bio <= u`: when `r` is removed, the constraint becomes
  `-c v_bio <= u`, which holds for every non-negative biomass flux.
- **When the biomass reaction itself is removed**: each coupling constraint becomes `v_r <= u`, a
  bound that the old default dropped.

The comparison run shows which test calls meet these cases.
