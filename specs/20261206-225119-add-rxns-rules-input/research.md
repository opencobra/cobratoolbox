# Research: addMultipleReactions rules input

All findings were checked on 2026-12-06 with the base branch's `addMultipleReactions`
(`20261130-122828-duplicate-rxn-ids`, 2b5ee4f69), R2025a.

## R1. The defects reproduce on the base branch

On the model `createModel({'R1','R2'}, ..., 'grRuleList', {'g1',''})` with `buildRxnGeneMat`:

| Call | rules | grRules | rxnGeneMat |
|---|---|---|---|
| `'rules', {'x(1)', ''}` | `x(1); ; x(1); ` | `g1; ; ; ` (N1 empty) | `[1;0;0;0]` (N1 row empty) |
| `'rules', {'x(1) \| x(2)', ''}, 'genes', {'g9';'g1'}` | `x(1); ; x(2) \| x(1); ` (correct) | N1 empty | N1 row empty |
| the first call on `rmfield(m, 'rules')` | error "Unrecognized field name "rules"." at line 242 | | |

## R2. The consequence for gene deletion

- **Decision**: test the knock-out through `deleteModelGenes`' constrained reactions and bounds,
  without a solver. Record the FBA comparison as evidence.
- **Evidence**:
  - Model: `EX_a: -> a`, `R1: a -> b` (gene g1), `EX_b: b ->`. N1 (`a -> b`) is added with
    `'rules', {'x(1)'}`.
  - `deleteModelGenes(m2, 'g1')` constrains only R1. FBA max of EX_b is 1000 before and after the
    knock-out; it should be 0.
  - The cause: `deleteModelGenes` selects candidate reactions with
    `any(model.rxnGeneMat(:, geneInd), 2)` (its line 80) and evaluates only their rules.
- **Alternatives considered**: an FBA assertion in the test. It would add an LP requirement to
  `testBatchAddition`, which has none today.

## R3. The fix

- **Decision**: correct the three references in the update block (plan, Design), and pass the two
  dimensions separately at line 171.
- **Rationale**:
  - the block's own comment ("Update the corresponding grRules fields and rxnGeneMat fields")
    states the intent;
  - the grRules format then matches `creategrRulesField` (`&` -> `and`, `|` -> `or`, `x(i)` -> gene
    name);
  - `addGenes` already widens `rxnGeneMat` for new genes (its help: "The size will be extended,
    but no associations will be set"), and the existing loop sets the new rows from
    `newmodel.rules`.
- **Alternatives considered**: calling `creategrRulesField` and `buildRxnGeneMat` for the new
  reactions. This gives the same result for the new rows, but `buildRxnGeneMat` rebuilds the whole
  matrix, a larger behaviour surface. The minimal correction keeps the existing code path.

## R4. Fields the model lacks (maintainer, 2026-12-06: the recommendation)

- **Decision**: `grRules` and `rxnGeneMat` are updated only if the model has them, as before. They
  are not created.
- **Rationale**: no change to models that lack them. `deleteModelGenes` builds `rxnGeneMat` when it
  is missing (its line 53).

## R5. Who is affected

- No function in `src` calls `addMultipleReactions` with `'rules'`, only the help examples of
  `addMultipleReactionsIT`.
- 14 `src` functions call it without `'rules'` (createModel, addExchangeRxn, addDemandReaction,
  ...). Their path (`grRules` input, or no gene rule) is unchanged.
- User scripts that pass `'rules'` get consistent `grRules` and `rxnGeneMat` from now on.

## R6. Interplay with other branches

- **Base**: the duplicate-reaction-IDs branch. This PR is merged after it, and only if it is
  approved (maintainer, 2026-12-06).
- **`20261125-161147-blocker-fixes-two`** (unmerged): its quarantine test
  `testAddMultipleReactions.m` records the three defects of `addMultipleReactions`. Once the
  duplicate-IDs PR and this PR are merged, all three are fixed, so that file can become a full
  test (III-Defects re-check), and the back-fill ledger's blocker for `addMultipleReactions` is
  removed (13 functions freed, more with addReaction).

## R7. addReaction: the defects on this branch (2026-12-06)

On `createModel({'R1','R2','R3'}, ..., {'a[c] -> b[c]', 'b[c] -> ', 'c[c] -> '}, 'grRuleList',
{'g1','',''})`, whose subsystems are a cell of cells (`createModel`'s default):

| Call | Result |
|---|---|
| `addReaction(m, 'N1', 'metaboliteList', {'a[c]','b[c]'})` | error "Index exceeds array bounds." (line 341) |
| `addReaction(m, 'R1', 'metaboliteList', {'a[c]','c[c]'})` | column `[-1 0 1]`: R1's old coefficients reused by position |
| `m.subSystems{1} = {'Glyc'}`; `addReaction(m, 'R1', 'lowerBound', -5)` | lb -5, grRule g1 kept, `subSystems{1}` = `{''}` |
| the same with `reactionFormula`, for R2 | subsystem `{''}` |
| text subsystems `{'Glyc'; 'Tr'; ''}`; change of R1's bound | entry `{''}`: erased and changed from text to a cell |
| `'subSystem', 'New'` on R1 | `{'New'}` (correct) |
| `[r, ex] = addReaction(m, 'N1', 'reactionFormula', 'a[c] -> b[c]', 'checkDuplicate', true)` | `ex = 1` (double), the position of R1; the model unchanged |

### R7b. More variants (2026-12-06), and the decision for existing reactions

| Call | Now | After |
|---|---|---|
| new N1 `{a,b}`; new EX_c `{c}`; `stoichCoeffList` `[]`; a new metabolite `{a,d}` | error (line 341) | -1 for each |
| existing R1 (a -> b) `{a,c}` | `-1 a, +1 c` (old coefficients by position) | error `COBRA:addReaction:missingStoichCoeffs` |
| existing R1 `{b,a}` | `+1 a, -1 b`: R1 silently reversed | the same error |
| existing R1 `{c}` | `-1 c` (right by chance) | the same error |
| existing R1 `{a,b,c}`; existing R2 `{a,c}` | error (line 341) | the same error |
| old signature `addReaction(m, 'EX_c', {'c[c]'})` | error "Missing stoichiometry information" (intended) | unchanged |
| old signature with `[]` coefficients | error "No stoichiometry found!..." (misleading) | unchanged (out of scope) |

- **Decision (maintainer, 2026-12-06: "I prefer the error option for already existing
  reactions")**: a new reaction gets -1, as documented. An existing reaction changed with a
  metabolite list but no coefficients stops with an error, and the model is not changed.
- **Alternative considered**: -1 for existing reactions too, as the help literally says. Rejected
  by the maintainer, because someone changing a reaction rarely means "all consumed".

## R8. rxnIDexists: correct the help, not the output

- **Decision**: the help is corrected, and the output stays the position.
- **Rationale**: four callers index with it:
  - `getOrgansFromHarvey` (`modelClosed.rxns{rxnIDexists} = 'DM_atp_c_'`);
  - `testATPYieldFromCsources` (the same);
  - `testPathway` (`model.rxns(rxnExists)`);
  - `addSinkReactions` (`rxnsInModel(i) = rxnIDs` into a numeric array).

  Returning an ID would break them (Principle II).
- **Alternatives considered**: returning the ID as the help says. Rejected because of these
  callers.

## R9. The subsystem fix

- **Decision**: skip writing the subsystem of an existing reaction when `subSystem` is not given,
  instead of reading the default from `subSystems`.
- **Rationale**: the entry stays identical in value and type (a cell of cells or text), with no
  conversion. Reading it as the default and writing it back would turn a text entry into a cell
  (line 270-271 wraps text in a cell).

## R10. Interplay

- #2730 adds a quarantine-only `test/verifiedTests/reconstruction/testRefinement/testAddReaction.m`,
  which records these three defects and asserts nothing. This branch adds a file at the same path
  that asserts the fixed behaviour. Whichever PR merges second gets an add/add conflict: keep this
  branch's file. Once merged, the back-fill ledger's blocker for addReaction is removed, which frees
  15 functions, 28 together with addMultipleReactions.
