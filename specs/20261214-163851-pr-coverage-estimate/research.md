# Research: coverage summary on pull requests

## R1: what the CI's coverage tool writes

- `test/testAll.m` calls `mocov('-cover', 'src', '-profile_info', '-cover_json_file',
  'coverage.json', '-cover_xml_file', 'coverage.xml', ...)`. Step 1 uploads both, with the HTML
  report, as the artifact `coverage`.
- MOcov's writers (read from its public source; the CI image holds a patched copy that this machine
  cannot read):
  - `coverage.json`: `{"source_files": [{"name": <path relative to the git root>, "source_digest":
    ..., "coverage": [null | count, one entry per line]}]}`; `null` marks a line that is not
    executable.
  - `coverage.xml` (Cobertura): one `<class filename=...>` per file with `<line number= hits=>` for
    the executable lines only.
- **Decision**: read `coverage.json` first, `coverage.xml` when the JSON is missing or unreadable.
  Resolve each name against the tracked files: exact path, else the unique tracked file the name
  ends with, else the entry is dropped and counted in a note. A coverage array longer or shorter
  than the file is cut or padded with "not executable", and counted in a note.
- **Not verified**: a real `coverage.json` of the CI image (artifact downloads need a token this
  machine does not have). The reader is therefore tolerant, tested on both formats as MOcov's
  source writes them, and on damaged input. The feature's own pull request is the first live read.

## R2: where the summary is computed, and when the comment can appear

- Step 1 (`testAllCI_step1.yml`) runs the pull request's code on the self-hosted runner with a
  read-only token. Step 2 (`testAllCI_step2.yml`, `workflow_run`) runs on a hosted runner with
  `pull-requests: write`, and GitHub always takes its workflow file from the **default branch**,
  which is `master`.
- **Consequence**: a change of step 2 merged into `develop` does nothing until `develop` is merged
  into `master`. The comment (FR-001) therefore goes live with the next release merge.
- **Decision**: the summary is also written to the run's **job summary** in step 1, which needs no
  permission and works from `develop` at once. Step 1 produces the data (a snapshot); the
  arithmetic and the text are produced by the same script in both places. In step 2 the script is
  taken from the default branch, never from the pull request (FR-018).
- **Alternatives**: comment from step 1 (the token of a fork's pull request cannot write);
  `pull_request_target` (runs with write permission next to untrusted code: rejected).

## R3: carrying the baseline forward without the baseline's commit

- Carrying results through `git diff <baseline commit> <pull request>` needs the baseline commit
  in the checkout. A baseline taken from a pull request's merge commit can disappear.
- **Decision**: every snapshot stores, per measured file, a short hash of each line next to its
  coverage mark. Two snapshots are then compared line by line with the standard library's sequence
  matcher, with no git and no network: unchanged lines are the matched ones. Renamed or moved files
  are paired by identical content first, then by similarity (at least 60 % of the lines, same base
  name preferred), within a bounded number of comparisons.
- Size: 1,679 files and 328,498 lines under `src/` today; about 4 MB of JSON, 1.5 MB compressed.
- **Alternatives**: git diff against the baseline commit (fails when the commit is gone, and needs
  a full clone where the comment is written); Codecov carry-forward flags (per flag, not per test,
  and cannot label an estimate).

## R4: the effect of this pull request, separate from the age of the baseline

- "Baseline figure → figure after the merge" mixes this pull request with everything merged since
  the baseline. Lines added by other merges count as untested until a full run.
- **Decision**: the snapshot of a pull request also stores the line hashes of the base version of
  each file it changes (`git show <merge base>:<path>`, renames from `git diff -M`). The summary
  estimates two states from the same baseline: the target branch as it is (before) and the merged
  result (after, with the run's data). Their difference is this pull request's effect. The
  baseline's own measured figure is shown beside its commit and date.
- Patch coverage uses the same data: the changed lines are the lines of the merged files that do
  not match the base version.

## R5: which runs are a baseline

- Step 1 has no `push` trigger. It runs the whole suite for manual runs (`workflow_dispatch`), for
  pull requests to `master`, for the `ci-full` label and for changes of shared code.
- A baseline must come from code that is already accepted, or a pull request could raise the
  figures of later ones.
- **Decision**: a run stores a baseline when it executed the whole suite with coverage and is
  (a) a manual or scheduled or push run on `develop` or `master`, or (b) a pull request to `master`
  whose head is in the main repository (the release merge of `develop`). The reader accepts only
  baselines whose run did not come from a fork. Baselines are run artifacts named per branch
  (`coverage-baseline-develop`, `coverage-baseline-master`), kept for the repository's retention
  (90 days by default).
- **Not added**: a `push` trigger on `develop` (a 5.5 h run of the only runner after every merge).
  It is the maintainer's choice; one line in the workflow enables it. Until then the baseline is
  refreshed by a manual run of the workflow on `develop`, or by each release pull request.
- Test mode: pull requests to `develop` and manual runs use the fast mode, pull requests to
  `master` the complete mode. The snapshot records the mode and the summary notes when the baseline
  and the run differ.

## R6: never failing CI

- Every new step has `continue-on-error: true` and `timeout-minutes`; every command of the script
  ends with status 0 and prints the reason when it cannot do its work. In step 2 the summary is a
  separate job with `continue-on-error`, so it cannot change the test report's job.
- The artifact names used by the existing steps are not changed. The upload of the snapshot is a
  new step, placed after the existing uploads.
- Reads from GitHub have a time limit and a size limit. The download follows the redirect without
  the token.
- What step 2 reads from the run is data from untrusted code: types and sizes are checked, file
  names are stripped of control and markup characters and cut, the pull request number must be
  digits and its head commit must be the run's head commit, and the comment is bounded in length.

## R7: Codecov's comment

- `codecov.yml` sets `comment.layout: "header, diff, flags, components, files, footer"`.
- **Decision**: `layout: "condensed_header, condensed_files, condensed_footer"` and
  `hide_project_coverage: true`; the `coverage.status` section is not changed (FR-008). The file is
  sent to Codecov's validator before the pull request.

## R8: the per-test record (User Story 5)

- Coverage is taken once, from the profiler, after the whole suite. A per-test record needs the
  profiler's data read after each test file, inside the suite runner, on the CI image.
- **Decision**: deferred to a second pull request (spec: P2, FR-023). The snapshot format has a
  version and an optional `tests` section, and the summary already falls back to the line rules
  when it is absent (FR-022), so the second step changes no format. Its first task is the cost
  measurement on a full run.
