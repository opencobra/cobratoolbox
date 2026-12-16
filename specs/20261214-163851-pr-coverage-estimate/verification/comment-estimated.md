<!-- cobra-coverage-summary -->
### Coverage summary

Commit `ffdc57f`, selected tests.

**Changed lines tested: 100.0%** (98 of 98 executable lines added or modified in `src/`).

**Project coverage (estimated): 38.66% → 38.75% (+0.09 points)**

- existing lines newly covered by this run: 63
- executable lines added: 98, of which tested: 98
- executable lines removed: 32, of which were covered: 14

Largest gains in covered lines:
- `src/reconstruction/refinement/addMultipleReactions.m`: +48
- `src/analysis/exploration/findRxnIDs.m`: +26
- `src/reconstruction/refinement/addReaction.m`: +26
- `src/reconstruction/refinement/removeRxns.m`: +16
- `src/analysis/FBA/changeRxnBounds.m`: +11
- and 5 more files

Baseline: the latest full run of `develop`, commit `7725dea` (2026-12-01), which measured 38.70%. "Before" is that run carried forward to the target branch as it is now.

This run executed selected tests only, so the project figure is an **estimate**: lines that did not change keep the baseline's result. It can be too high when a test that did not run was removed or weakened. For the measured figure, run the whole suite: add the `ci-full` label to the pull request, or open a pull request to `master`.

Notes: lines of files without coverage data in this run that could not be counted: 1.
