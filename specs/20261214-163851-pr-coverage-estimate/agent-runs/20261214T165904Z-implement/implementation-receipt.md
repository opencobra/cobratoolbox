# Implementation receipt: coverage summary on pull requests

- **Date**: 2026-12-14
- **Command**: maintainer, 2026-12-14: "Yes write the spec that way, make sure it works. I dont want
  an error on the CI.", then "do all the developments needed using speckit" (specify, plan, tasks,
  implement; tasks T001 to T021)
- **Branch**: `20261214-163851-pr-coverage-estimate`, from `upstream/develop` at `25990cea6`
- **Files**: `.github/scripts/coverage_summary.py`, `.github/scripts/test_coverage_summary.py`,
  `.github/scripts/README.md`, `.github/workflows/testAllCI_step1.yml`,
  `.github/workflows/testAllCI_step2.yml`, `codecov.yml`, and this feature's folder.
- **Verification**: `verification/unittest.txt` (81 tests of the scripts pass, 49 of them new),
  `verification/local-run.txt` and `verification/comment-*.md` (real data; totals equal Codecov's;
  independent recomputation equal), `verification/hand-case.md`, `verification/lint.txt`
  (Codecov's validator: valid; YAML and step properties checked).
- **Not done**: T022 (staging, commit, push: when the maintainer asks). User Story 5 beyond T017.
- **Not verified here**: any CI run; a `coverage.json` of the CI image; the workflow linter.
