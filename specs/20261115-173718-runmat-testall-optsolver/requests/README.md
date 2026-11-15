# Requests to other repositories: register

This folder tracks every request this feature makes of another repository (FR-012, FR-013, FR-017). Each request
has a prompt in the target repository, a copy here (`REQ-NNN-<slug>.md`), and one row below. This repository's agent
follows each open request to closure (FR-018).

## Rules

- **Location in the target repository**: `requests/from-cobratoolbox/REQ-NNN-<slug>.md`, left uncommitted for that
  repository's own process (FR-016). Exception: where the target repository's placement rules give no destination
  for incoming requests, or a user-authorised subagent carries the request, the prompt is recorded where that
  process put it (for example the Input field of the target feature's `spec.md`), and the row says so.
- **Routing** (research R6):

  | Class of failure | Target |
  |---|---|
  | missing builtin, wrong builtin | `matlab-interface-spec` (specification), then RunMat (implementation) |
  | RunMat language or runtime defect | RunMat |
  | optSolver capability | optSolver |
  | `solveCobraCLP` routing | variationalKinetics |
  | COBRA defect | this repository, a follow-up feature (listed under "This repository") |

- A function that is not a MATLAB builtin is never requested from RunMat (constitution VIII-Runtime).
- Prompts for RunMat carry no MATLAB output or documentation (clean room).
- **States**: `open` → `met` only with evidence (the delivering commit there and the re-test here). If a delivery
  does not fix the failure, the row stays open with the reason and a follow-up request is written.
- IDs are never reused.

## Register

| ID | Target | Prompt | Written | State | Evidence | Tests |
|---|---|---|---|---|---|---|
| REQ-001 | optSolver | Input of `specs/005-c-abi/spec.md` in the optSolver worktree `optSolver-005-c-abi` (branch `005-c-abi`); optSolver's placement document has no destination for incoming requests yet. Copy: `REQ-001-c-interface.md` | 2026-11-15 | open: spec written, at optSolver Gate 1 (needs the maintainer's decision and three answers) | | `testOptSolverInterface` (SC-003, SC-008); T032-T034 |
| REQ-002 | matlab-interface-spec, then RunMat | Specification: `specifications/mfilename/` on branch `n17-mfilename` (`c567d72`), draft. RunMat: `requests/from-cobratoolbox/REQ-002-mfilename-call-stack.md`. Copy: `REQ-002-mfilename-call-stack.md` | 2026-11-15 | open: specification awaits approval in matlab-interface-spec; RunMat feature not started | | initialisation probe (R0); every test, through `initCobraToolbox` |
| REQ-003 | variationalKinetics | `requests/from-cobratoolbox/REQ-003-solveCobraCLP-optsolver.md`. Copy: `REQ-003-solveCobraCLP-optsolver.md` | | not yet written (T024) | | — (no COBRA test solves CLP) |

## Observed, to be written after the first harness classification (T025)

Found by the REQ-002 subagent with the system-HDF5 binary; each needs its own request:

- `mfilename` returns a string, not a char array.
- `mfilename` option matching ignores case and surrounding spaces.
- A script on the path called from a function fails with `RunMat:FunctionNameMismatch`.
- An anonymous function returned from a function on the path fails when called, with
  `RunMat:UndefinedSemanticFunction`.

## This repository

COBRA defects found by the harness are listed here as follow-up features. None yet.
