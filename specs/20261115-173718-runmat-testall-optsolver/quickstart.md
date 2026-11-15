# Quickstart: validating the RunMat harness and the optSolver solvers

## 0. One-off set-up

1. Copy `test/runtimeCompatibility/RunMat/runmat.env.template` to `~/.config/cobratoolbox/runmat.env` and fill it
   in:
   - the RunMat binary;
   - a folder holding `libhdf5.so.103`;
   - `GUROBI_HOME`, `GRB_LICENSE_FILE`;
   - `MOSEK_BINDIR`, `MOSEKLM_LICENSE_FILE`;
   - the models folder.
2. Build RunMat with the `optsolver` feature, once REQ-001 is met. Until then the harness runs with
   `--no-solvers` only.

## 1. MATLAB is unchanged (SC-004, FR-001, FR-010)

- In MATLAB, run fast-mode `testAll` on this branch and on develop (the parent commit), as in earlier features.
  The per-test statuses must be identical.
- `changeCobraSolver('optSolver_gurobi','LP')` returns false (not installed); `gurobi` and `mosek` results are
  unchanged.

## 2. Reference results (FR-015)

In MATLAB, run `research/recordOptSolverReference.m`. It writes
`test/verifiedTests/base/testSolvers/optSolverReference.mat` from `gurobi` and `mosek` through the vendor interfaces.
`testOptSolverInterface` skips in MATLAB.

## 3. The harness (SC-001, SC-002)

```
test/runtimeCompatibility/RunMat/runTestAllRunMat.sh --out results/runmat-testAll/a
test/runtimeCompatibility/RunMat/runTestAllRunMat.sh --out results/runmat-testAll/b
```

- Every selected test has one line in `results.tsv`.
- The statuses in `a` and `b` are identical.
- No MATLAB process starts (check with `pgrep -f MATLAB` before and after; the Harvey run's MATLAB is excluded
  by its PID).

## 4. Comparison with MATLAB (FR-005)

`compareRunMatMatlab.sh a/results.tsv matlab-results.tsv` lists the tests whose status differs, and the tests
present in only one file.

## 5. Solvers under RunMat (SC-003, SC-008)

Once REQ-001 is met:
- Run `runTestAllRunMat.sh --tests testOptSolverInterface`. It must pass: status and objective as the reference,
  and x, y, w within `feasTol`.
- Then run the full harness with and without `--no-solvers` and record the pass-count difference (SC-005).

## 6. Failures and requests (SC-006, SC-007)

- Every line of `failures.tsv` has a class other than `unclassified`.
- Each class that needs a request has a `REQ-NNN`.
- Each request has a prompt in its target repository and a copy in `requests/`.
- `requests/README.md` shows each request as open or met, with evidence for met.

## 7. Debt re-check (FR-014)

`test/runtimeCompatibility/RunMat/recheckRunMat.sh <runmat>` passes (markers and register entries match).
