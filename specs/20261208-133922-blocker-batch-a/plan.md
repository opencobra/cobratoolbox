# Implementation Plan: Blocker batch A — 13 functions, 20 recorded defects

**Branch**: `20261208-110251-remove-rxns-mets-fixes` (no new branch; maintainer 2026-12-08)
**Date**: 2026-12-08 | **Spec**: [spec.md](spec.md) | **Base for comparison**: `64e04bfde`

## Summary

Fix the 20 defects recorded for the 13 blockers in [spec.md](spec.md). One defect is resolved by a
help correction (`issueConfirmationWarning`, maintainer decision); the other 19 are code fixes.
Each fix is test-first, against the TRIGGER of its record. Each touched test is brought to full
coverage of its function. The callers' tests are then run and classified against the base commit.

## Technical Context

- **Language**: MATLAB R2025a. Every session runs through a memory-capping MATLAB launcher (`MATLAB_SAFE`).
- **Solvers**: the default LP solver of the toolbox (gurobi on this machine). MOSEK's licence has
  expired.
- **Tests**: `test/verifiedTests/**`, run with `runFeatureTests.m` (the previous feature's runner,
  copied).
- **Coverage**: `specs/20261113-142115-test-backfill-tiers/tools/run_coverage.sh`.
- **Registry**: `python3 .github/scripts/known_defects.py`.
- **Line endings**: each file keeps its own. The CRLF files are edited with Python `newline=''`.

## Constitution Check

- **VI (gate)**: source is edited only after this plan and tasks, and an explicit
  `/speckit-implement`.
- **II (backward compatibility)**: valid calls keep their results (FR-017). The help NOTE lists the
  behaviour before the fix. The behaviour changes are the fixes themselves: `calcdGHT`'s `dHf0`
  values; `convertToIrreversible`'s `C` signs; `parsave` writing a file; `physiologicalConstraintsHMDBbased`
  honouring `ExclList`.
- **III (testing)**:
  - each defect has an assertion that fails on the base code;
  - each test reaches full coverage, or documents its exemptions;
  - each header is updated, and the registry regenerated.
- **IV (solver abstraction)**: no solver-specific code is added.
- **X (single source)**: the defect records stay in the test headers. The registry is generated
  from them.
- **Privacy**: the staged diff is scanned before the commit.

## Project Structure

```text
specs/20261208-133922-blocker-batch-a/
├── spec.md, plan.md, research.md, tasks.md, review.md, pr-note.md
├── checklists/requirements.md
├── verification/   (test-first, coverage, callers, classification)
└── agent-runs/<stamp>-implement/implementation-receipt.md
```

**Source and tests**: the 13 functions, and their tests listed in spec.md.
`testMinCardinalityConservationRelaxationVector.m` is taken from the #2730 branch
(`20261125-161147-blocker-fixes-two`) and completed.

## Design (one entry per function; the line numbers are from the records)

1. **`issueConfirmationWarning`**: help only. The function issues the warning. When HOME contains
   `jenkins`, it also asks for `Y` and stops with "Aborted by user" otherwise. Everywhere else, it
   returns after the warning. The help says this, and that the comment's intent was the opposite.
   - **Test**: no prompt outside jenkins. With HOME set to jenkins, `input` is reached: in `-batch`
     it stops with `MATLAB:services:MissingRequiredCapability`, which the test asserts.
2. **`minCardinalityConservationRelaxationVector`**:
   - `done = solutionRelax.stat == 1` after the check, so an inconsistent S goes on to the
     relaxation;
   - the relaxation's `ub = [inf(mlt,1); (1/epsilon)*ones(nlt,1)]`, the same order as `lb`;
   - with `printLevel` 3, `x` is read only when it is set.
3. **`useDiet`**:
   - loops over `size(dietConstraints,1)`;
   - converts each bound with a local `toBound`: text goes through `str2double`, and a number is
     used as it is.
4. **`calcdGHT`**:
   - remove `dHzero = []` (line 195), so the 1-, 2- and 3-species formulas run when `dHzero` is
     given;
   - with 4 or more species, `dHf0 = NaN`, without the error of line 405;
   - a NaN from overflow in the 1-3 species formulas also returns NaN, with a warning instead of an
     error, so callers that got NaN before do not stop now;
   - the help documents this.
   - **Check**:
     - `dHf0` against a central difference of `-T^2 d(dGf0/T)/dT`, using `calcdGHT` itself at
       `temp ± h`, if its `dGf0` temperature dependence is consistent with the formula (research
       R1);
     - otherwise, against Alberty's tabulated values (the `Alberty2006` data shipped with the
       toolbox).
5. **`SteadyComSubroutines('initialize')`**: move lines 72-73 (`nSp`, `nRxnSp`) after the block that
   builds `indCom`.
6. **`relaxFBA_cappedL1`**:
   - `if ~isfield(param,'minLB')`;
   - the default `param.toBeUnblockedReactions = zeros(n,1)`;
   - the help documents the default.
7. **`position`**:
   - the value comes from `regexp(line, ['(?<=^|\s)' ID '="([^"]*)"'], 'tokens', 'once')` and its
     token extents;
   - `p_st` and `p_ed` are the first and last index of the value, as before;
   - the `disp` calls and the unsuppressed `p_st` are removed;
   - an absent attribute keeps an error, whose message is documented.
8. **`findRXNFiles`**: compute `internalRxnBool` before `if any(~rxnRXNBool)`, and keep only the
   printing inside that block.
9. **`physiologicalConstraintsHMDBbased`**: in the general blood branch (lines 447-525) and the CSF
   branch (lines 602-603), a reaction in `ExclList` is skipped, as the kidney and urine branches
   already do.
10. **`parsave`**: `else save(fname, 'data')` for a structure without `rxns`. The `-v7.3` switch
    applies to models only, as before.
11. **`readGeneRules`**:
    - detect the operators as whole words (`regexp '\<(and|or)\>'`), not as substrings;
    - when a parenthesised group holds one token (`(g1)`, `(term_1)`), replace it by the token,
      without making a term;
    - a rule that is one gene after this is an `equal` term, as before;
    - for a model without rules, return an empty term list and zero counts;
    - after the reordering, recompute `reactionKO2term` from the `output` names.
12. **`convertToIrreversible`**:
    - when `C` exists, the flip block also negates `C(:,backReacs)`;
    - `orderReactions` reorders the `C` columns with `reacorder` only (the new columns were already
      negated at line 127);
    - **check**: for random fluxes `v` within the bounds, the irreversible fluxes `v_irr` mapped
      from `v` satisfy `C_irr*v_irr == C*v`, with and without `orderReactions` and
      `flipOrientation`, for k = 1, 2 and n constraints.
13. **`mapFormula`**: initialise `formulaList = cell(0,1)` and `rxnsList = cell(0,1)` before the
    loop.

**Callers (FR-016)**: the callers of the 13 functions come from `callgraph-raw.tsv` and `grep`.
Their verified tests are run on the fixed code, and each failure is rerun on the base commit
(`git worktree` at `64e04bfde`) to classify it.

## Complexity Tracking

None. Each fix is local to its function.
