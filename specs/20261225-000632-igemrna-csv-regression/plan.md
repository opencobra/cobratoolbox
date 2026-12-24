# Implementation plan

**Scope:** spec.md; local candidate package from 2026-12-24, no production or test edits yet in this clean develop checkout. Use isolated feature branch, not the existing user installation or stale fork develop.

1. Record pristine baseline and original test harness output. Compare base commit and 17 legacy binary Git blob hashes with existing manifest; review source and November 2026 tests.
2. Port three existing candidate source fixes and three tests plus shared regression helper and five CSV fixtures to the feature branch only. Adapt test headers and Tier 1 prepareTest() to constitution; retain all upstream assertions, author attribution and failure cleanup. Confirm helpers are not named test*.m.
3. Test new regression against untouched path code first, then patched code; compare all output against frozen references. Review changes with git diff --check and MATLAB checkcode; compare outputs across run paths with COBRA harness. Verify full fresh MATLAB path and cleanup of generated files.
4. Check official .github/scripts/select_tests.py on planned changed paths, run selected tests in official runTestSuite/testAll, including name conflicts. If missing dependencies or environmental failures occur, report exact limitation, resolve without modifying original install. Full suite only as feasible; upstream CI will run selected/full according to workflow.
5. Verify binary removal manifest, ensure no other usage in repository, remove only validated tracked obsolete fixtures in the feature branch. Retest. Document result and implementation receipt. Review final diff and draft PR to opencobra/cobratoolbox develop from BigDataInSilicoBiologyGroup/cobratoolbox feature branch. Do not push or submit until agreed scope/results reviewed.

No new runtime dependencies; MATLAB spreadsheet I/O, existing COBRA test harness. No solver required for these three deterministic post-processing tests; no new model fixture or algorithm change.
