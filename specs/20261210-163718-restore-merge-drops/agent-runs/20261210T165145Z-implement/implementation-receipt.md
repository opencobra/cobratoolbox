# Implementation receipt — 20261210-163718-restore-merge-drops

## Prompt

Maintainer, 2026-12-10, after the diagnosis of the 41 failures in the CI report of #2738:
"yes, prepare the fix as its own branch and PR and use the speckit. use the spec kit commands
yourself". The Spec Kit phases specify, plan, tasks, analyze and implement were run in this session
on that instruction.

## Final response

The fix is ready as its own PR. Spec Kit ran from start to finish: specify, plan, tasks, analyze and implement.

**Branch** `20261210-163718-restore-merge-drops`, from `upstream/develop` (`e431755b2`), is pushed to your fork. It is one commit, without a co-author line.

[Open the prefilled PR](https://github.com/opencobra/cobratoolbox/compare/develop...farid-zare:cobratoolbox:20261210-163718-restore-merge-drops?expand=1&title=Restore%20the%20code%20the%20merge%20of%20%232738%20dropped&body=%23%23%20Summary%0A%0AThis%20PR%20fixes%2038%20of%20the%2041%20tests%20that%20fail%20on%20%60develop%60%20since%20%232738.%20It%20puts%20back%20what%20the%20hand%20resolution%20of%20that%20merge%20dropped%3A%20the%20second%20half%20of%20%60findRxnIDs%60%2C%20the%20%60ExclList%60%20block%20of%20%60physiologicalConstraintsHMDBbased%60%2C%20and%20the%20function%20terminators%20of%20two%20files.%20It%20also%20regenerates%20the%20defect%20registry.%20Each%20restored%20block%20is%20the%20version%20already%20reviewed%20and%20merged%2C%20and%20no%20behaviour%20is%20new.%0A%0A%23%23%20What%20happened%0A%0ACommit%20%608ff6ab99f%60%20merged%20opencobra%20%60develop%60%20%28%232730%2C%20%232733%2C%20%232734%2C%20%232735%2C%20%232737%29%20into%20the%20fork%27s%20%60develop%60%20for%20%232738.%20Seven%20files%20conflicted.%20Recomputing%20the%20merge%20with%20%60git%20merge-tree%60%20shows%20that%20every%20file%20without%20a%20conflict%20equals%20git%27s%20automatic%20merge.%20In%20five%20of%20the%20seven%20conflicted%20files%2C%20though%2C%20the%20hand%20resolution%20kept%20one%20side%20and%20dropped%20the%20other%20side%27s%20change.%20The%20CI%20report%20of%20%232738%20has%2041%20failures%3B%20every%20PR%20before%20it%20had%201.%0A%0A%23%23%20The%20dropped%20code%2C%20and%20its%20impact%0A%0A%23%23%23%20%60findRxnIDs%60%3A%20the%20second%20output%20%2837%20failing%20tests%29%0A%0A%232733%20gave%20%60findRxnIDs%60%20a%20second%20output%2C%20%60listIndex%60%2C%20and%20the%20expansion%20of%20duplicated%20reaction%20IDs.%20The%20merge%20kept%20only%20the%20first%20half%20of%20the%20function.%20So%20any%20call%20with%20more%20than%20one%20ID%20and%20two%20outputs%20stopped%20with%3A%0A%0A%3E%20Output%20argument%20%22listIndex%22%20%28and%20possibly%20others%29%20not%20assigned%20a%20value%20in%20the%20execution%20with%20%22findRxnIDs%22%20function.%0A%0A%60changeRxnBounds%60%20and%20other%20functions%20changed%20by%20%232733%20ask%20for%20%60listIndex%60%2C%20so%20most%20FBA%20set-ups%2C%20gene%20deletions%2C%20OptKnock%2C%20SteadyCom%20and%20the%20microbiome%20tests%20stopped.%0A%0A-%20%2A%2ABefore%2A%2A%20%28%60develop%60%20now%29%3A%20the%20file%20ends%20after%20%60ismember%60%3B%20there%27s%20no%20%60listIndex%60%20for%20a%20list%2C%20and%20no%20%60warnDuplicates%60%2C%20the%20local%20function%20the%20single-ID%20path%20calls.%0A-%20%2A%2AAfter%2A%2A%3A%20the%20file%20is%20the%20reviewed%20version%20of%20%232733%2C%20byte%20for%20byte.%20The%20fork%20side%20had%20only%20added%20the%20function%20terminator%2C%20and%20that%20version%20already%20has%20it.%20%28%60specs%2F20261210-163718-restore-merge-drops%2Fpr-note.md%60%20has%20the%20restored%20lines.%29%0A%0A%23%23%23%20%60physiologicalConstraintsHMDBbased%60%3A%20%60ExclList%60%20%281%20failing%20test%29%0A%0A%232737%20made%20the%20documented%20%60ExclList%60%20work%3A%20the%20reactions%20in%20it%20keep%20the%20bounds%20of%20the%20input%20model.%20The%20merge%20dropped%20the%20block%20that%20does%20this%2C%20so%20%60ExclList%60%20was%20ignored%20again%2C%20silently.%0A%0A-%20%2A%2ABefore%2A%2A%20%28%60develop%60%20now%29%3A%20no%20block%3B%20an%20%60ExclList%60%20reaction%20gets%20the%20bounds%20computed%20by%20the%20branches.%0A-%20%2A%2AAfter%2A%2A%3A%20the%20block%20is%20back%2C%20before%20the%20function%27s%20final%20%60end%60.%20The%20fork%27s%20own%20changes%20to%20the%20file%20are%20kept%3A%20the%20row%20separators%2C%20the%20%60catch%60%20lines%20and%20the%20terminator.%0A%0A%60%60%60matlab%0A%25%25%20reactions%20in%20ExclList%20keep%20the%20bounds%20of%20the%20input%20model%0Aif%20~isempty%28ExclList%29%0A%20%20%20%20excluded%20%3D%20ismember%28modelConstraint.rxns%2C%20ExclList%29%3B%0A%20%20%20%20modelConstraint.lb%28excluded%29%20%3D%20model.lb%28excluded%29%3B%0A%20%20%20%20modelConstraint.ub%28excluded%29%20%3D%20model.ub%28excluded%29%3B%0Aend%0A%60%60%60%0A%0AThe%20fixed%20file%20equals%20the%20opencobra%20version%20plus%20exactly%20the%20fork%20side%27s%20changes%3A%20their%20diffs%20are%20identical.%0A%0A%23%23%23%20%60listBiGGModels%60%2C%20%60changeGeneAssociation%60%3A%20function%20terminators%20%28no%20failing%20test%29%0A%0AThe%20fork%20side%20ended%20every%20function%20with%20%60end%60%2C%20for%20RunMat%20compatibility.%20In%20these%20two%20files%20the%20merge%20took%20the%20opencobra%20version%20and%20lost%20the%20terminators.%20MATLAB%20doesn%27t%20need%20them%2C%20but%20RunMat%20does.%20They%27re%20added%20back%3B%20nothing%20else%20changes.%0A%0A%23%23%23%20%60test%2Fknown-defects.md%60%3A%20regenerated%0A%0AThe%20registry%20is%20generated%20from%20the%20test%20headers%2C%20but%20it%20was%20merged%20by%20hand.%20It%20listed%20906%20defects%3A%20it%20kept%208%20entries%20for%20defects%20%232737%20fixed%2C%20and%20missed%20entries%20recorded%20on%20the%20fork%20side.%20Regenerated%2C%20it%20lists%201037%2C%20and%20%60known_defects.py%20--check%60%20passes.%0A%0AThe%20generator%20stopped%20on%20three%20test%20headers%20that%20had%20no%20%22Known%20defects%20documented%22%20section%3B%20that%20gap%20predates%20the%20merge%2C%20one%20on%20each%20side.%20Each%20now%20says%20%22None%20found.%22%3A%0A%0A-%20%60testListBiGGModels%60%2C%20%60testLoadBiGGModel%60%20%28%232734%20recorded%20no%20defect%29%3B%0A-%20%60testCheckModelPropertiesSkip%60%20%28the%20defects%20of%20%60checkModelProperties%60%20are%20recorded%20in%20%60testCheckModelProperties%60%29.%0A%0ANo%20assertion%20changes.%0A%0A%23%23%20Tests%20%28R2025a%2C%20gurobi%29%0A%0A-%20%2A%2AThe%2038%20tests%2A%2A%3A%0A%20%20-%20all%20fail%20on%20%60develop%60%20%28%60e431755b2%60%29%3A%2037%20with%20the%20%60listIndex%60%20message%2C%20and%20the%20physio%20test%20on%20its%20%60ExclList%60%20assertion%2C%20as%20in%20CI%3B%0A%20%20-%20all%20pass%20with%20this%20change.%0A-%20%2A%2AThe%20tests%20of%20the%20other%20touched%20files%2A%2A%20pass%3A%20%60testListBiGGModels%60%2C%20%60testLoadBiGGModel%60%2C%20%60testChangeGeneAssociation%60%2C%20%60testCheckModelPropertiesSkip%60.%0A-%20%2A%2ACoverage%2A%2A%3A%0A%20%20-%20%60findRxnIDs%60%3A%2037%20of%2037%20lines%3B%0A%20%20-%20%60physiologicalConstraintsHMDBbased%60%3A%20411%20of%20430%20statements%2C%20the%20same%2019%20dead%20or%20unreachable%20statements%20as%20before%20the%20merge.%0A-%20%2A%2ATo%20check%20on%20this%20PR%27s%20CI%20report%2A%2A%3A%20no%20failure%20from%20the%20dropped%20code%20remains.%0A%0A%23%23%20Not%20fixed%20here%20%283%20failures%2C%20not%20from%20the%20merge%29%0A%0A-%20%2A%2A%60testGreedyExtremeRayBasis%60%20and%20%60testGreedyExtremeRayBasisResume%60%2A%2A%3A%0A%20%20-%20they%20compare%20gurobi%20output%20bit%20for%20bit%20with%20references%20recorded%20on%20another%20machine%3B%0A%20%20-%20the%20merge%20brought%20nothing%20into%20this%20function%20or%20its%20tests%2C%20so%20a%20solver%20or%20machine%20difference%20on%20the%20CI%20runner%20is%20the%20likely%20cause.%0A-%20%2A%2A%60testCheckThermodynamicConsistency%60%2A%2A%20%28%22Incorrect%20size%28model.sense%29%22%29%20has%20failed%20on%20every%20CI%20run%20since%202026-11-25%2C%20before%20these%20merges.%0A%0ADetails%3A%20%60specs%2F20261210-163718-restore-merge-drops%2F%60%20%28%60review.md%60%2C%20and%20%60verification%2Fmerge-audit.txt%60%20for%20the%20audit%20of%20all%20seven%20conflicted%20files%29.%0A%0A%F0%9F%A4%96%20Generated%20with%20%5BClaude%20Code%5D%28https%3A%2F%2Fclaude.com%2Fclaude-code%29%0A)

**What it restores** (an audit of all seven conflicted files of Ronan's merge `8ff6ab99f`):
- **`findRxnIDs.m`**: the reviewed #2733 version, byte for byte. This clears 37 failures.
- **`physiologicalConstraintsHMDBbased.m`**: the 7-line `ExclList` block of #2737. This clears 1 failure. The file is now exactly the opencobra version plus Ronan's own changes.
- **`listBiGGModels.m`, `changeGeneAssociation.m`**: Ronan's function terminators, which the merge lost. MATLAB doesn't need them, but RunMat does.
- **`test/known-defects.md`**: regenerated (906 → 1037 entries), because it had been merged by hand. The generator needed a "None found." defects section in three test headers.
- **`removeRxns.m`, `loadBiGGModel.m`**: these conflicted too, but kept both sides, so they are untouched.

**Verified** (R2025a, gurobi):
- **Test-first:** the 38 tests fail on `develop` exactly as in CI.
- **After the fix:** all 38 pass, and the 4 tests of the other touched files pass.
- **Coverage:** `findRxnIDs` 37 of 37 lines; physio 411 of 430 statements, the same 19 dead statements as before.
- **checkcode:** no parse errors.
- **Scope:** the diff touches only these 8 files plus the spec folder.

**Not fixed, but named in the PR:**
- the two `greedyExtremeRayBasis` tests: Ronan's bit-for-bit gurobi references, which the merge didn't touch;
- `testCheckThermodynamicConsistency`: failing since 2026-11-25.

**Notes:**
- The prefilled description leaves out the `findRxnIDs` code excerpt to keep the link under GitHub's length limit. The full write-up is in `specs/20261210-163718-restore-merge-drops/pr-note.md`.
- `CLAUDE.md` and `.specify/feature.json` changed locally (the Spec Kit pointers), and I left them uncommitted.
- Your sprint branch is untouched. Switch back with `git checkout 20261208-110251-remove-rxns-mets-fixes` when you continue the batches.

## Diff summary

- `src/analysis/exploration/findRxnIDs.m`: +37 (restored second half, local `warnDuplicates`).
- `src/analysis/wholeBody/PSCMToolbox/setConstraints/physiologicalConstraintsHMDBbased.m`: +8 (the `ExclList` block).
- `src/base/io/BiGG/listBiGGModels.m`: +1; `src/reconstruction/refinement/changeGeneAssociation.m`: +2 (terminators).
- `test/verifiedTests/base/testIO/testListBiGGModels.m`, `testLoadBiGGModel.m`,
  `test/verifiedTests/reconstruction/testCheckModelProperties/testCheckModelPropertiesSkip.m`: +3 each (defects section).
- `test/known-defects.md`: regenerated.
- This feature directory: spec, plan, research, quickstart, tasks, review, PR note, checklist, verification.

## Tests

- `verification/test-first.txt`: 38 of 38 fail on `e431755b2` (37 listIndex, 1 ExclList).
- `verification/test-final.txt`: 38 of 38 pass; 4 of 4 tests of the other touched files pass.
- `verification/coverage.jsonl`: findRxnIDs 37/37. `verification/physio-coverage-profiler.txt`: 411/430, the 19 documented dead statements.
- `verification/checkcode.txt`, `verification/registry.txt` (`--check` exit 0), `verification/merge-audit.txt`, `verification/diff-scope.txt`.

## Unresolved issues

- The two greedyExtremeRayBasis tests and testCheckThermodynamicConsistency fail on CI for reasons outside this merge; reported in the PR.
- SC-002 (no failure from the dropped code in this PR's CI report) can be checked only after the PR is opened.
