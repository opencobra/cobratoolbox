# Feature Specification: Coverage summary on pull requests, with an estimated project coverage

**Feature Branch**: `20261214-163851-pr-coverage-estimate`

**Created**: 2026-12-14

**Status**: Draft

**Input**: Maintainer, 2026-12-14: the coverage comment on pull requests is hard to understand.
"The most important metric is that I want to know if merging this code is increasing the code
coverage or not. Or is this PR not providing sufficient test functions." Report the project's
coverage when the pull request measures it; otherwise use the data of the latest full run, say so,
and estimate the effect of the pull request, using the lines it adds and removes and where they are.
Also handle what the line changes alone cannot show. "Make sure it works. I dont want an error on
the CI."

## Background

- CI runs, for most pull requests, only the tests selected as relevant to the changed files. The
  whole suite runs for pull requests to `master`, for manual runs, for pull requests labelled
  `ci-full`, and when shared code or the CI itself changes.
- Coverage measured in a run of selected tests covers only what those tests execute. Compared with
  a full run, the project figure of such a pull request almost always drops, whatever the pull
  request does. The repository's coverage settings already treat it as information only.
- The figure that stays meaningful in every run is the coverage of the lines the pull request
  changes ("patch coverage"). It is already the gate.
- So today a reader of the comment sees a project figure that misleads, several tables, and no
  direct answer to the two questions above.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A reviewer sees whether the pull request is tested enough (Priority: P1)

A reviewer opens a pull request and reads one short coverage comment. Its first lines say what
share of the changed lines the tests execute, and which files hold the untested changed lines.

**Why this priority**: it answers "is this PR providing sufficient tests", it is exact in every kind
of run, and it needs no stored data.

**Independent Test**: on a pull request that changes two files, one tested and one not, the comment
states the share and names the untested file with its number of untested lines.

**Acceptance Scenarios**:

1. **Given** a pull request whose run produced coverage data, **When** CI finishes, **Then** the
   comment starts with the patch coverage: the tested share of the changed executable lines, the two
   counts behind it, and the files with untested changed lines, each with its count.
2. **Given** a pull request that changes no executable line (documentation, data), **When** CI
   finishes, **Then** the comment says so instead of showing a share.
3. **Given** a later push to the same pull request, **When** CI finishes, **Then** the same comment
   is updated; no second coverage comment appears.
4. **Given** the existing third-party coverage comment, **When** this feature is in place, **Then**
   that comment shows patch coverage only, so the two comments cannot contradict each other.

---

### User Story 2 - A pull request that runs the whole suite reports the measured project coverage (Priority: P1)

When the pull request runs every test, the comment gives the measured project coverage and its
change against the latest full run of the target branch.

**Why this priority**: it is the exact answer to "does merging this increase coverage", and it is
the path the feature's own pull request takes.

**Independent Test**: on a full-suite pull request, the comment shows "measured", the figure before
and after, the difference, and the commit and date of the run it is compared with.

**Acceptance Scenarios**:

1. **Given** a full-suite run and a stored baseline, **When** CI finishes, **Then** the comment
   shows the measured project coverage, the baseline's figure, their difference, and the baseline's
   commit and date.
2. **Given** a full-suite run and no stored baseline, **When** CI finishes, **Then** the comment
   shows the measured figure alone and says that there is nothing yet to compare it with.
3. **Given** a full run of `develop` or `master` itself (after a merge, or started by hand),
   **When** it finishes, **Then** its coverage data becomes the new baseline, with its commit and
   date, without any manual step.

---

### User Story 3 - A pull request that runs selected tests reports an estimated project coverage (Priority: P1)

When the pull request runs only selected tests, the comment gives an estimate of the project
coverage after the merge. The estimate carries the baseline forward through the changes between the
baseline's commit and the pull request, line by line, and adds what the pull request's own run
measured. It is labelled as an estimate, names its baseline, and says how to get the measured
figure.

**Why this priority**: most pull requests run selected tests, and this is where today's figure
misleads.

**Independent Test**: for a small set of files with known baseline results and a known change, the
estimate equals the figure worked out by hand.

**Acceptance Scenarios**:

1. **Given** a line that did not change, **When** the estimate is made, **Then** it keeps the
   baseline's result at its new position in the file, and counts as covered if either the baseline
   or the pull request's run covered it.
2. **Given** a line the pull request added or modified, **When** the estimate is made, **Then** only
   the pull request's run decides whether it is covered.
3. **Given** removed lines or a deleted file, **When** the estimate is made, **Then** they leave
   both the covered count and the total.
4. **Given** a renamed or moved file, **When** the estimate is made, **Then** its unchanged lines
   keep the baseline's results under the new name.
5. **Given** a new file, **When** the estimate is made, **Then** only the pull request's run
   decides its lines.
6. **Given** an estimate, **When** the comment is written, **Then** it shows: the word
   "estimated"; before and after with the difference; the number of lines newly covered by this
   run, of lines added and how many of them are tested, and of lines removed and how many of them
   were covered; the files with the largest gains; the baseline's commit and date; how many tests
   ran; and one sentence saying that the measured figure needs the whole suite, with the two ways to
   get it (the `ci-full` label, or a pull request to `master`).

---

### User Story 4 - The coverage summary can never fail CI (Priority: P1)

Whatever goes wrong while the summary is produced, the CI run keeps the result its tests gave it,
the test report is posted as before, and the coverage upload works as before.

**Why this priority**: the maintainer's condition for the feature. A summary that turns a run red
costs more than it gives.

**Independent Test**: each failure listed below is provoked on purpose; in every case the run's
result is unchanged and the comment, when one can be posted, says what is missing and why.

**Acceptance Scenarios**:

1. **Given** no baseline (first run, or expired), an unreadable or damaged baseline, or a baseline
   whose commit is not available, **When** CI finishes, **Then** the comment gives the patch
   coverage and one line saying that the project estimate is unavailable and why.
2. **Given** no coverage data from the run (the tests stopped early, or no test was selected),
   **When** CI finishes, **Then** the comment says that no coverage was measured; nothing fails.
3. **Given** an unexpected error anywhere in the summary, **When** CI finishes, **Then** the run's
   result and the test report comment are as they would be without this feature.
4. **Given** a pull request from a fork, **When** CI finishes, **Then** the summary is produced
   with no more permissions than the test report has today, and without running any code from the
   pull request where comments are written.
5. **Given** a repository other than the main one (a fork running CI), **When** the workflows run,
   **Then** the summary's steps are skipped as the test report's are today.

---

### User Story 5 - The estimate also accounts for what line changes cannot show (Priority: P2)

Two cases escape User Story 3: a pull request that removes or weakens a test which was not selected
to run, and a pull request that changes a function so that it no longer reaches some unchanged
code. In both, unchanged lines keep credit they no longer deserve. To close this, each full run
also records which tests execute which code. A test is then "affected" by a pull request when the
pull request edits or deletes it, or changes anything that test was recorded to execute. Affected
tests are run in the pull request, and an unchanged line keeps its baseline credit only through
tests that are not affected.

**Why this priority**: it turns the estimate from "can be too high" into "exact for code changes",
but it needs the full run to collect more data, at a cost that is not yet known. It is delivered
after the first four stories, possibly as a second pull request.

**Independent Test**: a pull request deletes a test that alone covered some unchanged lines; the
estimate no longer counts those lines as covered.

**Acceptance Scenarios**:

1. **Given** a full run, **When** it finishes, **Then** the stored baseline also holds, for each
   test, what that test executed.
2. **Given** a pull request, **When** tests are selected, **Then** every affected test that still
   exists is among those run.
3. **Given** an unchanged line, **When** the estimate is made, **Then** it is covered if an
   unaffected test covered it in the baseline, or if the pull request's run covered it; credit
   that came only from affected or deleted tests is not kept.
4. **Given** a baseline without the per-test record (older, or the collection failed), **When** the
   estimate is made, **Then** it falls back to User Story 3 and the comment says so.
5. **Given** the cost of collecting the per-test record, **When** it is measured on a full run,
   **Then** the maintainer decides between the per-file and the per-line record before either is
   switched on; the full run must not become longer than the limit the maintainer sets.

---

### Edge Cases

- **A stale baseline**: changes merged since the baseline are part of the difference and are
  handled by the same rules. Their added lines count as untested unless this run executes them,
  which lowers the estimate as the baseline ages. The comment shows the baseline's date; beyond an
  age the maintainer sets, it adds a line recommending a full run.
- **A baseline that is not an ancestor** of the pull request (history rewritten, or another
  branch): the difference is still computed between the two commits; if the baseline's commit
  cannot be found, the estimate is unavailable (User Story 4).
- **A file whose executable lines are counted differently** by the two runs (the coverage tool
  changed): that file is taken from the pull request's run when it has it, otherwise from the
  baseline, and the comment notes that some files could not be compared.
- **Files outside the measured code** (tests, documentation, external code): they are in neither
  figure.
- **Binary or generated files, changed line endings, a file made empty**: no executable lines; they
  change nothing, and must not stop the summary.
- **Very large changes** (a merge of many commits): the summary must finish within its time limit
  or report that it could not.
- **Two runs of the same pull request finishing out of order**: the comment shows which commit it
  describes.
- **The run was cancelled or timed out**: no summary; nothing fails.
- **What remains inexact after User Story 5**, stated in the documentation: inputs that are not
  code (data files, solver versions); a new file that takes the place of another of the same name;
  tests whose path differs from run to run; the age of the baseline.

## Requirements *(mandatory)*

### Functional Requirements

**The comment**

- **FR-001**: Each CI run of a pull request that measured coverage MUST produce one coverage
  comment on the pull request, updated in place by later runs.
- **FR-002**: The comment MUST start with the patch coverage: the share of changed executable lines
  that the run executed, both counts, and the files with untested changed lines and their counts
  (a bounded list, with the number of files left out when it is cut).
- **FR-003**: The comment MUST then give the project coverage, labelled **measured** (the run
  executed the whole suite) or **estimated** (selected tests), never unlabelled.
- **FR-004**: For both labels, the comment MUST give the baseline's figure, the new figure, the
  difference, and the baseline's commit and date.
- **FR-005**: For an estimate, the comment MUST give the breakdown of User Story 3, scenario 6, and
  the sentence on how to obtain the measured figure.
- **FR-006**: The comment MUST name the commit it describes and how many tests ran.
- **FR-007**: The comment MUST be short: the figures above, a bounded list of files, no table of
  every file.
- **FR-008**: The third-party coverage comment MUST be reduced to patch coverage. Its gate on patch
  coverage MUST keep working as today.

**The baseline**

- **FR-009**: Every full run of `develop` or `master` MUST store its coverage results, per file and
  per line, with its commit and date, where runs of later pull requests can read them.
- **FR-010**: A pull request's run MUST use the most recent baseline of its target branch, and fall
  back to the other branch's only when the target has none, saying which it used.
- **FR-011**: Storing or reading the baseline MUST need no secret beyond those CI already has, and
  MUST NOT add content to the repository's history.

**The estimate**

- **FR-012**: The estimate MUST follow the five rules of User Story 3 (unchanged, added or
  modified, removed, renamed or moved, new).
- **FR-013**: The estimate MUST be reproducible: the same baseline, the same two commits and the
  same run data give the same figures.
- **FR-014**: The figures MUST use the same definition of "executable line" and "covered" as the
  coverage data of the runs, so that a full-suite pull request's measured figure agrees with the
  figure the coverage service shows for the same run.

**Never failing CI**

- **FR-015**: No step added by this feature may change the result of a CI run or prevent a merge.
  Every such step MUST be allowed to fail without effect and MUST have a time limit.
- **FR-016**: Each condition of User Story 4 and of the edge cases MUST lead to a comment that says
  what is unavailable and why, or to no comment, never to a failed run.
- **FR-017**: The test report comment, the coverage upload and the patch-coverage gate MUST behave
  as before when the summary fails.
- **FR-018**: The step that writes the comment MUST NOT execute code from the pull request, and
  MUST treat everything it reads from the run (file names, figures) as data: text placed in the
  comment is escaped and bounded in length.
- **FR-019**: The summary MUST NOT run outside the main repository.

**The per-test record (User Story 5)**

- **FR-020**: A full run MUST be able to record, per test, what that test executed, and store it
  with the baseline.
- **FR-021**: With that record, test selection MUST include every affected test, and the estimate
  MUST follow User Story 5, scenario 3.
- **FR-022**: Without that record, the estimate MUST fall back to FR-012 and say so.
- **FR-023**: The per-test record MUST NOT be switched on before its cost on a full run has been
  measured and accepted by the maintainer.

**Verification**

- **FR-024**: The computation MUST be covered by automated tests that run without MATLAB and
  without the network: every rule of FR-012, every failure of FR-016, and the reading of coverage
  data as the CI's coverage tool writes it.
- **FR-025**: Before the pull request, the summary MUST be produced from real coverage data and a
  real change of this repository, and one small case MUST be checked by hand against it.
- **FR-026**: The workflow files MUST be checked by a workflow linter, and the changed coverage
  settings by the coverage service's validator, before the pull request.
- **FR-027**: The documentation of the CI scripts MUST describe the summary, its two labels, the
  baseline, the limits of the estimate and how to get the measured figure.

### Key Entities

- **Baseline**: the coverage results of one full run of `develop` or `master`: for each measured
  file, which lines are executable and which were executed; the commit; the date; the branch; later
  also the per-test record.
- **Run data**: the coverage results of the pull request's run, and whether it ran the whole suite
  or selected tests, and how many.
- **Change**: the difference between the baseline's commit and the pull request as merged: per
  file, the lines kept (with old and new positions), added, removed; files renamed, deleted, new.
- **Summary**: patch coverage, project coverage with its label and breakdown, and the notes; the
  content of the comment.
- **Per-test record**: for each test of a full run, the code it executed (per file, or per line).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: From the comment alone, a reviewer can answer in under a minute: are the changed
  lines tested, and does the project's coverage go up or down, measured or estimated.
- **SC-002**: The comment is at most about 25 lines for an ordinary pull request.
- **SC-003**: On a set of hand-worked cases covering every rule of FR-012, the estimate equals the
  hand-worked figure exactly.
- **SC-004**: On a full-suite pull request, the measured project coverage in the comment is within
  0.1 percentage points of the figure the coverage service reports for the same run.
- **SC-005**: For a pull request that only adds tests and runs selected tests, the estimate is not
  lower than the baseline (today's figure drops).
- **SC-006**: In every provoked failure of User Story 4 and the edge cases (at least ten distinct
  ones in the automated tests), the summary ends without an error status and the comment text
  names the reason.
- **SC-007**: After the feature is merged, no CI run fails, is delayed by more than two minutes, or
  loses its test report because of the summary, over the first twenty pull-request runs.
- **SC-008**: With User Story 5, deleting a test that alone covered unchanged lines lowers the
  estimate by exactly those lines in the automated tests.

## Assumptions

- The summary is produced where the test report is produced today: after the test run, from the
  files that run hands over, in the part of CI that is allowed to write comments.
- The CI's coverage tool keeps writing, for every measured file, its executable lines and how often
  each ran, with file paths relative to the repository. The first planning task confirms this on a
  real file from CI.
- Stored run results are kept long enough for the baseline to survive between full runs. If full
  runs of `develop` are rarer than the retention, the plan must give the baseline a longer-lived
  place (still not the repository's history).
- "Project coverage" means the code the CI already measures (the toolbox source), not tests,
  documentation or external code.
- The feature's own pull request changes CI files, so it runs the whole suite once; that run is the
  first live check of the measured path. The estimated path is first seen live on a later pull
  request; until then it rests on the automated tests and the local run on real data (FR-024,
  FR-025).
- A full run takes about five and a half hours today. Nothing in User Stories 1 to 4 adds to it
  beyond storing one more result file.
- Out of scope: changing which tests are selected (except adding affected tests in User Story 5),
  changing the patch-coverage gate's threshold, coverage of the Python or Julia parts.

## Traceability

- US1 → FR-001, FR-002, FR-006 to FR-008; SC-001, SC-002.
- US2 → FR-003, FR-004, FR-009 to FR-011, FR-014; SC-004.
- US3 → FR-003 to FR-005, FR-012, FR-013; SC-003, SC-005.
- US4 → FR-015 to FR-019; SC-006, SC-007.
- US5 → FR-020 to FR-023; SC-008.
- All → FR-024 to FR-027.
