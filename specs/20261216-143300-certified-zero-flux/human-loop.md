# Human Loop State

## Current State
- Status: implemented except T040; draft PR opencobra/cobratoolbox#2743 (2026-12-17); Recon3D time limit fails (see receipt)
- Active feature directory: specs/20261216-143300-certified-zero-flux
- Branch: 20261216-143300-certified-zero-flux (from develop 513df9744)
- Last completed bundle: 1 (requirements)
- Source code modified by this workflow: yes (under /speckit-implement, after Gate 2)

## Core Command Ledger
- constitution: checked (v1.11.0)
- specify: invoked 2026-12-16 (checklist 16/16 pass)
- clarify: invoked 2026-12-16 (1 question: default on, documented → FR-013)
- checklist: requirements.md from specify
- plan: invoked 2026-12-16; re-invoked after re-scope (research R1–R13, contracts/zeroSolutionNoise.md, data-model, quickstart); pre-re-scope artifacts in superseded/
- tasks: invoked 2026-12-16 (25 tasks); re-invoked after re-scope (32 tasks)
- analyze: invoked 2026-12-16 (pre-re-scope: I1,I2 HIGH → re-scope); re-invoked after re-scope: H1 HIGH, M1, L1, L2 — all remediated in spec/research/tasks
- implement: invoked (/speckit-implement), in progress

## Human Decisions
| Date (UTC) | Gate | Option chosen | Consequence |
|---|---|---|---|
| 2026-12-16 | pre-spec | "New feature to implement 1, 2, and not sure about 3 because bounds on net flux are also present." | Scope = recommendations 1 and 2; 3 out of scope |
| 2026-12-16 | pre-spec | "Speckit human loop continue" | Run clarify, plan, tasks, analyze, then Gate 2. Per-phase optional git-commit hooks are deferred to one commit at the end of the bundle (not disabled) |
| 2026-12-16 | Gate 1 | Continue to plan (Recommended) | Bundle 2: plan, tasks, analyze, implementation-review, Gate 2 |
| 2026-12-16 | Analyze review | Proposed alternative: "At the solveCobraLP level (and same for other optimisation types) ... set those entries to zero. Then all other dependent functions would just use abs(x) >= 0 [read: x ~= 0] as a nonzero threshold" | Re-scope: one noise rule in the solver layer replaces per-caller classification (old US3) |
| 2026-12-16 | Re-scope | "1. agree to the one rule approach. 2. agree to exact zero in cycleFreeFlux. 3. investigate optCardThermo threshold (cardinality paper + supplement). 4. check fastcc threshold with Harvey (varkin). 5. take the LP10/fastcore email exchange into account" | Findings recorded in research.md (R10-R12); collaborators' email not copied into artifacts (privacy) |
| 2026-12-16 | Re-scope Q1 | "On by default everywhere, including solveCobraCLP." | Noise zeroing default on in solveCobraLP/QP/MILP/MIQP; CLP lives in varkin (src/matlab/solveCobraCLP) so it goes as a cross-repo request; full testAll before/after required |
| 2026-12-16 | Re-scope Q2 | "1 but mark as debt" (fastcc/LP7/LP10 as coordinated follow-up) | fastcc/LP7/LP10 not edited; their threshold defects recorded as known defects (III-Defects) in their test headers and as a follow-up note |
| 2026-12-16 | Gate 2 | Approve all 32 tasks (Recommended) | Awaiting the constitution's implementation invocation |
| 2026-12-16 | Amendment 2 | "how to reliably define nonzero?"; "can we not make it reaction specific?"; "ensure that the solvers use crossover when ... it matters?"; "yes amend spec and also fix the method labelling for gurobi" | Spec FR-008 rewritten, FR-016–FR-020, SC-008–SC-010; research R14–R16; tasks 32 → 41; Gate 2 approval superseded |
| 2026-12-16 | Gate 2 (after amendment 2) | Approve all 41 tasks (Recommended) | Awaiting the constitution's implementation invocation |
| 2026-12-17 | implement (T033 follow-up) | Closed-network guard in findThermoConsistentFluxSubset: agreed, no closed Recon3D rerun; on a rebase onto PR #2742 keep the default param.epsilon = feasTol | deviation outside tasks.md, recorded in verification/recon3d-diagnosis.md and the receipt |

## Approved Implementation Scope
- Approved: yes (Gate 2 after amendment 2, 2026-12-16): "Approve all 41 tasks (Recommended)"
- Scope: all (T001–T041)
- Required invocation: /speckit-implement or the agent-assign pipeline (not yet given)
- Files allowed / not allowed: as listed in implementation-review.md

## Pointers
- Implementation receipt: specs/20261216-143300-certified-zero-flux/agent-runs/20261217T145651Z-certified-zero-flux/implementation-receipt.md
- Implementation receipt(s): (none yet; agent-runs/<UTC>-certified-zero-flux/implementation-receipt.md)
- Implementation review: specs/20261216-143300-certified-zero-flux/implementation-review.md

## Open Risks and Ambiguities
- Principle II: new behaviour must default to historical behaviour unless the spec approves a documented change. Default-on polishing changes cycleFreeFlux output (to clarify).
- PR opencobra#2742 unmerged; it touches the same lines in findThermoConsistentFluxSubset.
