# Human Loop State

## Current State
- Status: Bundle 2 (implementation preparation)
- Active feature directory: specs/20261115-173718-runmat-testall-optsolver
- Last completed bundle: Bundle 2 (implementation preparation), revised; at Gate 2 again
- Source code modified by this workflow: no

## Core Command Ledger
- constitution: checked (VIII-Runtime, IV solver abstraction, II backward compatibility apply)
- specify: invoked 2026-11-15 (branch `20261115-173718-runmat-testall-optsolver` from develop `22d753ccc`)
- clarify: 4 questions (MATLAB and RunMat; defer MILP; full run, all classified; write requests only)
- checklist: checklists/requirements.md (all pass), checklists/harness-solvers.md (32 items, 6 gaps fixed in spec)
- plan: invoked 2026-11-15 (research R0-R8 from three surveys and an initialisation probe; data-model, two contracts, quickstart; CLAUDE.md pointer updated)
- tasks: invoked 2026-11-15 (31 tasks)
- analyze: invoked 2026-11-15 (0 critical, H1, I1, U1, U2, C1, A1); re-run after the Gate 2 revision (0 critical, 1 high C2, 2 medium U3 G1, 1 low E1)
- constitution amended to v1.9.0 (21ce3fc92): VIII-Runtime scope boundary and cross-repository subagents
- implement:

## Human Decisions
| Date (UTC) | Gate | Option chosen | Consequence |
|---|---|---|---|
| 2026-11-21 | Discontinuation | "the runmat developers have agreed to use their framework to implement enough for cobra testAll to run successfully. Therefore, discontinue the current runmat effort." | COBRA-driven RunMat and spec work stopped; RunMat and spec sessions told; T027/T034/T038 discontinued; final count 115/631 passing (runmat-3afb52c71, test-runner overlay) |
| 2026-11-17 | Scope addition / cross-repo (implementation) | "Accept proposal" (matlab-interface-spec proposal: no MATLAB-written v7.3 fixtures; re-save COBRA's one v7.3 test file as v7; spec only the -v7.3 save/load round trip) | T040 added; RunMat `load` (094) need not include MATLAB-written v7.3 reading |
| 2026-11-16 | Scope addition (implementation) | "yes add it in preparation for getting to the stage you can acutuall run tests" (on parallelising testAll under RunMat) | T039 added: `--jobs N`, folder-sharded parallel harness |
| 2026-11-15 | Scope addition and RunMat publication (implementation) | runmat.toml: "Yes, add it (Recommended)"; RunMat commits: "Yes, local commits (Recommended)"; also "the startup for runmat does not have to be verbatim the same as for matlab if runmat can exploit an advantage of rust then it should." | T038 added (RunMat project manifest at the repo root). RunMat subagent may commit locally on `feature/consolidated-cobra-repairs` after each Gate 4 pass; no push, no merge into shared branches |
| 2026-11-15 | Cross-repository process (implementation) | "optSolver can also use independent subagents at each gate" | optSolver constitution 2.5.1 not yet amended; a subagent amends it through optSolver's procedure (modelled on RunMat 2.0.0 Principle VIII; publication, amendments and legal stay human), then takes 005-c-abi through its gates with fresh-context reviewers |
| 2026-11-15 | Cross-repository process (implementation) | "now both the cobra-matlab-specs and runmat repos can build specs and implement specs without human gates rather they use independent subagents at each gate ... enabling this repo to drive the complete development of all runmat depenencies to make sure that the testAll function runs using runmat." | Verified: RunMat constitution 2.0.0 (`0985bb934`, gates by fresh-context compliance review; publication still human) and matlab-interface-spec §8 (`d5fc754`, conformance check replaces the human gate). Both repository subagents told to pass their gates with reviewer subagents. optSolver keeps human gates (005 at Gate 1). Earlier: "pause, not stop" at each start-up stop; parallel fixes then re-run start-up |
| 2026-11-15 | Scope addition (implementation) | "Add to this feature (Recommended)" for deleting the duplicate `testTopology/testCreateBIGraph.m` | Task T037 added; delete the subset copy, regenerate `test/known-defects.md` |
| 2026-11-15 | Gate 2 (re-approval) | "Approve all, apply fixes (Recommended)" | T001-T036 approved; C2, U3, E1 applied (plan, checklist, tasks, contract); memory-limit mapping corrected per optSolver subagent (Gurobi SoftMemLimit; MOSEK has none). Implementation waits for /speckit-implement or the agent-assign pipeline |
| 2026-11-15 | Gate 2 revision (after approval) | (1) "build RunMat against the system HDF5 under its Ubuntu name"; (2) mfilename must behave as in MATLAB, subagents authorised to spec it in matlab-interface-spec and implement it in RunMat, and likewise for other builtins, respecting each repo's constitution; (3) "yes drop the change" (exact-name matching); (4) "optsolver_solve is not a matlab built in. optsolver_solve should be within src/base/solvers ... note that change in the constitution"; then the C interface in optSolver as its own feature: "ok lets go with your recommendation" | Constitution v1.9.0; design changed to a C MEX gateway built with runmat mex over an optSolver C interface (REQ-001, subagent dispatched); mfilename and HDF5 build (REQ-002, subagent dispatched); spec, research, plan, data-model, contract, quickstart and tasks revised (T032-T036 added, T016 reduced); earlier Gate 2 approval superseded, re-approval needed |
| 2026-11-15 | Gate 2 | "Approve all T001-T031"; VK target "Yes, add it"; default-off feature "After this Gate 2" | All tasks approved; H1, I1, U2, C1, A1 fixes applied to data-model, tasks and spec; variationalKinetics confirmed as a request target; the sparseBasis default-off feature follows this one. Implementation waits for the constitution's invocation |
| 2026-11-15 | plan (blocker questions) | CLP: "solveCobraCLP is in the variational kinetics repo"; names: "optSolver_gurobi (Recommended)" | Names optSolver_gurobi / optSolver_mosek; CLP registered for optSolver_mosek here, solveCobraCLP routing requested from variationalKinetics (REQ-003, target confirmed at Gate 2) |
| 2026-11-15 | Gate 1 | "Continue to Bundle 2" | Plan, tasks, analyze, implementation review; stop at Gate 2 |
| 2026-11-15 | Gate 1 (second revision) | "read my last prompt and then come back to the gate when you have thought about it." and "we dont need matlab to call the rust interface to the solvers because we already have matlab interfaces to those solvers" | First clarification superseded: optSolver-* are RunMat only; MATLAB keeps vendor interfaces and supplies reference results; FR-007, FR-015, SC-003, SC-008, US2 revised |
| 2026-11-15 | Gate 1 (revision) | "This repo's claude should take the responsibility to ensure that testall can run using runmat and that runmat can use optSolver-* ... write the prompt for new features in the other repo's directly, in addition to copies in this repo's request folder ... record what requests have been met versus what are open ... optSolver already exposes an interface that can be called by rust ... I dont see why there is a blocker." | US4 now P1 with ownership; FR-016-FR-018 and SC-008 added; prompts written in target repos plus copies and a register in requests/; RunMat repo added as a target; blocker assumption removed |
| 2026-11-15 | Gate 1 | "Revise the spec" (no details given yet) | Waiting for the revisions; then re-run clarify and checklist |
| 2026-11-15 | clarify | Runtimes "MATLAB and RunMat (Recommended)"; MILP "Defer MILP"; RunMat goal "Full run, all classified (Recommended)"; other repos "Write requests only" | FR-007 LP/QP/CLP in both runtimes; MILP out of scope; no pass-count target; requests written to this feature's requests/ folder (no inbox exists in either repo) |
| 2026-11-15 | — | "merge all to devel, then new speckit human loop feature: ... testAll ... runmat ... optSolver-gurobi and optSolver-mosek ... matlab-interface-spec ... optSolver repo" | Previous feature merged to local develop; this feature started; Bundle 1 then Gate 1; commits deferred to one per bundle |

## Approved Implementation Scope
- Approved: yes (Gate 2 re-approval, 2026-11-15), scope all T001-T036; path: awaiting the user's invocation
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
