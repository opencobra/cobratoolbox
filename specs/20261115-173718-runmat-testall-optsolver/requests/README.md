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
| REQ-001 | optSolver | Input of `specs/005-c-abi/spec.md` in the optSolver worktree `optSolver-005-c-abi` (branch `005-c-abi`); optSolver's placement document has no destination for incoming requests yet. Copy: `REQ-001-c-interface.md` | 2026-11-15 | met (optSolver feature 005-c-abi, gates passed, on branch `005-c-abi` 0419979; integration into `devel` is the maintainer's) | COBRA gateway `dd1c1efd5` built with `runmat mex`; under RunMat a small LP solves Optimal/Verified with Gurobi 13.0.3 and MOSEK 11.2 (objective 2.8 = vendor reference)
| REQ-002 | matlab-interface-spec, then RunMat | Specification: `specifications/mfilename/` on branch `n17-mfilename` (`c567d72`), draft. RunMat: `requests/from-cobratoolbox/REQ-002-mfilename-call-stack.md`. Copy: `REQ-002-mfilename-call-stack.md` | 2026-11-15 | open: `mfilename` 0.2.0 spec approved on matlab-interface-spec local main `0313c27` (conformance check, §8; not pushed); RunMat subagent to import and implement | | root detection through `mfilename` |
| REQ-003 | variationalKinetics | `requests/from-cobratoolbox/REQ-003-solveCobraCLP-optsolver.md`. Copy: `REQ-003-solveCobraCLP-optsolver.md` | 2026-11-15 | open | | — (no COBRA test solves CLP) |
| REQ-004 | RunMat (approved spec: `subsasgn`) | `requests/from-cobratoolbox/REQ-004-char-indexed-assignment.md`. Copy: `REQ-004-char-indexed-assignment.md` | 2026-11-15 | met (RunMat feature 080; committed locally, not published) | RunMat binary `runmat-239542528` (local commits on `feature/consolidated-cobra-repairs`); COBRA re-test `results/runmat-testAll/real-239542528-subset5` (2026-11-16): start-up passes `descFileRead` and `getDefinedFieldProperties`, next stop `configEnvVars` (REQ-022)
| REQ-005 | RunMat (approved spec: `strsplit`) | `requests/from-cobratoolbox/REQ-005-strsplit-escape-delimiter.md`. Copy: `REQ-005-strsplit-escape-delimiter.md` | 2026-11-15 | met (RunMat feature 082, Gate 4 PASS) | RunMat binary `runmat-239542528` (local commits on `feature/consolidated-cobra-repairs`); COBRA re-test `results/runmat-testAll/real-239542528-subset5` (2026-11-16): start-up passes `descFileRead` and `getDefinedFieldProperties`, next stop `configEnvVars` (REQ-022)
| REQ-006 | RunMat (spec: `length`) | `requests/from-cobratoolbox/REQ-006-length-empty.md`. Copy: `REQ-006-length-empty.md` | 2026-11-15 | open: implemented by RunMat feature 078 (gates approved, uncommitted) on RunMat consolidated branch `feature/consolidated-cobra-repairs` (worktree `.claude/worktrees/consolidated`, uncommitted); duplicate feature 081 recommended closed; awaits commit/merge approval | | start-up (`configEnvVars`); `1:length(x)` loops |
| REQ-007 | matlab-interface-spec (new `dir` spec), then RunMat | `requests/from-cobratoolbox/REQ-007-dir-missing-folder.md` in both. Copy: `REQ-007-dir-missing-folder.md` | 2026-11-15 | open: `dir` 0.2.0 spec approved on matlab-interface-spec local main `0313c27` (conformance check, §8; not pushed); RunMat subagent to import and implement | | optional-file lookups (`runmatStartup` avoids the case with an `exist` check) |
| REQ-008 | RunMat | `requests/from-cobratoolbox/REQ-008-script-call-from-function.md`. Copy: `REQ-008-script-call-from-function.md` | 2026-11-15 | open | | functions and tests that call scripts |
| REQ-009 | RunMat | `requests/from-cobratoolbox/REQ-009-anonymous-function-from-path-function.md`. Copy: `REQ-009-anonymous-function-from-path-function.md` | 2026-11-15 | open | | functions returning function handles |
| REQ-010 | RunMat (approved spec: `specifications/setdiff/` in matlab-interface-spec) | `requests/from-cobratoolbox/REQ-010-setdiff-cellstr.md`. Copy: `REQ-010-setdiff-cellstr.md` | 2026-11-15 | open: implemented by RunMat feature 077 on RunMat consolidated branch `feature/consolidated-cobra-repairs` (worktree `.claude/worktrees/consolidated`, uncommitted); battery passes with its binary; awaits commit/merge approval | | findings X9, X24 |
| REQ-011 | RunMat (approved spec: `specifications/sort/`) | `requests/from-cobratoolbox/REQ-011-sort-cellstr.md`. Copy: `REQ-011-sort-cellstr.md` | 2026-11-15 | open: implemented by RunMat feature 077 on RunMat consolidated branch `feature/consolidated-cobra-repairs` (worktree `.claude/worktrees/consolidated`, uncommitted); battery passes with its binary; awaits commit/merge approval | | findings X9 |
| REQ-012 | RunMat (approved spec: `specifications/unique/`) | `requests/from-cobratoolbox/REQ-012-unique-cellstr.md`. Copy: `REQ-012-unique-cellstr.md` | 2026-11-15 | open: implemented by RunMat feature 077 on RunMat consolidated branch `feature/consolidated-cobra-repairs` (worktree `.claude/worktrees/consolidated`, uncommitted); battery passes with its binary; awaits commit/merge approval | | findings X23 |
| REQ-013 | RunMat (approved spec: `specifications/arrayfun/`) | `requests/from-cobratoolbox/REQ-013-arrayfun-struct.md`. Copy: `REQ-013-arrayfun-struct.md` | 2026-11-15 | open: implemented by RunMat feature 078 on RunMat consolidated branch `feature/consolidated-cobra-repairs` (worktree `.claude/worktrees/consolidated`, uncommitted); battery passes with its binary; awaits commit/merge approval | | findings X19 |
| REQ-014 | RunMat (approved spec: `specifications/cell2mat/`) | `requests/from-cobratoolbox/REQ-014-cell2mat-struct.md`. Copy: `REQ-014-cell2mat-struct.md` | 2026-11-15 | open: implemented by RunMat feature 078 on RunMat consolidated branch `feature/consolidated-cobra-repairs` (worktree `.claude/worktrees/consolidated`, uncommitted); battery passes with its binary; awaits commit/merge approval | | findings X20 |
| REQ-015 | RunMat (approved spec: `specifications/strjoin/`) | `requests/from-cobratoolbox/REQ-015-strjoin-cellstr.md`. Copy: `REQ-015-strjoin-cellstr.md` | 2026-11-15 | open: implemented by RunMat feature 077 on RunMat consolidated branch `feature/consolidated-cobra-repairs` (worktree `.claude/worktrees/consolidated`, uncommitted); battery passes with its binary; awaits commit/merge approval | | findings X22 |
| REQ-016 | RunMat (approved spec: `specifications/subsref/`) | `requests/from-cobratoolbox/REQ-016-logical-mask-cell-orientation.md`. Copy: `REQ-016-logical-mask-cell-orientation.md` | 2026-11-15 | open: implemented by RunMat feature 080 on RunMat consolidated branch `feature/consolidated-cobra-repairs` (worktree `.claude/worktrees/consolidated`, uncommitted); probe passes; awaits commit/merge approval | | findings X21 |
| REQ-017 | RunMat (approved spec: `specifications/subsasgn/`; same builtin as REQ-004) | `requests/from-cobratoolbox/REQ-017-numeric-two-subscript-growth.md`. Copy: `REQ-017-numeric-two-subscript-growth.md` | 2026-11-15 | open: implemented by RunMat feature 080 on RunMat consolidated branch `feature/consolidated-cobra-repairs` (worktree `.claude/worktrees/consolidated`, uncommitted); probe passes; awaits commit/merge approval | | findings X11 |
| REQ-018 | RunMat (language behaviour; no builtin) | `requests/from-cobratoolbox/REQ-018-unsuppressed-no-output-call.md`. Copy: `REQ-018-unsuppressed-no-output-call.md` | 2026-11-15 | open | | findings X23 |
| REQ-019 | matlab-interface-spec (new `cellstr`, `deblank` specs), then RunMat | `requests/from-cobratoolbox/REQ-019-cellstr-deblank-null.md` in both. Copy: `REQ-019-cellstr-deblank-null.md` | 2026-11-15 | met (RunMat feature 084, Gate 4 PASS; specs N19 approved) | RunMat binary `runmat-239542528` (local commits on `feature/consolidated-cobra-repairs`); COBRA re-test `results/runmat-testAll/real-239542528-subset5` (2026-11-16): start-up passes `descFileRead` and `getDefinedFieldProperties`, next stop `configEnvVars` (REQ-022)
| REQ-020 | RunMat (performance) | `requests/from-cobratoolbox/REQ-020-path-function-call-cost.md`. Copy: `REQ-020-path-function-call-cost.md` | 2026-11-15 | open: sent to the RunMat subagent as a priority | | every test: start-up after `initCobraToolbox` adds about 1000 folders |
| REQ-021 | RunMat | `requests/from-cobratoolbox/REQ-021-project-mode-parse.md`. Copy: `REQ-021-project-mode-parse.md` | 2026-11-15 | open | | T038 (`runmat.toml` project mode): composition fails on any of 87 unparsable files |
| REQ-022 | RunMat (loop semantics) | `requests/from-cobratoolbox/REQ-022-empty-range-after-break.md`. Copy: `REQ-022-empty-range-after-break.md` | 2026-11-16 | open | | start-up (`configEnvVars:181`) |
| REQ-023 | matlab-interface-spec (brace indexing), then RunMat | `requests/from-cobratoolbox/REQ-023-brace-index-logical-mask.md` in both. Copy: `REQ-023-brace-index-logical-mask.md` | 2026-11-16 | open: spec subagent resumed | | start-up (`initCobraToolbox.m:860`) |
| REQ-024 | matlab-interface-spec (new `datetime`; `datestr` check), then RunMat | `requests/from-cobratoolbox/REQ-024-datetime-now.md` in both. Copy: `REQ-024-datetime-now.md` | 2026-11-16 | open: spec subagent resumed | | start-up (`initCobraToolbox.m:890`, last line) |
| REQ-025 | RunMat (spec first if required) | `requests/from-cobratoolbox/REQ-025-run-script-guarded-variable.md`. Copy: `REQ-025-run-script-guarded-variable.md` | 2026-11-16 | open | | every test: `testAll` started with `run` does not compile (`PERFORMANCE_REPORT`) |
| REQ-026 | matlab-interface-spec (new `sprintf`, `fprintf`), then RunMat | `requests/from-cobratoolbox/REQ-026-sprintf-fprintf-arguments.md` in both. Copy: `REQ-026-sprintf-fprintf-arguments.md` | 2026-11-16 | open: `sprintf`/`fprintf` 0.2.0 approved on matlab-interface-spec local main `ef4395a`; RunMat to implement | | solver validation (`pdco` unavailable under RunMat); printing throughout |
| REQ-027 | matlab-interface-spec (new `profile`), then RunMat | `requests/from-cobratoolbox/REQ-027-profile.md` in both. Copy: `REQ-027-profile.md` | 2026-11-16 | open: spec subagent asked | | every test: `testAll.m:109` `profile on` |

REQ-004, REQ-005 and REQ-006 stop `initCobraToolbox`, found in that order by probing with patched copies kept outside
the source tree. Further start-up stops cannot be seen until they are met.

## This repository

COBRA defects found by the harness are listed here as follow-up features. None yet.
