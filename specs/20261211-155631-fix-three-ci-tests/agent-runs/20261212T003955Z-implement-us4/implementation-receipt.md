# Implementation receipt: US4 (failure messages say what differs)

- **Date**: 2026-12-12
- **Command**: `/speckit-implement`, tasks T016-T021 (maintainer, 2026-12-12: "go with option 1")
- **Branch**: `20261210-163718-restore-merge-drops` (#2739), after `3f6e70549`
- **Files**: `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`,
  `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m`; this feature's
  spec, plan, research (R4), tasks, review, pr-note and verification.
- **Verification**: `verification/test-us4.txt` (both tests pass by name; the descriptions of the
  altered copies), `verification/checkcode.txt` (no new message), `verification/diff-scope.txt`
  (the two tests only), `known_defects.py --check` (1037 defects, up to date).
- **Not verified here**: SC-007, the next CI report of #2739.
