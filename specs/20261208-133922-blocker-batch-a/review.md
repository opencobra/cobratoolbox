# Review: Blocker batch A — 13 functions, 20 recorded defects

On branch `20261208-110251-remove-rxns-mets-fixes`, after `64e04bfde` (maintainer, 2026-12-08: keep
it on the same branch).

## Impact

| Function | Before | After |
|---|---|---|
| `issueConfirmationWarning` | the help said it always waits for confirmation; the code asks only on Jenkins | help describes the code (maintainer decision); code unchanged |
| `minCardinalityConservationRelaxationVector` | an inconsistent network with the consistency check stopped with an error; the relaxation bounds had swapped lengths | the relaxation runs after a failed check; bounds `[inf for x; 1/epsilon for z]` |
| `useDiet` | a diet with fewer rows than columns stopped; numeric bounds became NaN | read row by row; numbers accepted |
| `calcdGHT` | `dHf0` always NaN | computed for 1-3 species when `dHzero` is given; NaN without error for 4+; NaN with a warning on overflow or NaN input |
| `SteadyComSubroutines('initialize')` | stopped when only `infoCom` was given | `indCom` built from `infoCom` first |
| `relaxFBA_cappedL1` | `minLB` overwritten; no default for `toBeUnblockedReactions` | `minLB` kept; default `zeros(n,1)` |
| `position` | a name also inside another (`id` in `metaid`) stopped it; debug output | whole-name match; silent; char input accepted; clear error when absent |
| `findRXNFiles` | `internalRxnBool` unassigned when every reaction has a file | always assigned, as a logical column |
| `physiologicalConstraintsHMDBbased` | `ExclList` ignored in the blood branch, and (found here) not honoured in the kidney, urine, CSF, milk and literature branches either | the input bounds of every `ExclList` reaction are kept |
| `parsave` | a structure without `rxns` silently not saved | saved as `data` |
| `readGeneRules` | rules in parentheses, genes named like `gor`, and rule-less models stopped; `reactionKO2term` pointed at the wrong terms | all read; map indexes the returned list, one entry per reaction |
| `convertToIrreversible` | `C` columns of flipped reactions kept their sign; `orderReactions` with `C` stopped or reordered rows; (found here) `C` with k = n rows was extended by rows | `C` negated like `S`; columns reordered; `C` handled by name |
| `mapFormula` | stopped when no listed reaction was in the map | empty lists |

## Verification

- **Test-first** (`verification/test-first.txt` and the per-function folders): every new test
  fails on the base functions at its new assertion. The exception is
  `testIssueConfirmationWarning`, whose fix is help-only.
- **Tests on the fixed code**: all 13 pass.
- **Coverage** (`verification/coverage.jsonl`): every executable line is covered, except documented
  exemptions:
  - dead `if 0` / `if 1` branches (minCard 116; calcdGHT 95, 177; relaxFBA_cappedL1 164-166,
    201-204, 237-247, 481-486, 528-529);
  - calcdGHT's multiple-precision branch (unreachable) and the unused part of its helper `maxstar`;
  - findRXNFiles 43 (`dir` never lists a name twice);
  - lines reachable only through a recorded defect (SteadyComSubroutines 404; relaxFBA_cappedL1 314).
  - `physiologicalConstraintsHMDBbased`: MATLAB's coverage tool reports no executable lines for this
    file. Measured with the profiler instead: 411 of 430 statements; the 19 missed ones are dead
    `if 0` code and two unreachable lines (`verification/physiologicalConstraintsHMDBbased/`).
- **calcdGHT's enthalpy**: the 1-3 species closed forms match `-T^2 d(dGf0/T)/dT` to 15
  significant digits (50-digit evaluation, `verification/calcdGHT/closed_forms_check.*`). In the
  test, it is checked against a central difference of `dGf0` (1e-6 kJ/mol), and against Alberty's
  species enthalpies averaged with the mole fractions (1e-9 kJ/mol).
- **convertToIrreversible**: for random fluxes, `C_irr v_irr = C v`, `S_irr v_irr = S v` and
  `c_irr' v_irr = c' v`, for every option combination and for k = 1, 2, n and nIrrev constraints.
- **Registry**: 913 -> 906. 18 entries are removed (minCard's 2 were not in this branch's
  registry); 11 new entries were found while covering and are recorded, not fixed.
- **Callers** (`verification/callers.txt`, `verification/classification.txt`): 142 tests, 138 passed,
  4 skipped (full mode, MOSEK, Statistics Toolbox), none failed.

## Decisions

- **Maintainer**: `issueConfirmationWarning` help-only; `calcdGHT` enabled for 1-3 species.
- **Taken in the spec and accepted with `/speckit-implement`**:
  - `parsave` saves a structure without `rxns` as `data`;
  - `useDiet` applies numeric bounds as given.
- **Beyond the records, within the approved FRs**:
  - `convertToIrreversible`: `C` with as many rows as reactions (FR-012: "any number of
    constraints");
  - `physiologicalConstraintsHMDBbased`: `ExclList` in every branch (FR-009: "in any branch"). The
    plan wrongly said that kidney and urine already handled it.
- **Removed**: a check in `testCalcdGHT` against a literature constant (1.4775 kJ/mol) that could
  not be confirmed from a source; the exact derivative and species-sum checks remain.
- **Test technique**: `testIssueConfirmationWarning` and `testRelaxFBA_cappedL1` put a stand-in
  (`input`, `solveCobraLP`) first on the path in a temporary folder, to reach a prompt and a solver
  status that cannot be produced otherwise. Both are removed at the end of the section.

## Open points for the maintainer

- **calcdGHT overflow**: in double precision, the 2- and 3-species closed forms overflow for very
  negative species energies (about -1760 kJ/mol or lower: ADP, ATP...). These reactants get NaN,
  with a warning. The mole-fraction-weighted form (sum of `mf_i` times the species transformed
  enthalpies) is mathematically identical (checked to 1e-9 in the test) and does not overflow.
- **New defects** (11) are recorded in the headers. Several are one-line fixes for a later batch.

## Interplay

- `testMinCardinalityConservationRelaxationVector.m` also exists, quarantined, on #2730
  (blocker-fixes-two, on hold). Whichever merges second conflicts on it: keep this branch's file.
