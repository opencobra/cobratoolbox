# Review: Restore the code a merge dropped

Branch `20261210-163718-restore-merge-drops`, from `upstream/develop` at `e431755b2` (own branch and
pull request, maintainer, 2026-12-10).

## Impact

| File | `develop` now | After |
|---|---|---|
| `findRxnIDs` | a list of more than one ID, with two outputs, stops ('listIndex not assigned'); a duplicated single ID stops (no `warnDuplicates`) | the reviewed version of #2733, byte for byte |
| `physiologicalConstraintsHMDBbased` | `ExclList` ignored, silently | `ExclList` reactions keep the input bounds (#2737); the fork side's changes kept |
| `listBiGGModels`, `changeGeneAssociation` | the fork's function terminators lost | terminators back; behaviour unchanged |
| `test/known-defects.md` | hand-merged, 906 entries, 8 of them fixed | generated, 1037 entries; `--check` passes |
| 3 test headers | no defects section, so the generator stops | "None found." |

## Verification

- **Merge audit** (`verification/merge-audit.txt`):
  - the seven conflicted files are exactly the seven where `8ff6ab99f` differs from git's
    automatic merge;
  - in `removeRxns.m` and `loadBiGGModel.m` both sides are present; the other five dropped a
    change;
  - for physio, `listBiGGModels` and `changeGeneAssociation`, the fixed file's diff from the
    opencobra version is exactly the fork side's diff from the base;
  - `findRxnIDs` equals the opencobra blob, which already has the fork's only change (the
    terminator).
- **Test-first** (`verification/test-first.txt`): the 38 tests fail with the `develop` versions
  first on the path: 37 with the `listIndex` message, and 1 on `ExclList`, as in the CI report.
- **Fixed code** (`verification/test-final.txt`): the 38 pass, and the 4 tests of the other
  touched files pass.
- **Coverage**:
  - `findRxnIDs` 37 of 37 lines (`verification/coverage.jsonl`);
  - `physiologicalConstraintsHMDBbased` 411 of 430 statements with the profiler: the same 19 dead
    or unreachable statements as before the merge (`verification/physio-coverage-profiler.txt`).
- **`checkcode`**: no parse or terminator error in the four files (`verification/checkcode.txt`).
- **Scope** (`verification/diff-scope.txt`): 4 source files, 3 test headers, the registry.

## Decisions

- **Restore, don't revert**: reverting `8ff6ab99f` would also remove the fork's work delivered by
  #2738.
- **Header-only test edits** (analyze note C1): the three tests gain only the defects section the
  generator requires, and no assertion changes. Their coverage scope is untouched:
  - the two BiGG tests were completed in #2734;
  - `testCheckModelPropertiesSkip` covers one path of `checkModelProperties`, whose full test is
    `testCheckModelProperties.m`.
- **The test runner needs absolute paths**: a failing test leaves MATLAB in its own folder, so
  with relative paths the next tests can't be found (the first test-first run, discarded). The
  absolute lists and raw logs stay outside the repository; only path-free summaries are recorded.

## Out of scope (reported in the pull request)

- `testGreedyExtremeRayBasis`, `testGreedyExtremeRayBasisResume`: bit-for-bit gurobi references
  from another machine; nothing from the merge reaches them.
- `testCheckThermodynamicConsistency`: failing since 2026-11-25, before these merges.
