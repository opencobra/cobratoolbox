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
