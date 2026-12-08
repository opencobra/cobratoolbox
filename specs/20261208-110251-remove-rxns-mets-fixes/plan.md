# Implementation Plan: removeRxns removes the constraints its options name; removeMetabolites handles every removal

**Branch**: `20261208-110251-remove-rxns-mets-fixes` (built on `20261206-225119-add-rxns-rules-input`, itself built on #2733) | **Date**: 2026-12-08 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261208-110251-remove-rxns-mets-fixes/spec.md`

## Summary

`removeRxns`' constraint block is rewritten around two row masks:
- `involvesKept`: the row has a coefficient on a kept reaction, or on an extra variable (`D`);
- `involvesRemoved`: the row has a coefficient on a removed reaction.

| Option | Rows kept |
|---|---|
| `'exclusive'` (default), `'legacy'` | `involvesKept` |
| `'inclusive'` | `involvesKept & ~involvesRemoved` |
| `'infeasible'` | `involvesKept`, minus the rows with `involvesRemoved` that cannot be met by the kept reactions within their bounds |
| anything else | error `COBRA:removeRxns:ctrsRemoveMethod` |

These masks are exactly the old `'inclusive'` and old `'exclusive'` swapped (research R1). The rows
are then removed in one common step by `removeFieldEntriesForType(..., 'ctrs', ...)`, which also
removes the rows of `D` (R3). The lists of removed items are always lists: empty when nothing was
removed.

`removeMetabolites` loses its early `return` (R5), and returns an empty cell array when it is not
asked to remove reactions.

The 7 `src` call sites and the 2 `test/tutorialDerived` call sites that pass `'inclusive'` now pass
`'exclusive'`, so they keep their results.

**Downstream check (maintainer's request)**: the whole verified suite is run once, with a shim
placed first on the path. For every call to `removeRxns` or `removeMetabolites` from outside these
two functions, the shim runs the base branch's code and the fixed code on the same input. It
records whether the outputs are equal, and returns the fixed outputs (Design 6). Tests that fail
are rerun with the base branch's functions to classify them.

## Technical Context

**Language/Version**: MATLAB R2025a (toolbox minimum R2016b; no new language features)

**Primary Dependencies**: toolbox functions only: `removeFieldEntriesForType`,
`getCorrespondingCols`, `solveCobraLP` (for `'infeasible'`), `optimizeCbModel` and `verifyModel`
in the tests

**Storage**: N/A

**Testing**:
- `testRemoveRxns` (extended to full coverage);
- `testRemoveMetabolites` (new, full coverage);
- the full verified suite under the comparison shim;
- coverage via `specs/20261113-142115-test-backfill-tiers/tools/run_coverage.sh`.

**Target Platform**: all supported platforms

**Project Type**: MATLAB library

**Performance Goals**:
- The two functions keep their cost: two `any` over `C` replace the old `getCorrespondingRows`
  calls.
- `'infeasible'` solves one small LP per constraint that involves both kept and removed reactions,
  as before (it used to solve one per constraint with no kept reaction).

**Constraints**:
- Backward compatibility (Principle II): the default's meaning changes; that is the maintainer's
  decision, and the downstream check measures its effect.
- Every explicit `'inclusive'` caller in this repository keeps its result.

**Scale/Scope**:
- 2 functions;
- 7 `src` call sites and 2 `test/tutorialDerived` call sites (one word each);
- 1 extended test and 1 new test;
- the comparison tools under `verification/`.

## Constitution Check

- **Scientific code quality**: the change is in the model-reduction layer. The constraint system
  `C v + D w (sense) d` is reduced consistently: rows and columns, `D` with `C`. Removing a reaction
  is treated as fixing its flux at 0 (R1). No solver interface changes.
- **Testing and reproducibility**:
  - Test first: the new sections fail on the base code, and `verification/test-first.txt` records it.
  - Coverage of both functions is 100% or exempted with reasons (III-Coverage; the maintainer's
    standing rule).
  - The comparison run and the classification are recorded under `verification/`.
  - The registry is regenerated (III-Defects).
- **User experience and diagnostics**:
  - The message "N model.C constraints removed" is kept.
  - An unknown option gets an error with an identifier that names the accepted values.
  - The duplicate-ID warning from #2733 is unchanged.
  - The help states every option and output exactly.
- **Performance and numerical integrity**:
  - No loss of solution quality.
  - `'infeasible'` uses `stat ~= 1` as "cannot be met", as before.
  - The LP for each row includes the kept reactions' bounds and, when present, the extra variables'
    bounds (`evarlb`, `evarub`).
- **External-solver configuration audit**: `'infeasible'` calls `solveCobraLP` with a zero
  objective on one row and simple bounds: a feasibility problem of 1 row. Solver defaults are fine
  for it; no parameters are set (as before). The tests use whatever LP solver is installed (glpk
  here).
- **Dependency minimisation**: None.
- **Spec-driven scope control**:
  - **Edited**:
    - `src/reconstruction/refinement/removeRxns.m`;
    - `src/reconstruction/refinement/removeMetabolites.m`;
    - the 7 `src` callers (one word each);
    - the 2 `test/tutorialDerived` scripts (one word each);
    - `test/verifiedTests/reconstruction/testRefinement/testRemoveRxns.m`;
    - new `test/verifiedTests/reconstruction/testRefinement/testRemoveMetabolites.m`;
    - `test/known-defects.md` (regenerated).
  - **Not edited**: the `tutorials` and `papers` submodules (separate repositories, noted in the
    PR); `getCorrespondingRows` and `removeCOBRAConstraints` (R4).
- **MATLAB coding standards**:
  - No `evalc`.
  - The shim does not suppress the base call's output: both calls print (R7, VII-A and VII-B).
  - try/catch blocks report `ME.stack` or rethrow.
  - No new `nargin` (the existing ones in `removeMetabolites` stay; they are the function's API).
- **Parameter-setting fidelity**: N/A.
- **Artifact placement**:
  - Source edits stay in `src/`; tests stay beside their peers.
  - The comparison tools, logs and records go in `specs/20261208-110251-remove-rxns-mets-fixes/verification/`,
    the documented place for feature verification records, as in earlier features.
  - The generated shim and renamed copies are written to a temporary folder outside the repository
    and are not committed.

## Project Structure

### Documentation (this feature)

```text
specs/20261208-110251-remove-rxns-mets-fixes/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/removeRxns-removeMetabolites.md
├── checklists/requirements.md
├── tasks.md                       (/speckit-tasks)
├── verification/                  (baseline, test-first, coverage, comparison tools and results)
├── review.md, pr-note.md
└── agent-runs/<stamp>-implement/implementation-receipt.md
```

### Source Code (repository root)

```text
src/reconstruction/refinement/removeRxns.m            (constraint block, lists, help, NOTE)
src/reconstruction/refinement/removeMetabolites.m     (early return, list, help, NOTE)
src/reconstruction/modelGeneration/fluxConsistency/findFluxConsistentSubset.m        ('inclusive' -> 'exclusive')
src/reconstruction/modelGeneration/fluxConsistency/findSignedCyclicFluxConsistentSubset.m
src/reconstruction/modelGeneration/stoichConsistency/findStoichConsistentSubset.m
src/analysis/thermo/findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m (2 sites)
src/dataIntegration/XomicsToModel/thermoKernel/thermoKernel.m
src/dataIntegration/transcriptomics/createTissueSpecificModel.m
test/tutorialDerived/analysis/vonBertalanffy/findThermoConsistentFluxSubset/tutorial_findThermoConsistentFluxSubset.m
test/tutorialDerived/dataIntegration/thermoKernel/tutorial_thermoKernel.m
test/verifiedTests/reconstruction/testRefinement/testRemoveRxns.m
test/verifiedTests/reconstruction/testRefinement/testRemoveMetabolites.m (new)
test/known-defects.md (regenerated)
```

## Design

1. **Row masks** (after `selectRxns` is known; `C = model.C`):
   `involvesKept = any(C(:, selectRxns) ~= 0, 2)`, OR `any(model.D ~= 0, 2)` when `D` exists and has
   one row per constraint; `involvesRemoved = any(C(:, ~selectRxns) ~= 0, 2)`.
2. **Options** as in the Summary table. For `'infeasible'`, for each row `i` with
   `involvesKept(i) & involvesRemoved(i)`, an LP is solved:
   - `A = [C(i, selectRxns), D(i, :)]` (`D` part only when present);
   - `b = d(i)`, `csense = dsense(i)`;
   - `lb = [model.lb(selectRxns); evarlb]`, `ub = [model.ub(selectRxns); evarub]`;
   - `c = 0`, `osense = 1`.

   If `stat ~= 1`, row `i` is removed. A row whose only entries are on removed reactions is removed
   by the common rule of Design 1.
3. **Removal**: when any row is removed, `modelOut = removeFieldEntriesForType(modelOut,
   ~selectConstraints, 'ctrs', numel(selectConstraints))`, and the existing message is printed. This
   removes the rows of `C`, `D`, `d`, `dsense`, `ctrs`, `ctrNames` and any other constraint-sized
   field.
4. **Outputs**:
   - `ctrsRemovedList = model.ctrs(~selectConstraints)` (a column cell, possibly empty) when `ctrs`
     exists;
   - otherwise `~selectConstraints` (logical);
   - for a model without `C`, `cell(0, 1)`;
   - `metRemovedList = cell(0, 1)` when `metFlag` is false.
5. **removeMetabolites**:
   - the `if isempty(modelOut.S) return` is deleted;
   - the reaction selection already works on an empty matrix (R5);
   - `rxnRemovedList = cell(0, 1)` when `removeRxnFlag` is false;
   - the help documents the existing "dummy" rule.
6. **Comparison shim** (`verification/makeShim.sh`, `verification/compareShim/*.m` templates):
   - **Generated copies**, written to a temporary folder:
     - `removeRxns_base.m` and `removeMetabolites_base.m`, from `git show <base>:<file>`;
     - `removeRxns_new.m` and `removeMetabolites_new.m`, from the working tree.

     Each copy has its function name, and its call to the other function, renamed to the same
     version.
   - **Shims**: `removeRxns.m` and `removeMetabolites.m` in that folder, first on the path. Each one:
     1. finds its caller with `dbstack`;
     2. calls `*_base` with the same arguments, except that for the 9 switched call sites a
        `'ctrsRemoveMethod','exclusive'` pair is passed to the base as `'inclusive'`;
     3. calls `*_new` with the arguments unchanged;
     4. compares the outputs: the model field by field with `isequaln`, and the lists;
     5. appends a JSON record to the file named by the global `REMOVE_COMPARE_LOG`;
     6. returns the new outputs.

     A base call that errors is recorded and the new outputs are returned. A new call that errors
     is rethrown, which is the behaviour of the fixed code.
   - **Record fields**:
     - `test` (from a global set by the runner);
     - `fn`;
     - `caller` (`file:line`);
     - `same` (true/false);
     - `differs` (output names and, for the model, field names);
     - `listOnly` (true when the only difference is `{''}` or `[]` becoming an empty cell);
     - `baseError`;
     - `nRxns`;
     - `hasC`.
7. **Suite runs**:
   - `verification/runCompareSuite.m` is the earlier feature's `runSuite.m` with the shim folder on
     the path, the global test name set, and the log path. `verification/run_compare_suite.sh` runs
     it in memory-capped `matlab-safe` sessions (5G each, 2 sessions in parallel over halves of the
     list), restarting killed sessions.
   - The list is every `test/verifiedTests/**/test*.m`, plus the two edited `tutorialDerived`
     scripts.
   - Every failed or killed test is rerun alone with the base branch's two functions and the base
     versions of the 9 edited callers first on the path (`verification/extract_baseline.sh`), to
     classify it as caused by the change or pre-existing.
   - `verification/summarize_compare.py` writes `verification/compare-summary.md`, `calls.tsv` and
     `suite-results.tsv`.
8. **Report** (before commit, FR-015): every differing call grouped by call site, with the fix that
   explains it and the caller test's status. A caller with a `'infeasible'` difference gets its
   model checked (FBA status before and after) in the report.

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| A comparison shim and a second suite runner | The maintainer asked whether any caller's result changes; a pass/fail run alone cannot see a changed result that no test asserts | Running the suite twice and diffing logged outputs depends on both runs being identical call for call, and cannot isolate where a difference starts |
