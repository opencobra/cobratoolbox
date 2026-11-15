# Human Loop State

## Current State
- Status: Bundle 2 (implementation preparation)
- Active feature directory: specs/20261115-173718-runmat-testall-optsolver
- Last completed bundle: Bundle 2 (implementation preparation); at Gate 2
- Source code modified by this workflow: no

## Core Command Ledger
- constitution: checked (VIII-Runtime, IV solver abstraction, II backward compatibility apply)
- specify: invoked 2026-11-15 (branch `20261115-173718-runmat-testall-optsolver` from develop `22d753ccc`)
- clarify: 4 questions (MATLAB and RunMat; defer MILP; full run, all classified; write requests only)
- checklist: checklists/requirements.md (all pass), checklists/harness-solvers.md (32 items, 6 gaps fixed in spec)
- plan: invoked 2026-11-15 (research R0-R8 from three surveys and an initialisation probe; data-model, two contracts, quickstart; CLAUDE.md pointer updated)
- tasks: invoked 2026-11-15 (31 tasks)
- analyze: invoked 2026-11-15 (0 critical, H1, I1, U1, U2, C1, A1)
- implement:

## Human Decisions
| Date (UTC) | Gate | Option chosen | Consequence |
|---|---|---|---|
| 2026-11-15 | Gate 2 | "Approve all T001-T031"; VK target "Yes, add it"; default-off feature "After this Gate 2" | All tasks approved; H1, I1, U2, C1, A1 fixes applied to data-model, tasks and spec; variationalKinetics confirmed as a request target; the sparseBasis default-off feature follows this one. Implementation waits for the constitution's invocation |
| 2026-11-15 | plan (blocker questions) | CLP: "solveCobraCLP is in the variational kinetics repo"; names: "optSolver_gurobi (Recommended)" | Names optSolver_gurobi / optSolver_mosek; CLP registered for optSolver_mosek here, solveCobraCLP routing requested from variationalKinetics (REQ-003, target confirmed at Gate 2) |
| 2026-11-15 | Gate 1 | "Continue to Bundle 2" | Plan, tasks, analyze, implementation review; stop at Gate 2 |
| 2026-11-15 | Gate 1 (second revision) | "read my last prompt and then come back to the gate when you have thought about it." and "we dont need matlab to call the rust interface to the solvers because we already have matlab interfaces to those solvers" | First clarification superseded: optSolver-* are RunMat only; MATLAB keeps vendor interfaces and supplies reference results; FR-007, FR-015, SC-003, SC-008, US2 revised |
| 2026-11-15 | Gate 1 (revision) | "This repo's claude should take the responsibility to ensure that testall can run using runmat and that runmat can use optSolver-* ... write the prompt for new features in the other repo's directly, in addition to copies in this repo's request folder ... record what requests have been met versus what are open ... optSolver already exposes an interface that can be called by rust ... I dont see why there is a blocker." | US4 now P1 with ownership; FR-016-FR-018 and SC-008 added; prompts written in target repos plus copies and a register in requests/; RunMat repo added as a target; blocker assumption removed |
| 2026-11-15 | Gate 1 | "Revise the spec" (no details given yet) | Waiting for the revisions; then re-run clarify and checklist |
| 2026-11-15 | clarify | Runtimes "MATLAB and RunMat (Recommended)"; MILP "Defer MILP"; RunMat goal "Full run, all classified (Recommended)"; other repos "Write requests only" | FR-007 LP/QP/CLP in both runtimes; MILP out of scope; no pass-count target; requests written to this feature's requests/ folder (no inbox exists in either repo) |
| 2026-11-15 | — | "merge all to devel, then new speckit human loop feature: ... testAll ... runmat ... optSolver-gurobi and optSolver-mosek ... matlab-interface-spec ... optSolver repo" | Previous feature merged to local develop; this feature started; Bundle 1 then Gate 1; commits deferred to one per bundle |

## Approved Implementation Scope
- Approved: yes (Gate 2, 2026-11-15); path: awaiting the user's invocation
- Scope: all
- Tasks approved: T001-T031
- Tasks deferred: none
- Files allowed: as in implementation-review.md, plus prompt files under requests/from-cobratoolbox/ in runmat, matlab-interface-spec, variationalKinetics (and optSolver if needed)
- Files not allowed: as in implementation-review.md

## Pointers
- Implementation receipt(s): (none yet)
- Implementation review: specs/20261115-173718-runmat-testall-optsolver/implementation-review.md (Bundle 2)

## Open Risks and Ambiguities
- Three repositories are involved; only this one is edited by this feature. optSolver and matlab-interface-spec work runs through their own Spec Kit gates.
- The prepared-Harvey benchmark of 20261114-235801 is running in this working tree (results/ only); the raw-Harvey aim-on run follows it.
- The RunMat findings inbox (specs/20261104-134231-runmat-init-exploration) is untracked in this repository.
