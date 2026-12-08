# Feature Specification: Blocker batch A — 13 functions, 20 recorded defects

**Feature directory**: `specs/20261208-133922-blocker-batch-a`
**Branch**: `20261208-110251-remove-rxns-mets-fixes`. Per the maintainer (2026-12-08), there is no new
branch: "next move to the next defect but keep it on the same branch".
**Created**: 2026-12-08
**Status**: Draft
**Input**: Maintainer, 2026-12-08: "great commit it and next move to the next defect but keep it on
the same branch. I have about 10 days to take care of these defects and I have to fix about 20
defects per day".

## Background

The test back-fill (`specs/20261113-142115-test-backfill-tiers`) cannot write full tests for 229
functions. Each of them calls, directly or indirectly, a function with a recorded defect, called
its blocker. The remaining 104 blockers hold 185 defects.

This batch takes the 13 blockers that free the most functions per defect fixed: 20 defects, which
free 66 functions in the ledger of #2730, from 51 to 117.

The defects are those recorded in the test headers, under "Known defects documented". Their
TRIGGER, OBSERVED and EXPECTED fields are the acceptance basis.

| # | Function | Defects | Frees |
|---|---|---|---|
| 1 | `issueConfirmationWarning` | 1 | 6 |
| 2 | `minCardinalityConservationRelaxationVector` | 2 | 11 |
| 3 | `useDiet` | 2 | 8 |
| 4 | `calcdGHT` | 1 | 4 |
| 5 | `SteadyComSubroutines` | 1 | 4 |
| 6 | `relaxFBA_cappedL1` | 2 | 7 |
| 7 | `position` | 2 | 6 |
| 8 | `findRXNFiles` | 1 | 3 |
| 9 | `physiologicalConstraintsHMDBbased` | 1 | 3 |
| 10 | `parsave` | 1 | 3 |
| 11 | `readGeneRules` | 3 | 7 |
| 12 | `convertToIrreversible` | 2 | 4 |
| 13 | `mapFormula` | 1 | 2 |

### Maintainer decisions (2026-12-08)

- **`issueConfirmationWarning`**: "change the help and make it consistent with the code and mention
  that it only does that on jenkins CI machine". The code is unchanged. The help states that the
  function always issues the warning, and asks for a confirmation only when HOME contains `jenkins`.
- **`calcdGHT`**: "Enable for 1-3 species".
  - When `dHzero` is given and the reactant has 1 to 3 species, `dHf0` is computed.
  - With 4 or more species, `dHf0` is NaN, without an error, and the help says so.
  - The values are checked against a numerical Gibbs-Helmholtz derivative.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Calls that stopped with an error now return the documented result (Priority: P1)

Each call in the table works and returns what the help documents. Before the fix, it stopped with
an error.

| Function | Call (TRIGGER of the test header) | Result |
|---|---|---|
| `minCardinalityConservationRelaxationVector` | an inconsistent S with `checkConsistency` 1 (also the default when `param` is given) | the check runs and the relaxation follows: `relaxRxnBool = [0 0 0 1]` |
| `minCardinalityConservationRelaxationVector` | `S = [1 -3]`, `epsilon` 0.5 | the bounds have the right lengths: `relaxRxnBool = [1 1]` |
| `useDiet` | a diet with fewer rows than columns (1x3, 2x3) | the listed bounds are set |
| `SteadyComSubroutines('initialize', modelCom)` | `infoCom` given, no `indCom` | `indCom` is built from `infoCom` |
| `relaxFBA_cappedL1` | no `toBeUnblockedReactions` | the default `zeros(n,1)`, as in `relaxedFBA` |
| `position` | an attribute name that also occurs inside another attribute (`id` in `metaid`) | the value of the named attribute (`'re2'`) |
| `findRXNFiles` | every reaction has an RXN file, three outputs | `internalRxnBool` is assigned (true for internal reactions) |
| `readGeneRules` | a rule in parentheses (`'(g1 or g2)'`, `'(g1)'`), a gene whose name contains "or" or "and" | the term list, as for the same rule without parentheses |
| `readGeneRules` | every `grRules` entry empty | an empty term list, with zero counts |
| `convertToIrreversible(..., 'orderReactions', true)` | a model with `C` | `C` with its columns in reaction order, each with the right sign |
| `mapFormula` | no listed reaction in the map | empty `formulaList` and `rxnsList`, with `absentRxns` listing them |

**Acceptance**: each row is a test assertion that fails on the base code (test-first) and passes
after the fix.

### User Story 2 - Results that were wrong are right (Priority: P1)

| Function | Before | After |
|---|---|---|
| `calcdGHT` | `dHf0` always NaN | `dHf0` computed for 1-3 species when `dHzero` is given; it matches `-T^2 d(dGf0/T)/dT` (numerical) to 1e-6 relative |
| `physiologicalConstraintsHMDBbased` | `ExclList` ignored for the blood exchanges of organs other than the kidney | the bounds of the reactions in `ExclList` are unchanged |
| `parsave` | a structure without `rxns` is silently not saved | it is saved |
| `readGeneRules` | `reactionKO2term` points into the term list before it is reordered | `term(reactionKO2term(i)).output` is `reactionKO_<i>` for every reaction with a rule |
| `convertToIrreversible` | the `C` columns of the flipped (`_r`) reactions keep their sign | negated, like `S`: `C = [1 -2 3 -1 -3]` in the header's example |

**Acceptance**: each row is an assertion that fails on the base code and passes after the fix.

### User Story 3 - Options and output do what the help says (Priority: P2)

| Function | Before | After |
|---|---|---|
| `relaxFBA_cappedL1` | `param.minLB` overwritten (the code tested `maxLB`) | a given `minLB` is kept |
| `useDiet` | numeric bounds become NaN | numeric bounds are applied as given; text bounds as before |
| `position` | prints the start index, the rest of the line and the end index | no output |
| `issueConfirmationWarning` | the help says it always blocks until confirmed | the help says what the code does (maintainer decision) |

### User Story 4 - The maintainer knows whether callers' results change (Priority: P1)

For each changed function, the tests of its callers are run on the fixed code, and any failure is
classified against the base commit (`64e04bfde`). A change in a caller's result is reported before
the commit.

### Edge Cases

- `calcdGHT` with `dHzero` empty: unchanged (`dHf0` NaN, `dGf0` as before).
- `calcdGHT` with 4 or more species and `dHzero` given: `dHf0` is NaN, with no error.
- `calcdGHT` with the multiple-precision branch (the `mp` toolbox is absent): not reachable here.
  It is recorded as a coverage exemption if its lines stay uncovered.
- `useDiet` with a 3x3 diet: as before. A one-row diet with two columns: only lower bounds are set.
- `useDiet` with mixed text and numeric bounds: each entry is converted on its own.
- `parsave` with a model of 300,000 or more reactions: `-v7.3`, as before.
- `position` with an attribute that is absent: the error is unchanged, and its message is documented.
- `readGeneRules` with mixed "and" and "or" without parentheses: still "Boolean functions are
  inappropriate". This is documented behaviour; the `save('readGeneRules.mat')` before the error
  is a separate cosmetic side effect, recorded if it is not in scope.
- `convertToIrreversible` with several constraints (k > 1, k ~= n), with and without
  `orderReactions`.
- `minCardinalityConservationRelaxationVector` with a consistent S and `checkConsistency` 1:
  returns after the check, as before, with no relaxation.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001** `issueConfirmationWarning`: the help is corrected (maintainer decision). The code is
  unchanged, and the test asserts the documented behaviour on both kinds of HOME.
- **FR-002** `minCardinalityConservationRelaxationVector`: when the consistency check finds S
  inconsistent (any LP status other than 1), the relaxation runs. The relaxation's upper bounds
  are `[inf(mlt,1); (1/epsilon)*ones(nlt,1)]`. A `printLevel` of 3 no longer reads a missing `x`.
- **FR-003** `useDiet`: loops over the rows of the diet. Each bound may be text or a number.
- **FR-004** `calcdGHT`: computes `dHf0` when `dHzero` is given, for 1-3 species, and returns NaN
  otherwise without an error. The help documents both cases.
- **FR-005** `SteadyComSubroutines('initialize')`: builds `indCom` from `infoCom` before using it.
- **FR-006** `relaxFBA_cappedL1`:
  - `minLB` gets its default only when it is absent;
  - `toBeUnblockedReactions` defaults to `zeros(n,1)`.
- **FR-007** `position`:
  - finds the attribute as a whole name, i.e. preceded by a space or the start of the line and
    followed by `="`;
  - prints nothing.
- **FR-008** `findRXNFiles`: assigns `internalRxnBool` on every path.
- **FR-009** `physiologicalConstraintsHMDBbased`: no reaction in `ExclList` receives an updated
  bound in any branch.
- **FR-010** `parsave`: saves a structure without `rxns` (as the variable `data`, as for every
  other input that is not a model).
- **FR-011** `readGeneRules`:
  - accepts rules enclosed in parentheses, and gene names that contain "or" or "and";
  - returns an empty term list for a model without rules;
  - `reactionKO2term` indexes the returned (reordered) term list.
- **FR-012** `convertToIrreversible`:
  - negates the `C` columns of flipped reactions;
  - `orderReactions` reorders the `C` columns without negating them a second time, for any number
    of constraints.
- **FR-013** `mapFormula`: returns empty `formulaList` and `rxnsList` when no listed reaction is in
  the map.
- **FR-014** Help and records:
  - Each changed function's help states the exact behaviour, with a dated NOTE listing the behaviour
    before the fix.
  - Each test header moves the fixed defect out of "Known defects documented".
  - `test/known-defects.md` is regenerated.
- **FR-015** Coverage: each touched test reaches full coverage of its whole function (memory: full
  coverage), with any uncovered line documented as an exemption. `minCardinalityConservationRelaxationVector`
  gets its test on this branch. It exists only on #2730, so the conflict is noted in the PR.
- **FR-016** Callers: the verified tests of every caller of the 13 functions run on the fixed code,
  and every failure is classified against the base commit. Valid calls of the callers keep their
  results, apart from the documented fixes.
- **FR-017** Valid calls that worked before give the same result, except where the result was the
  defect.

### Key Entities

- **Defect record**: an entry in a test header (DEFECT, SEVERITY, TRIGGER, OBSERVED, EXPECTED, LINES).
- **Blocker**: a function whose defect keeps a back-fill test from being written for its callers.

## Success Criteria *(mandatory)*

- **SC-001** All 20 defects are resolved: 19 fixed in code, and 1 resolved by a help correction
  (`issueConfirmationWarning`, maintainer decision).
- **SC-002** Each fix has an assertion that fails on the base code and passes after it (test-first
  record).
- **SC-003** The 13 functions are fully covered by their tests, or their uncovered lines are
  documented exemptions.
- **SC-004** No caller's test changes from pass to fail.
- **SC-005** `test/known-defects.md` drops by 20 entries (913 to 893). The
  `minCardinalityConservationRelaxationVector` entries count only if its test is on this branch.

## Assumptions

- The base for the comparison is `64e04bfde`.
- The ledger and the defect counts come from #2730's scratch copy. The test files are on this
  branch, except `testMinCardinalityConservationRelaxationVector`, which is taken from #2730 and
  completed.
- LP solves use the toolbox default solver on this machine.
- Per the maintainer's schedule, the batch is reviewed as one feature and committed as one commit
  on this branch.

## Traceability

Each defect row is in its test header. The ranking is the greedy "functions freed per defect" over
the #2730 ledger, recomputed on 2026-12-08 after removeRxns and removeMetabolites.
