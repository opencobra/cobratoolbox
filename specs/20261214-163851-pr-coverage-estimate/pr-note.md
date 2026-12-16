# Pull request text

**Title**: Coverage summary on pull requests: patch coverage, and a measured or estimated project coverage

## Summary

CI runs only the tests relevant to each pull request, so the project coverage Codecov shows for a
pull request usually drops, whatever the pull request does. This adds a short coverage summary that
answers two questions: are the changed lines tested, and does the project's coverage go up or down.
When the run executes the whole suite the project figure is measured; otherwise it is an estimate
that carries the latest full run forward line by line, and says so. Nothing here can fail a CI run.

## What a reviewer sees

```
### Coverage summary

Commit `ffdc57f`, selected tests.

**Changed lines tested: 100.0%** (98 of 98 executable lines added or modified in `src/`).

**Project coverage (estimated): 38.66% → 38.75% (+0.09 points)**

- existing lines newly covered by this run: 63
- executable lines added: 98, of which tested: 98
- executable lines removed: 32, of which were covered: 14

Largest gains in covered lines:
- `src/reconstruction/refinement/addMultipleReactions.m`: +48
- ...

Baseline: the latest full run of `develop`, commit `7725dea` (2026-12-01), which measured 38.70%. ...

This run executed selected tests only, so the project figure is an **estimate** ... For the measured
figure, run the whole suite: add the `ci-full` label to the pull request, or open a pull request to
`master`.
```

That example is real data: for the same commit Codecov showed a drop from 38.69 % to 32.96 %.

## How the estimate works

- A line that did not change keeps the result of the latest full run, at its new position, and
  counts as covered if that run or this run covered it.
- An added or modified line counts only from this run.
- Removed lines and deleted files leave both counts. A renamed or moved file keeps its results.
- "Before" is the latest full run carried forward to the target branch as it is now, so the
  difference is the effect of this pull request.

## What changes

- `.github/scripts/coverage_summary.py` and its 49 unit tests (standard library only).
- `testAllCI_step1.yml`: four steps appended after the existing ones (snapshot, its upload, the
  baseline upload for full runs of accepted code, the job summary); `actions: read` added.
- `testAllCI_step2.yml`: one separate job appended that writes the comment.
- `codecov.yml`: Codecov's comment shows patch coverage only; the patch gate is unchanged.
- `.github/scripts/README.md`: section "Coverage summary".

## It cannot fail CI

- Every new step has `continue-on-error` and a time limit; the comment job has both at job level.
- The script always ends with status 0. A missing, expired or damaged baseline, missing coverage
  data or any error gives a line that says what is unavailable and why.
- No existing step or artifact name changes (the diff of the workflows only adds lines).
- The comment job never runs code of the pull request: it takes the script from the default branch
  and reads the run's snapshot as data.

## Good to know

- **The comment appears once this is on `master`**, because GitHub takes `workflow_run` workflows
  from the default branch. Until then the summary is in the job summary of each CI run.
- **A baseline is needed for the project figure.** Run the workflow once by hand on `develop`
  (Actions, "Run workflow"); the release pull request to `master` also stores one. Without it the
  summary still gives the patch coverage.
- **The estimate can be too high** when a test that did not run was removed or weakened. A per-test
  record that closes this is specified (User Story 5) and left for a second pull request, because
  its cost on the full run has to be measured first.

## Tests

- 49 unit tests for the script, no MATLAB and no network: every line rule with hand-worked figures,
  both coverage formats, and 16 provoked failures.
- On real data (per-line coverage of three `develop` commits from Codecov's API): the totals equal
  Codecov's exactly, and the estimate equals an independent recomputation from `git diff`.
- The shell blocks of the new steps were run locally with `bash -e`; `codecov.yml` passes Codecov's
  validator.
- Not run: a workflow linter. This pull request changes `.github/**`, so its own CI run executes
  the whole suite and is the first live run of the summary.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
