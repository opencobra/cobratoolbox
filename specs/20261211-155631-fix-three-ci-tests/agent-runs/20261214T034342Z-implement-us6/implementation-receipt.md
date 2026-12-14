# Implementation receipt: US6 (no sign left to the library)

- **Date**: 2026-12-14
- **Command**: tasks T027-T031 (maintainer, 2026-12-13: "ok, go on fix it and push it"; then "we
  will wait for my computer to have available memory. Que the tests and everything you need")
- **Branch**: `20261210-163718-restore-merge-drops` (#2739), after `564c32156`
- **Files**: `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`;
  `test/verifiedTests/analysis/testTopology/greedyReproductionReference.mat` (`ecoli.P`),
  `greedyIDopaNeuroCLeftBaseline.mat` (`Zpos`, `status`); comments of
  `testGreedyExtremeRayBasis.m` and `testGreedyExtremeRayBasisResume.m`; this feature's spec (US6,
  FR-016 to FR-019, SC-010), plan (D6), research (R6, and a correction in R5), tasks, review,
  pr-note and verification (`us6/`, `test-us6.txt`, `diff-scope.txt`).
- **Verification**: `verification/test-us6.txt` (the four tests by name before and after the
  regeneration; the regeneration lines; `checkcode`), `verification/us6/README.md` (the experiments
  that reproduce the CI failure), `known_defects.py --check` (up to date).
- **Not verified here**: the next CI run of #2739 (SC-010); line coverage of the change; the tests
  after the comment-only edits made once the run had finished.
