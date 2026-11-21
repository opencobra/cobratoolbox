# Contract: RunMat testAll harness

## Command

```
test/runtimeCompatibility/RunMat/runTestAllRunMat.sh [--out DIR] [--time-limit SECONDS] [--tests REGEXP] [--no-solvers] [--jobs N]
```

- **Configuration**: `${COBRA_RUNMAT_ENV:-$HOME/.config/cobratoolbox/runmat.env}`, a shell file. Its template is
  `test/runtimeCompatibility/RunMat/runmat.env.template`. If the file is missing, the command stops with the path it
  looked for.
- **`--out`**: default `results/runmat-testAll/<UTC timestamp>/` (gitignored).
- **`--time-limit`**: per-test limit, default 1800.
- **`--tests`**: passed through as `COBRA_TESTS`.
- **`--no-solvers`**: runs without optSolver selected, for the SC-005 comparison.
- **`--jobs N`** (T039): N RunMat processes in parallel, sharded by test folder and balanced by test count; each
  shard writes `OUT/shard-K/` as a normal run (`--list-file`, internal, passes the shard's list); `results.tsv`,
  `failures.tsv` and `run.json` in `OUT` are merged. `run.json` gains `jobs` and `shards`; a test a shard did not
  report is recorded as `not runnable`.
- **MATLAB**: never started; the command fails if `RUNMAT_BIN` resolves to a MATLAB executable.
- **Exit codes**: 0 when every test has a result line; 1 when the run could not start; 2 on a usage error. Test
  failures do not change the exit code.

## Files written in `--out`

- `run.json`: provenance.
  - Commit and dirty flag.
  - The RunMat binary path, version and its repository commit (if it is in a git tree).
  - The configuration path (not its contents).
  - The solvers selected per type, the time limit, the start and end times, and the restart count.
- `results.tsv`: one line per test, with the header (a test is named by its path under `test/` without the
  extension, because some test file names occur in more than one folder, e.g. `testCreateBIGraph`)
  `test<TAB>status<TAB>seconds<TAB>reason`.
  - `status` is one of `passed`, `failed`, `skipped`, `not runnable`.
  - `reason` is empty only for `passed`.
- `failures.tsv`: one line per non-passed test, with the header
  `test<TAB>class<TAB>call<TAB>observed<TAB>request`.
  - `class` is one of `missing builtin`, `wrong builtin`, `runmat defect`, `cobra defect`, `unclassified`.
  - `request` is `REQ-NNN` or empty.
  - The harness writes `unclassified`; classification is done afterwards and recorded in the same file.
- `console/`: the RunMat console output of each process segment.

## Comparison

```
test/runtimeCompatibility/RunMat/compareRunMatMatlab.sh RUNMAT_RESULTS.tsv MATLAB_RESULTS.tsv
```

- **Output**:
  - tests whose status differs, with both statuses;
  - tests present in only one file.
- **MATLAB result file**: written by MATLAB fast-mode `testAll` with `COBRA_RUNMAT_RESULTS` set and `COBRA_RUNMAT`
  off. The line format is identical.

## Hooks in `testAll` and `runTestSuite` (opt-in; off by default)

| Variable | Effect |
|---|---|
| `COBRA_RUNMAT=1` | existing RunMat path (feature 20261104-001324) |
| `COBRA_RUNMAT_RESULTS=<file>` | append one `results.tsv` line as each test finishes; also write the starting test's name to `<file>.current` |
| `COBRA_RUNMAT_LIST_ONLY=1` | write the selected test list to `<file>.list` and return without running tests |
| `COBRA_TESTS=<regexp>` | existing filter, used by the driver to resume after a restart |

With none of these set, `testAll` and `runTestSuite` behave as before (FR-001).
