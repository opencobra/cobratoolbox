# Tasks: coverage summary on pull requests, with an estimated project coverage

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md).
`S` = `.github/scripts`, `V` = `specs/20261214-163851-pr-coverage-estimate/verification`.
Tests are written with the code they check (FR-024).

## Phase 1: Setup

- [X] T001 Create `V/`; record the facts of research R1, R2 and R5 that were read from the
  repository (triggers, artifact names, default branch) in `V/facts.txt`.

## Phase 2: Foundational (the data all stories use)

- [X] T002 In `S/coverage_summary.py`: reading coverage data (`coverage.json`, then
  `coverage.xml`), resolving names against the tracked files, line hashes, the `snapshot` command
  with the base versions of changed files and the baseline eligibility output (plan D1, R5).
- [X] T003 In `S/test_coverage_summary.py`: tests of T002: both formats, a damaged file, a missing
  file, unknown names, arrays of another length, a tree without git, the eligibility rules.

## Phase 3: User Story 1 - patch coverage and one comment (P1)

- [X] T004 [US1] In `S/coverage_summary.py`: line matching, patch coverage, the Markdown with its
  marker, the bounded list of files, escaping of names (plan D2; FR-001, FR-002, FR-006, FR-007).
- [X] T005 [US1] Tests: a tested and an untested changed file; no executable change; a long list
  cut; names with markup characters.
- [X] T006 [US1] In `codecov.yml`: the condensed layout without project coverage (R7); the
  `coverage.status` section unchanged.

## Phase 4: User Story 2 - measured project coverage and the baseline (P1)

- [X] T007 [US2] In `S/coverage_summary.py`: the measured figures, before from the baseline, the
  text with the baseline's commit, date and own figure; no baseline (FR-003, FR-004, FR-014).
- [X] T008 [US2] Tests: measured with and without a baseline; the totals equal the sums of the
  coverage data.

## Phase 5: User Story 3 - estimated project coverage (P1)

- [X] T009 [US3] In `S/coverage_summary.py`: the estimate (unchanged, added or modified, removed,
  renamed or moved, new, deleted), before and after, the breakdown, the largest gains, the sentence
  on the measured figure, the notes on test mode and age (FR-005, FR-012, FR-013).
- [X] T010 [US3] Tests: one per rule with hand-worked figures; a stale baseline (lines added by
  other merges); a pull request that only adds tests is not below the baseline (SC-005);
  reproducibility.
- [X] T011 [US3] Write `V/hand-case.md`: a small case worked by hand, with the script's figures
  beside it (SC-003).

## Phase 6: User Story 4 - never failing CI (P1)

- [X] T012 [US4] In `S/coverage_summary.py`: `fetch-baseline`, `fetch-artifact`, `comment` (plan
  D3), every command ending with status 0, limits on time and size, validation of what is read
  from the run (R6).
- [X] T013 [US4] Tests: at least ten provoked failures, each ending with status 0 and a reason in
  the text (SC-006): no baseline, damaged baseline, baseline of another format version, no
  coverage data, no snapshot, a wrong pull request number, a head commit that does not match, a
  network error, an oversized download, an exception inside the summary. The network is replaced
  by a stub.
- [X] T014 [US4] In `.github/workflows/testAllCI_step1.yml`: `actions: read`; the three best-effort
  steps after the existing uploads (plan D4).
- [X] T015 [US4] In `.github/workflows/testAllCI_step2.yml`: the job `coverage-summary` (plan D4).
- [X] T016 [US4] Check both workflow files: YAML parse, a workflow linter if obtainable, every new
  step has `continue-on-error` and a time limit, no existing step or artifact name changed
  (`git diff`). Send `codecov.yml` to Codecov's validator. Write `V/lint.txt`.

## Phase 7: User Story 5 - the per-test record (P2, not built in this pull request)

- [X] T017 [US5] In `S/coverage_summary.py` and its tests: the snapshot's optional `tests` section
  is accepted and ignored with a note, so that a later baseline with it does not break this
  version (FR-022). The collection, the selection of affected tests and the cost measurement
  (FR-020, FR-021, FR-023) are left to the second pull request, as the spec allows; recorded in
  `review.md`.

## Phase 8: Polish

- [X] T018 Run on this repository: a snapshot of the real tree with coverage data in MOcov's
  format, a baseline and a real change; render the comment for a measured and an estimated run and
  for a missing baseline. Write `V/local-run.txt` and `V/comment-*.md` (FR-025).
- [X] T019 `.github/scripts/README.md`: the summary, its two labels, the baseline and how to
  refresh it, the limits, how to get the measured figure, when the comment goes live (FR-027).
- [X] T020 Run all tests under `S/`; `python3 .github/scripts/known_defects.py --check`. Write
  `V/unittest.txt`.
- [X] T021 `review.md`, `pr-note.md`, receipt in `agent-runs/<UTC>-implement/`. Mark the tasks.
- [X] T022 Stage only the files of the plan's structure (not `CLAUDE.md`, `.specify/feature.json`,
  the submodule pointers, other features' folders); privacy scan. Commit and push only when the
  maintainer asks.

## Dependencies

T002 → T004 → T007 → T009 (one file, in this order); T012 after T009; T014 and T015 after T012;
T018 after T015. Tests follow their code. No parallel work: the script is one file.
