# Quickstart: validating this feature

Run MATLAB through `~/.local/bin/matlab-safe` (memory cap), on the feature branch.

1. **Defects on the base code**: `verification/baselineCheck.m` prints the eight behaviours of the
   spec's Background. Run on this branch before the fix, it shows them; after the fix, the expected
   values of the spec's acceptance scenarios.
2. **Tests**:
   ```
   initCobraToolbox(false);
   cd test/verifiedTests/reconstruction/testRefinement
   testRemoveRxns; testRemoveMetabolites
   ```
   Both pass after the fix. Before it, they stop at their first new assertion
   (`verification/test-first.txt`).
3. **Coverage**: `specs/20261113-142115-test-backfill-tiers/tools/run_coverage.sh
   verification/coverage-list.txt verification/coverage.jsonl` reports 100% for both functions, or
   only documented exemptions.
4. **Downstream comparison**: `MATLAB_SAFE=~/.local/bin/matlab-safe
   verification/run_compare_suite.sh` builds the shim from the base commit and the working tree,
   then runs the suite list in two sessions. `python3 verification/summarize_compare.py` then writes
   `verification/compare-summary.md`. Expected: every call is recorded; every `same = false` call is
   explained by one of the fixes.
5. **Registry**: `python3 .github/scripts/known_defects.py` regenerates `test/known-defects.md`
   without the eight entries.
