# Human Loop State

## Current State
- Status: CLOSED (Gate 3: accepted, merged into local develop at df45d70da, not pushed)
- Active feature directory: specs/20261115-192306-greedy-lusol-sparse-basis
- Last completed bundle: 1 (requirements), awaiting Gate 1
- Source code modified by this workflow: yes (after /speckit-implement)

## Core Command Ledger
- constitution:   checked
- specify:        invoked (2026-11-15); before_specify git hook satisfied: branch pre-created as a worktree
- clarify:        invoked (1 question: time bound -> SC-001); FR-010, FR-011 resolved during specify
- checklist:      invoked (requirements.md 16/16; numerics.md 24/26, CHK003+CHK019 deferred to plan, non-blocking)
- plan:           invoked (Phase 0: baselines, options b-h, certificate; default g; MILP opt-in)
- tasks:          invoked (24 tasks)
- analyze:        invoked (0 critical; H1 MILP tolerance leakage confirmed and fixed)
- implement:      invoked (/speckit-implement, 2026-11-16); T001-T024 done

## Human Decisions
| Date (UTC) | Gate | Option chosen | Consequence |
|---|---|---|---|
| 2026-11-15 | Start | "use speckit human loop" | Feature run under the human-gated workflow |
| 2026-11-15 | Specify Q (FR-010) | "Subsume it (Recommended)" | sparseBasis default false; new sparsification is the default aim; old aim opt-in + benchmarked |
| 2026-11-15 | Specify Q (FR-011) | "Slim N fixture (Recommended)" | Commit N-only Recon3T fixture + provenance under test/ |
| 2026-11-15 | Clarify Q1 | "<= plain search (Recommended)" | SC-001: default median time <= plain search median |
| 2026-11-15 | Revision (user message) | "having better sparsity is more important than if it takes a little longer" | SC-001 relaxed to <= 2x plain median; default = sparsest option within it |
| 2026-11-15 | Gate 1 | "Continue to plan (Recommended)" | Bundle 2: plan, tasks, analyze, implementation-review; stop at Gate 2 |
| 2026-11-15 | Phase 0 direction (user message) | "go ahead and implement g, and add the option to do it via MILP if that can compute the global minimum" | Plan: option g is the default remaining-directions strategy; optional MILP exchange mode (certified global minimum, slower). Implementation still waits for Gate 2 + /speckit-implement (Principle VI) |
| 2026-11-15 | User message | "dont include MILP by default, only if explictly requested" | MILP mode opt-in only (FR-014) |
| 2026-11-15 | User message | "in any case it should start with a basis from LUSOL" | Every strategy starts from the LUSOL seed; lusolSeed=false only for reproduction |
| 2026-11-15 | Gate 2 | "Approve all (Recommended)" | T001–T024 approved; margins 31,750 / 238; awaiting /speckit-implement or the agent-assign pipeline |
| 2026-11-15 | Implement | "/speckit-implement" | T001-T024 implemented and verified; receipt written |
| 2026-11-16 | Gate 3 | "Accept, merge to develop (Recommended)" | Merged into local develop (df45d70da); not pushed |
| 2026-11-15 | Scope | Recon3T_problem_3_fullRankFR + ecoli_core for all tests and benchmarks | Recon3DModel_301 not used; Harvey out of scope |

## Approved Implementation Scope
- Approved: yes (Gate 2, 2026-11-15)
- Scope: all (T001–T024)
- Files allowed: greedyExtremeRayBasis.m, testGreedyExtremeRayBasis.m, new fixtures beside it, specs/<feature>/**
- Files not allowed: getNullSpace.m, nullSpaceOperator*.m, external/, any other src/ file

## Pointers
- Implementation receipt(s): specs/20261115-192306-greedy-lusol-sparse-basis/agent-runs/20261116T042625Z-lusol-pooled/implementation-receipt.md
- Implementation review: specs/20261115-192306-greedy-lusol-sparse-basis/implementation-review.md
- Pre-spec evidence: this session, MATLAB MCP, develop 1cf14bd32 (numbers in spec.md Background)

## Open Risks and Ambiguities
- Sign-definite tolerance (numerics CHK003) and checkpoint-resume interaction (CHK019) to be fixed in plan.
- Fixture size of Recon3T N to be confirmed small (expected ~1 MB).
