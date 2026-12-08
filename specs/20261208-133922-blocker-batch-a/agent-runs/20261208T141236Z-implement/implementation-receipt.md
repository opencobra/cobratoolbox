# Implementation receipt — 20261208-133922-blocker-batch-a

## Prompt

Maintainer, 2026-12-08:

- "great commit it and next move to the next defect but keep it on the same branch. I have a bout
  10 days to take care of these defects and I have to fix about 20 defects per day so that we are on
  the schedule"
- Decisions: `issueConfirmationWarning`: "change the help and make it consistent with the code and
  mention that it only does that on jenkins CI machine"; `calcdGHT`: "Enable for 1-3 species".
- "but we did not talk about the other functions defect. do I also have to confirm them as well or
  are the fixes just too obvious?" (answered; five choices flagged), then `/speckit-implement`.

## Final response

All 20 recorded defects are resolved: 19 fixed in code, and 1 by a help correction. The 13 tests
pass on the fixed code and fail on the base code at their new assertions, except
`testIssueConfirmationWarning`, whose fix is help-only. Coverage is complete apart from documented
dead code. The callers' tests: 138 passed, 4 skipped, 0 failed. The registry goes 913 -> 906: 18
entries are removed, and 11 new defects found while covering are recorded. Nothing is committed
until the maintainer's go-ahead.

## Diff summary

- 13 functions under `src/`, each with exact help and a dated NOTE (see review.md for each change).
- 13 tests: 12 rewritten from their quarantined shells; one taken from #2730 and completed
  (`testMinCardinalityConservationRelaxationVector.m`).
- `test/known-defects.md`: regenerated.
- This feature directory: spec, plan, research, tasks, review, PR note, checklist, and
  verification (test-first, coverage, callers; the per-function records of the five delegated
  functions).

## Work split

The five largest functions (`calcdGHT`, `SteadyComSubroutines`, `relaxFBA_cappedL1`,
`physiologicalConstraintsHMDBbased`, `convertToIrreversible`) were delegated to one subagent each,
with the same rules: test-first, full coverage, new defects recorded and not fixed, and only the
two files of that function edited. The lead wrote the other eight, re-measured the coverage of all
13 in one run, regenerated the registry, and ran the callers' tests.

Changes by the lead to delegated work:
- removed from `testCalcdGHT` a check against a literature constant that could not be confirmed;
- set a numeric LINES field in a new `readGeneRules` record, which the registry parser requires.

## Tests

- **Test-first**: `verification/test-first.txt` and `verification/<function>/test-first.txt`.
- **Coverage**: `verification/coverage.jsonl`. For `physiologicalConstraintsHMDBbased`, MATLAB's
  coverage tool reports no executable lines, so its profiler measurement is in
  `verification/physiologicalConstraintsHMDBbased/`.
- **Callers**: `verification/callers.txt`, `verification/classification.txt`.

## Unresolved issues

- **calcdGHT**: ADP, ATP and similar reactants overflow to NaN, with a warning. A
  mole-fraction-weighted form would avoid this, and needs a maintainer decision.
- **11 new defects** are recorded for later batches.
- **#2730 conflict** on `testMinCardinalityConservationRelaxationVector.m`: keep this branch's file.
