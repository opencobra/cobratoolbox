# Review: coverage summary on pull requests, with an estimated project coverage

**Date**: 2026-12-14. **Base**: `upstream/develop` at `25990cea6`.

## What changed

- `.github/scripts/coverage_summary.py` (new, standard library only) and
  `.github/scripts/test_coverage_summary.py` (new, 49 tests).
- `.github/workflows/testAllCI_step1.yml`: `actions: read` added to the permissions; four steps
  appended (snapshot, two uploads, job summary). No existing line changed.
- `.github/workflows/testAllCI_step2.yml`: one job appended (`coverage-summary`). No existing line
  changed.
- `codecov.yml`: the comment's layout condensed and the project figure hidden; `coverage.status`
  (the patch gate) unchanged.
- `.github/scripts/README.md`: section "Coverage summary".
- No MATLAB file changes.

## Requirements

| Requirement | Where | Check |
|---|---|---|
| FR-001, FR-006, FR-007 one bounded comment, updated in place | `render`, `post_comment` | `Text`, `test_13` |
| FR-002 patch coverage first | `compute`, `render` | `LineRules`, `Text` |
| FR-003 to FR-005 measured or estimated, baseline named, breakdown | `render` | `Text` |
| FR-008 Codecov comment reduced, gate unchanged | `codecov.yml` | Codecov's validator: valid |
| FR-009 to FR-011 baseline per branch, from accepted code, no secret, not in history | `baseline_branch`, `fetch_baseline`, step 1 | `test_which_runs_are_a_baseline`, `test_11`, `test_11b` |
| FR-012, FR-013 the line rules, reproducible | `compute`, `match_lines`, `pair_renamed` | `LineRules` (one test per rule), `hand-case.md`, `crosscheck.py` |
| FR-014 same definition as the coverage data | `own_totals` | totals equal Codecov's for three real commits |
| FR-015 to FR-017 nothing can fail CI | `main` returns 0; `continue-on-error` and time limits | `GitHubAndFailures` (16 tests), `lint.txt`, shell blocks run with `bash -e` |
| FR-018 no code of the pull request where comments are written; input as data | step 2 checks out the default branch only; `check_snapshot`, `safe_name`, `post_comment` | `test_05`, `test_14`, `test_long_lists_are_cut_and_names_are_data` |
| FR-019 main repository only | step 1's job condition (existing); the new job's `if` | read |
| FR-020 to FR-023 per-test record | **not built** (see below); FR-022's fall-back is in place | `test_notes_on_age_test_mode_and_per_test_record` |
| FR-024 automated tests without MATLAB or network | `test_coverage_summary.py` | `unittest.txt` |
| FR-025 real data, one case by hand | `local-run.txt`, `hand-case.md` | see Verification |
| FR-026 linter and validator | `lint.txt` | validator run; **workflow linter not run** |
| FR-027 documentation | `README.md` | read |

## Verification

- **Unit tests**: 49 for this script, 81 with the other scripts' tests, all pass
  (`verification/unittest.txt`). The tests replace GitHub by a stub and point the API address at a
  closed local port; one test runs the real HTTP code against a local server (redirect followed
  without the token).
- **Real data** (`verification/local-run.txt`): per-line coverage of three `develop` commits from
  Codecov's public API, on the trees of those commits.
  - The snapshots' totals equal Codecov's exactly for all three (SC-004, locally).
  - For the commit where Codecov showed 38.69 % → 32.96 % after a run of selected tests, the
    estimate is 38.66 % → 38.75 %.
  - The estimate equals an independent recomputation that takes its line mapping from
    `git diff -U0`: 54,909 of 141,711 lines.
- **Rendered comments**: `verification/comment-estimated.md` (26 lines), `comment-measured.md`
  (36 lines, with both gains and losses), `comment-no-baseline.md` (8 lines).
- **Workflow steps**: their shell blocks were extracted from the YAML and run with `bash -e`,
  including a live read of GitHub's public API and the cases "no script", "no artifacts", "no
  baseline"; every one ends with status 0.
- `codecov.yml`: "Valid!" from Codecov's validator. `known_defects.py --check`: up to date.

## Not verified, and limits

- **No CI run yet.** The first live run is this feature's own pull request. It changes
  `.github/**`, so it runs the whole suite: it checks the snapshot on the CI image and the job
  summary of the measured path. The estimated path is first live on a later pull request.
- **A real `coverage.json` of the CI image was not read** (the artifact needs a token). The reader
  follows MOcov's public source, and the data used here came from Codecov, which received that
  file's XML twin; the names (`src/...`) and line numbers agreed with the trees.
- **The comment is not live until `master` has the workflow** (research R2). Until then the summary
  is in the job summary of each run.
- **No baseline exists yet.** Until a manual full run of `develop` (or the next release pull
  request) stores one, summaries give the patch coverage and say that the project figure is not
  available. No `push` trigger was added (research R5: the maintainer's choice).
- **The workflow linter was not run** (not permitted in this session); the YAML was parsed and the
  step properties checked by a script instead (`verification/lint.txt`).
- **User Story 5 is not built** (spec: P2, a second pull request; FR-023 requires its cost to be
  measured on a full run first). T017 covers only that a baseline with a per-test record does not
  break this version.
- **SC-002**: a measured run with both gains and losses is 36 lines, above the guide of 25.
- **SC-007** (twenty runs without a failure caused by the summary) can only be observed after the
  merge.
- Line coverage of the Python script by its tests was not measured.

## Decisions taken in the plan

- Snapshots with line hashes instead of `git diff` against the baseline's commit (R3).
- "Before" is the baseline carried forward to the target branch, so the difference is the pull
  request's effect (R4).
- Baselines only from accepted code (R5).
- Job summary in step 1 as well as the comment in step 2 (R2).
