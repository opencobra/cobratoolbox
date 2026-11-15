# REQ-001: A C interface over optSolver's Rust API

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver`.
- **Target**: optSolver. Carried by a user-authorised subagent as optSolver feature `005-c-abi` (worktree
  `optSolver-005-c-abi`, branch `005-c-abi` from `devel`), under optSolver's constitution. optSolver's placement
  document has no destination for incoming requests, so this text is recorded in that feature's `spec.md` Input
  field rather than in a `requests/` folder there.
- **Written**: 2026-11-15

## Why

COBRA calls optSolver from RunMat through a C MEX gateway, `optsolver_solve`, in COBRA's
`src/base/solvers/optSolver/`, built with `runmat mex`. A MEX gateway is C, and Rust has no stable ABI between
separately built binaries, so optSolver needs a C interface: a header and a static and/or shared library over the
existing `Problem` / `Options` / `Solution` API. RunMat does not embed optSolver (COBRA constitution v1.9.0).

## Requested

1. LP, QP and conic problems through both backends, mirroring the Rust API: `Problem::new(A, c, sense, rows, l, u)`,
   `RowBounds` SenseRhs and Ranges, `with_Q` (lower triangle), `with_conic`; options (feasibility tolerances, time
   limit, solver log, raw backend parameters by name and value); every result field (status and limit reason,
   solution kind, x, y, z, zl, zu, s, row activity, objective, bound, verification and its failures, raw status,
   solver name and version, solve time). MILP only as an extension point while feature 004 is open.
2. Zero-copy input: borrowed pointers and lengths (CSC with `size_t` column pointers and `size_t` or `int32` row
   indices); no copy before the Rust API.
3. Environment reuse: an opaque handle keeping a backend environment (one licence check) across solves; a one-shot
   path too; thread rules documented.
4. A memory limit that ends an over-size solve with a status rather than a killed process, where the backend allows
   it (verify from each vendor's own API).
5. No panics across the boundary; error codes and a retrievable message; explicit ownership with free functions.
6. Build: an additive Cargo feature producing the header and library; documented `-I/-L/-l` flags and run-time
   vendor-library dependencies.
7. Tests: C programs on the toy LP, QP and conic instances for both backends against the Rust API's results;
   no-copy, environment-reuse and memory-limit tests.
8. A versioned C ABI with a function returning the version.

## Acceptance (COBRA side)

COBRA tasks T032-T034 build the gateway against it, and `testOptSolverInterface` passes under the RunMat harness.
