# Implementation Plan: coverage summary on pull requests, with an estimated project coverage

**Branch**: `20261214-163851-pr-coverage-estimate` | **Date**: 2026-12-14 | **Spec**: [spec.md](spec.md)
**Base**: `upstream/develop` at `25990cea6`. Own pull request to `opencobra/cobratoolbox:develop`.

## Summary

One Python script, `.github/scripts/coverage_summary.py` (standard library only), with its unit
tests beside it, and best-effort steps in the two CI workflows:

1. **snapshot** (step 1, after the tests): coverage marks and line hashes of every tracked
   `src/**/*.m`, the base version's line hashes of the files the pull request changes, and the run's
   facts (commit, date, branch, event, selection mode, test mode, number of tests).
2. **baseline**: a full run of accepted code uploads its snapshot under a per-branch artifact name.
3. **summarize**: from the run's snapshot and the baseline, the patch coverage, the project coverage
   (measured or estimated, before and after), the breakdown and the notes, as Markdown.
4. **where it shows**: the job summary of step 1 (works from `develop` at once), and one comment per
   pull request, updated in place, written by a separate job of step 2 (live once on `master`).
5. `codecov.yml`: the Codecov comment reduced to patch coverage.

User Story 5 (per-test record) is planned, not built, in this pull request (research R8).

## Technical Context

- **Language**: Python 3 (the runner already runs `select_tests.py`); `unittest`; no package.
- **Inputs**: `coverage.json` / `coverage.xml` of MOcov (R1), `testReport.junit.xml`, git.
- **Storage**: run artifacts (`coverage_snapshot`, `coverage-baseline-<branch>`).
- **Constraints**: FR-015 to FR-019 (R6). No MATLAB code changes.

## Constitution Check

- **I, II, IV, VII, VIII**: no toolbox function, interface or solver code changes.
- **III (testing, CI)**: the script has unit tests for every rule and every failure (FR-024); the
  CI result of a run cannot change (FR-015). The patch-coverage gate is untouched.
- **V / VI**: files listed below only, under this spec, plan and tasks.
- **IX (placement)**: CI tooling in `.github/scripts/`, beside the existing scripts and tests.
- **X (single source)**: the summary's description lives in `.github/scripts/README.md`; the
  workflows' comments point to it.
- **XI (dependencies)**: none added (standard library; the existing actions).
- **Privacy**: nothing but repository paths, commits and figures is written; the staged diff is
  scanned.

Gate: **PASS**.

## Design

### D1: the snapshot (`coverage_summary.py snapshot`)

```json
{"version": 1, "commit": "...", "date": "ISO", "branch": "develop", "event": "pull_request",
 "mode": "full|selective", "test_mode": "fast|full", "tests": 42, "coverage_source": "json|xml|none",
 "files": {"src/a.m": {"h": ["1f3a9c2b", ...], "c": "-01-1..."}},
 "base": {"commit": "...", "changed": {"src/a.m": {"from": "src/old.m" | null, "h": [...] | null}},
          "deleted": {"src/gone.m": {"h": [...]}}},
 "notes": ["..."]}
```

- `h`: first 8 hex digits of SHA-1 of the line without trailing white space. `c`: one character per
  line, `-` not executable, `0` executable and not run, `1` run; `null` when the file has no
  coverage entry.
- Written as `coverage_snapshot.json.gz`. Prints `baseline_branch=<name or empty>` for the workflow
  (R5).

### D2: the summary (`coverage_summary.py summarize`)

- `match(old, new)`: for each new line, the old line it equals, from
  `difflib.SequenceMatcher(None, old, new, autojunk=False)`; identical files short-cut.
- **After** (the merged result): a line is executable by the run's mark; it is covered when the run
  covered it, or (estimate only) when it matches a baseline line that was covered.
- **Before** (the target branch): the same tree with the changed files in their base version;
  credit from the baseline only. A base line is executable by the run's mark of the merged line it
  matches, else by the baseline's mark, else it is not counted (noted).
- **Measured** (whole suite): after = the run's own marks. Before as above.
- **Patch**: lines of changed files that do not match the base version, executable by the run.
- **Breakdown**: newly covered (existed before, not covered before, covered by the run); added
  executable lines and how many the run covered; removed executable lines and how many were
  covered before; per-file gains.
- Renames since the baseline: R3. Files without a coverage entry: baseline marks for matched lines,
  the rest not counted, noted.
- Output: Markdown starting with the marker `<!-- cobra-coverage-summary -->`, and a JSON file with
  the figures (used by the tests).

### D3: reading and writing GitHub (`fetch-baseline`, `fetch-artifact`, `comment`)

- `urllib` with a time limit; artifact lists by name; newest unexpired artifact whose run is not
  from a fork; ZIP read in memory with a size limit; redirect followed without the token.
- `comment`: checks the pull request number and head commit (R6), finds the comment by the marker,
  updates it or creates it.

### D4: the workflows

- `testAllCI_step1.yml`: `actions: read` added to the permissions (to read the baseline); after the
  existing uploads, three steps with `if: always()`, `continue-on-error: true`, `timeout-minutes`:
  snapshot; upload `coverage_snapshot` (and the baseline name when eligible); summary to
  `$GITHUB_STEP_SUMMARY`.
- `testAllCI_step2.yml`: a second job `coverage-summary` (`continue-on-error: true`,
  `timeout-minutes: 10`, main repository only, pull-request runs only): checkout of the default
  branch's scripts, `fetch-artifact`, `fetch-baseline`, `summarize`, `comment`.
- The existing steps and artifact names are not changed.

### D5: `codecov.yml` (R7) and `.github/scripts/README.md` (FR-027)

### Verification

1. `python3 -m unittest discover -s .github/scripts -p "test_coverage_summary.py"`: rules, failures,
   formats (`verification/unittest.txt`).
2. A hand-worked case, in the spec folder, compared with the script's figures
   (`verification/hand-case.md`).
3. A run on this repository: a snapshot of the real tree with coverage data in MOcov's format, a
   real change, the rendered comment (`verification/local-run.txt`, `verification/comment-*.md`).
4. Workflow files parsed as YAML and checked with a workflow linter if one can be obtained;
   `codecov.yml` sent to Codecov's validator (`verification/lint.txt`).
5. Existing tests of the scripts still pass; `known_defects.py --check`.
6. Live: the feature's pull request runs the whole suite (SC-004, measured path); the estimated path
   on a later pull request (SC-007).

## Project Structure

```text
.github/scripts/coverage_summary.py, test_coverage_summary.py, README.md
.github/workflows/testAllCI_step1.yml, testAllCI_step2.yml
codecov.yml
specs/20261214-163851-pr-coverage-estimate/ (spec, plan, research, tasks, quickstart, review,
    pr-note, checklists/, verification/, agent-runs/)
```

## Complexity Tracking

None.
