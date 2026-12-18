# Human Loop State

## Current State
- Status: closed (Gate 3 accept and close, 2026-12-18); integrated into develop with branch 20261216-143300-certified-zero-flux (constitution 1.12.0, transition clause); origin/develop showed the merge 86869278e after the push
- Active feature directory: specs/20261217-190153-lusol-nullspace-accuracy
- Last completed bundle: 3
- Source code modified by this workflow: yes (getNullSpace.m, nullSpaceOperator.m, getRankLUSOL.m; new testGetNullSpace.m)

## Core Command Ledger
- constitution: checked (Principle VI gate; implement only via /speckit-implement or the agent-assign pipeline)
- specify: invoked 2026-12-17 (before_specify git-branch hook skipped: maintainer keeps branch 20261216-143300-certified-zero-flux)
- clarify: invoked 2026-12-17, auto: 2 non-blocking questions answered with the recommended option
- checklist: invoked 2026-12-17 (checklists/numerics.md, 15 of 17 pass; CHK004 and CHK014 deferred to the plan)
- plan: invoked 2026-12-17 (plan, research, data-model, contracts/getNullSpace.md, quickstart; CLAUDE.md pointer moved from the certified-zero-flux plan to this one)
- tasks: invoked 2026-12-17 (18 tasks)
- analyze: invoked 2026-12-17 (0 blocking, 4 acceptable, 1 deferred)
- implement: invoked 2026-12-17 (/speckit-implement, core implementer; Bundle 3)

## Human Decisions
| Date (UTC) | Gate | Option chosen | Consequence |
|---|---|---|---|
| 2026-12-17 | after Bundle 3 | "Fix these defects and make the test faster before I consider commit" | Amendment US5, FR-009–FR-013, T019–T029 |
| 2026-12-17 | Gate 2 | Approve all (Recommended) | T001–T018 approved; edits wait for /speckit-implement or the agent-assign pipeline |
| 2026-12-17 | start | "Speckit human loop auto fix the nullspace computation. Rerun greedy extreme ray basis." | Run Bundles 1-2 without stopping at Gate 1; stop at Gate 2. Greedy rerun done as exploration with a scratch shadow of nullSpaceOperator. |
| 2026-12-18 | Implement (US5) | `/speckit-implement` | T019–T029 implemented; receipt 20261218T013238Z |
| 2026-12-18 | Gate 3 | Accept and close; merge into develop, push origin, PR develop to upstream | branch merged into develop and published; upstream PR opened |

## Approved Implementation Scope
- Amendment 2026-12-17 (maintainer: "Fix these defects and make the test faster before I consider commit"): T019–T029; additional files: testNullSpaceOperator.m, testGetRankLUSOL.m, test/known-defects.md. Edits wait for /speckit-implement.
- Approved: yes; implementation invoked with /speckit-implement on 2026-12-17
- Scope: all
- Tasks approved: T001–T018
- Tasks deferred: none
- Files allowed: src/analysis/subspaces/nullspace/getNullSpace.m, src/analysis/subspaces/nullspace/nullSpaceOperator.m, src/analysis/subspaces/rank/getRankLUSOL.m, test/verifiedTests/analysis/testNullspace/testGetNullSpace.m (new), test/known-defects.md (only if T001 finds a pre-existing failure), files in this feature folder
- Files not allowed: every other src/ file (greedyExtremeRayBasis.m and other callers, nullSpaceOperatorApply.m), external/LUSOL, existing tests

## Pointers
- Implementation receipt(s): specs/20261217-190153-lusol-nullspace-accuracy/agent-runs/20261217T220120Z-lusol-nullspace-accuracy/implementation-receipt.md, specs/20261217-190153-lusol-nullspace-accuracy/agent-runs/20261218T013238Z-lusol-nullspace-defects/implementation-receipt.md (US5)
- Implementation review: specs/20261217-190153-lusol-nullspace-accuracy/implementation-review.md
- Evidence: specs/20261217-001148-sparse-conservation-completion/exploration/findings.md

## Open Risks and Ambiguities
- Deviation (US5): getRankLUSOL zero-matrix early return and isempty(printLevel) default, not in the amendment; tested.
- Deviation: storage rule revised from the plan's max(1e7, 20·nnz) to max(1e5, 5·nnz) for SC-006 (research R7).
- A test-sized matrix reproducing the zero-storage failure may not exist; fallback in spec Assumptions.

## Coding-standard review points (T003)
- VII-A: no evalc; the new test captures the warning with `lastwarn` / `warning('off')` is not used.
- VII-B: the `getNullSpace:inaccurate` warning is raised at every printLevel, including 0.
- VII-C: no new try/catch in the edited functions; if one is needed, report `ME.message` with `ME.stack(1).file` and `.line`.
- VII-D: optional inputs `param` and `lusolOptions` use `~exist(...,'var') || isempty(...)`; no nargin; no arguments block (would change the public contract, Principle II).
- VII-E: headers of getNullSpace, nullSpaceOperator and getRankLUSOL updated in the same change (new input/output, storage rule, provenance line).
- VII-F: registered skills found: matlab-core:matlab-review-code (applied at T016 via the code checker), matlab-programming:matlab-validate-function-arguments (not applied: openCOBRA convention controls, VII-G).
- VII-G: camelCase, spaces around operators, output gated by printLevel, filesep paths.
