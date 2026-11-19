# Running The COBRA Toolbox tests under RunMat

This folder holds what is needed to run `test/testAll.m` under [RunMat](https://github.com/runmat-org/runmat), a
MATLAB-language runtime, without MATLAB, and to keep track of where RunMat still differs from MATLAB. MATLAB stays
the reference runtime; the rules for any RunMat-specific code are in the constitution, Principle VIII-Runtime
(`.specify/memory/constitution.md`).

| File | Purpose |
|---|---|
| `runTestAllRunMat.sh` | runs the test suite under RunMat and writes one result per test |
| `compareRunMatMatlab.sh` | compares a RunMat result file with a MATLAB one |
| `runmatStartup.m` | sets up a RunMat session (replaces a personal MATLAB `startup.m`) |
| `runmat.env.template` | template of the local configuration |
| `debtRegister.md`, `recheckRunMat.sh` | the register of RunMat workarounds in COBRA code and its re-check |

## Set-up

1. Build RunMat against the system HDF5, so that no extra library folder is needed:

   ```
   cd <runmat checkout>
   env -u CONDA_PREFIX -u CONDA_EXE -u CONDA_PYTHON_EXE -u CONDA_SHLVL PATH=<PATH without conda> \
       HDF5_DIR=/usr/lib/x86_64-linux-gnu/hdf5/serial cargo build-no-occt --release
   ldd target/release/runmat | grep hdf5      # libhdf5_serial.so.103 => /lib/x86_64-linux-gnu/...
   ```

2. Copy `runmat.env.template` to `~/.config/cobratoolbox/runmat.env` (or set `COBRA_RUNMAT_ENV` to another path)
   and fill it in. Empty values are allowed; the harness and the start-up name what is missing.

3. Optional, for the `optSolver_gurobi` and `optSolver_mosek` solvers: build the `optsolver_solve` MEX gateway with
   `src/base/solvers/optSolver/buildOptSolverMex.sh` once optSolver's C interface is installed. Until then the
   solvers are reported as unavailable.

## Running the tests

```
test/runtimeCompatibility/RunMat/runTestAllRunMat.sh [--out DIR] [--time-limit SECONDS] [--tests REGEXP] [--no-solvers] [--jobs N]
```

- `--out`: output folder, default `results/runmat-testAll/<UTC timestamp>/` (gitignored).
- `--time-limit`: per-test limit, default 1800 s. A test that exceeds it is stopped and recorded as `not runnable`.
- `--tests`: a regular expression on the test path, as `COBRA_TESTS` for `testAll`.
- `--no-solvers`: run without selecting the optSolver solvers.
- `--jobs N`: run the tests in N RunMat processes at once (default 1). The test list is made once and split into
  4N shards by test folder (balanced by test count) run from a pool of N processes, so tests that share a folder (and any files they write there)
  never run at the same time. Each shard is a normal run in `OUT/shard-K/`, with its own restarts and time limit;
  the results are merged into `OUT`. Each RunMat process needs about 1.2 GB and pays the start-up (about 2 minutes)
  once.

No MATLAB process is started. Each RunMat process runs `runmatStartup` and then `testAll`. When a test crashes RunMat
or exceeds the time limit, the harness records it and starts RunMat again on the remaining tests. When RunMat stops
before the first test (a start-up failure), every remaining test is recorded as `not runnable` with the error.

Output in the `--out` folder:

| File | Content |
|---|---|
| `results.tsv` | `test` (path under `test/` without `.m`, e.g. `verifiedTests/base/testSolvers/testMapSolverStatus`; some file names occur in two folders), `status` (`passed`, `failed`, `skipped`, `not runnable`), `seconds`, `reason` |
| `failures.tsv` | one line per non-passed test: `test`, `class`, `call`, `observed`, `request`; `class` starts as `unclassified` |
| `run.json` | commit, RunMat binary, version and commit, configuration path (not its contents), solvers, limits, times, restarts |
| `console/` | RunMat console output of each process |

The classes are `missing builtin`, `wrong builtin`, `runmat defect`, `cobra defect` and `unclassified`. Requests
that come from them are tracked in `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.

## Comparing with MATLAB

Write a MATLAB result file with the same hook, then compare:

```
COBRA_RUNMAT_RESULTS=/tmp/matlab-results.tsv matlab -batch "cd <repo>/test; testAll"   # COBRA_RUNMAT unset
test/runtimeCompatibility/RunMat/compareRunMatMatlab.sh results/runmat-testAll/<run>/results.tsv /tmp/matlab-results.tsv
```

The comparison lists the status pairs, the tests whose status differs and the tests present in only one file.

## Hooks in `testAll` and `runTestSuite`

All are off unless set; with none set, `testAll` behaves as before.

| Variable | Effect |
|---|---|
| `COBRA_RUNMAT=1` | `testAll` initialises the toolbox with `initCobraToolbox(false, 'runmat')` |
| `COBRA_RUNMAT_RESULTS=<file>` | `runTestSuite` appends one result line per test to `<file>` and writes the running test's name to `<file>.current` |
| `COBRA_RUNMAT_LIST_ONLY=1` | with `COBRA_RUNMAT_RESULTS`, writes the selected test names to `<file>.list` and runs no test |
| `COBRA_RUNMAT_NO_SOLVERS=1` | `runmatStartup` does not select the optSolver solvers |
| `COBRA_TESTS=<regexp>` | existing test filter |

## Re-checking the workaround register

```
test/runtimeCompatibility/RunMat/recheckRunMat.sh <runmat binary>
```

It runs each reproducer in `repro/` and checks that `% RUNTIME-DEBT(RunMat:<id>)` markers and register rows match.
