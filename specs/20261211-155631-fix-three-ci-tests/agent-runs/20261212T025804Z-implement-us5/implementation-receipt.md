# Implementation receipt: US5 (a failed fixture reproduction traces the LP that diverged)

- **Date**: 2026-12-12
- **Command**: tasks T022-T026 (maintainer, 2026-12-12: "go with the diagnostic commit to #2739",
  then "push it once the test passes")
- **Branch**: `20261210-163718-restore-merge-drops` (#2739), after `83a6d14cb`
- **Files**: `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`; this feature's
  spec (US5, FR-012 to FR-015, SC-008, SC-009), plan (D5), research (R5), tasks, review, pr-note
  and verification (`traceControls.m`, `test-us5.txt`, `checkcode.txt`, `diff-scope.txt`).
- **Verification**: `verification/test-us5.txt` (the test passes by name; the controls' traces;
  the traced rerun equals the plain run; the objective digests of the 11 LPs of the P search; no LP
  parameter off its default), `verification/checkcode.txt` (no new message),
  `verification/diff-scope.txt` (the one test), `known_defects.py --check` (up to date).
- **Not verified here**: SC-009, the next CI report of #2739.
