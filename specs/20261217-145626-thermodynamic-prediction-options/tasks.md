# Tasks — Thermodynamic prediction options

**Input** [Specification](spec.md) · [Plan](plan.md) · [Research](research.md) · [Data model](data-model.md) · [Interfaces](contracts/thermodynamics.md) · [Validation](quickstart.md)

Gate 2 approved T001–T043. See the [implementation review](implementation-review.md) for verification and remaining limitations. Paths start at the repository root except for documents in this feature. `[P]` indicates work on separate files after the stated prerequisites. Each story starts with tests. Show the expected new-behaviour failures before adding code. Keep existing behaviour passing and record environmental failures separately.

## Phase 1 — Setup

- [X] T001 Verify the approved task range, branch, revision and managed feature in `.specify/feature.json` against `human-loop.md`. Consult the MATLAB testing and review skills and identify any existing edits before changing files. (FR-001)
- [X] T002 Follow `quickstart.md` to initialise MATLAB from `initCobraToolbox.m`, start a run diary, resolve active paths and record the versions, missing optional software and submodule state. Do not fetch or change global settings. (FR-014)

## Phase 2 — Foundations

- [X] T003 [P] Create `test/verifiedTests/analysis/testThermo/testCreateGroupIncidenceMatrix.m` with standard header, directory setup and `prepareTest()`. Characterise omitted and explicit options, legacy saved groups, ordering, identity, diagnostics and the established missing-dependency behaviour using tiny local inputs. (FR-001, A01, SC-001)
- [X] T004 [P] Create `test/verifiedTests/analysis/testThermo/testComponentContribution.m` with the same test conventions. Pin the active estimator on a tiny hand-built combined model with repeated evidence, transport and exclusion flags. Check means, covariance, masks, ordering and unchanged constraints on a copy. (FR-001, A01, SC-001)
- [X] T005 Run both baseline scripts from `test/verifiedTests/analysis/testThermo/testCreateGroupIncidenceMatrix.m` and `test/verifiedTests/analysis/testThermo/testComponentContribution.m` independently. Record differences from expectations and resolve path conflicts before continuing. Preserve any pre-existing failure evidence. (FR-001, FR-014, SC-001)

**Checkpoint.** Baseline inputs and outputs are understood. New option tests can now distinguish a regression from a legacy issue.

## Phase 3 — User Story 1 · Two-radius groups with existing component contribution (P1)

**Independent test.** On locally specified counts, rebuild the same matrix and compare the current component contribution output with the hand-built reference. Verify a separate fresh-fragment case when chemistry is present.

- [X] T006 [P] [US1] Extend `test/verifiedTests/analysis/testThermo/testCreateGroupIncidenceMatrix.m` with the explicit manual migration warning, two blocks sharing labels, unequal structures with equal counts, identity crosswalks, repeated groups, missing inputs, reordered rebuild and rejected stale, incompatible or malformed saved data. Require offline reuse without Python. (FR-001, FR-002, FR-003, A01, A02, A03, SC-001, SC-002)
- [X] T007 [P] [US1] Add `test/verifiedTests/analysis/testThermo/testAutoFragment.m` with `prepareTest()` and a configured-interpreter check. Diagnose a genuine missing RDKit prerequisite separately from parse or code failures. Check module origin, water, chain, charge, stereo, centre totals, empty input, radius separation and old outputs. (FR-002, FR-003, A02, A03, SC-002)
- [X] T008 [P] [US1] Extend `test/verifiedTests/analysis/testThermo/testComponentContribution.m` to compare the generated counts with hand-built groups on a copy using the existing three-argument estimator and `debug=true`. Check signed predictions, uncertainty, row order and model integrity. (FR-001, FR-002, FR-003, A01, A02, SC-001)
- [X] T009 [US1] Add the guarded `'dGPredictor'` branch and optional metadata in `src/analysis/thermo/groupContribution/new/createGroupIncidenceMatrix.m` before legacy defaults. Validate saved snapshots, build sparse radius-qualified columns, keep indicator provenance and scatter maps, and issue one actionable warning at the existing manual branch. Document migration and refitting. (FR-001, FR-002, FR-003, A01, A02, A03)
- [X] T010 [US1] Remove only the unused pandas import in `src/analysis/thermo/groupContribution/wang/autofragment.py`. Confirm the bundled counter alone returns the expected per-molecule counts and propagates invalid input. (FR-002, FR-003, A02)
- [X] T011 [US1] Add the optional trailing mode and diagnostics in `src/analysis/thermo/groupContribution/wang/autoFragment.m`. Verify the bundled file origin, validate chemistry settings and bypass legacy path and cache initialisation on explicit new calls. Preserve six-argument behaviour. (FR-001, FR-002, FR-003, A01, A02, A03)
- [X] T012 [US1] Complete fresh generation in `src/analysis/thermo/groupContribution/new/createGroupIncidenceMatrix.m` with two calls to the bridge, deterministic labels, structure and version digests, no implicit writes and stable reason codes. Reuse the validated assembly path from T009. (FR-002, FR-003, FR-014, A02, A03)
- [X] T013 [US1] Run `test/verifiedTests/analysis/testThermo/testCreateGroupIncidenceMatrix.m` first, then the bridge and estimator scripts in `quickstart.md`. Compare fresh and supplied counts, check 1,643 labels and 143 shared strings against the pinned lists when available, and report any unverified reproduction. (FR-001, FR-002, FR-003, FR-014, A01, A02, A03, SC-001, SC-002)

**Checkpoint.** T001–T013 is the first independently testable slice. Stop for verification and record the run if only this slice is approved. No estimator source edits.

## Phase 4 — User Story 2 · Matched estimates and uncertainty (P2)

**Independent test.** Given fixed inputs, recover the original component contribution and compare a Bayesian fit with independent dense calculations. Reverse equations, close a cycle and exercise unsupported states.

- [X] T014 [US2] Add analytic and dense-reference cases in `test/verifiedTests/analysis/testThermo/testComponentContribution.m` for the opt-in request, fixed coefficients, fitted versus future error, rank deficiency, prior-only directions, invalid precision, convergence failure and recovery of legacy results. (FR-004, FR-006, FR-015, A04, A06, SC-003)
- [X] T015 [US2] Add correction, reversal, cycle, temperature-range, missing magnesium or enthalpy, masked, cancellation and unavailable reference cases in `test/verifiedTests/analysis/testThermo/testComponentContribution.m`. Check support by record and original model preservation. (FR-005, FR-006, FR-014, A05, A06, SC-001, SC-003)
- [X] T016 [US2] Add the opt-in return path to `src/analysis/thermo/componentContribution/new/componentContribution.m` before existing mutations. Align predictions, preserve observation provenance, validate units, handle masks and apply compatible `Transform` corrections once. Retain chemical results when a requested transformation is unavailable. (FR-004, FR-005, FR-006, FR-014, A04, A05, A06)
- [X] T017 [US2] Implement the zero-intercept Bayesian fit in `src/analysis/thermo/componentContribution/new/componentContribution.m` following `data-model.md`. Retain the prior in null directions, iterate both precisions, verify solves and expose convergence, support, mean and distinct uncertainty definitions. (FR-004, FR-006, FR-015, A04, A06, SC-003)
- [X] T018 [US2] Implement the correlated component contribution propagation in `src/analysis/thermo/componentContribution/new/componentContribution.m` using the fixed estimator map, versioned observation uncertainty or validated residual model, supported references and blocked factor actions. Compare with the existing means and separately labelled diagonal sensitivity. Reject unsupported covariance. (FR-004, FR-006, FR-015, A04, A06, SC-003, SC-009)
- [X] T019 [US2] Run `test/verifiedTests/analysis/testThermo/testComponentContribution.m` and `test/verifiedTests/analysis/testThermo/testTransform.m`. Verify SC-003 to 0.000001 kJ/mol. Reproduce the pinned 4,001-row fit with both 44-indicator blocks separately, targeting 9.60 (kJ/mol)² rounded training mean squared error. (FR-004, FR-005, FR-006, A04, A05, A06, SC-003)

**Checkpoint.** The comparison works on frozen counts with no atom mapping. Nonconverged or unsupported estimates cannot reach ranking.

## Phase 5 — User Story 3 · Rahou reacting moieties (P2)

**Independent test.** Enumerate the tiny aconitase covers, compare conserved and signed reconstructions, then estimate a reaction whose fragment changes cancel.

- [X] T020 [P] [US3] Write `test/verifiedTests/analysis/testThermo/testIdentifyTrainingMoieties.m` using `prepareTest('needsMILP',true)` for the three-equation pilot. Check exact conservation, transition reconstruction, endpoint order, solver status, permutation invariance, all three size-two covers, a deficient cover, unmatched files and ambiguous maps. (FR-007, FR-008, A07, A09, SC-005)
- [X] T021 [P] [US3] Add synthetic signed, joint, cross-covariance, reversal, cycle and cancellation cases to `test/verifiedTests/analysis/testThermo/testComponentContribution.m`. Require a nonzero fitted effect for the controlled example and independent fragment results after mapping failure. (FR-008, FR-009, A08, A09, SC-004)
- [X] T022 [P] [US3] Extend `test/verifiedTests/analysis/testThermo/testCreateGroupIncidenceMatrix.m` to confirm original identity and both fragment blocks survive a downstream missing mapping or deficient cover. Keep the fixture independent of a solver. (FR-003, FR-007, FR-008, A09, SC-005)
- [X] T023 [US3] Add `src/analysis/thermo/groupContribution/new/identifyTrainingMoieties.m` to reconcile balanced unique training equations with validated structures and maps. Preserve observations and directions. Check charge, tautomer, hydrogen and stereo conventions before invoking the existing transition and conserved graph functions on matched copies. (FR-007, FR-010, A07, A09)
- [X] T024 [US3] In `src/analysis/thermo/groupContribution/new/identifyTrainingMoieties.m`, retain direct changed bonds, multiplicities and before/after orders. Form sparse binary incidence and verify minimum covers with `solveCobraMILP` under the settings in `research.md`. Record status, alternatives, objective and coverage separately from the original incidence. (FR-007, FR-014, A07, A09, SC-005)
- [X] T025 [US3] In `src/analysis/thermo/groupContribution/new/identifyTrainingMoieties.m`, construct the common signed inventory, representative reactions and minimum-norm weights. Check rank, cycle closure and reconstruction at the declared scale. Freeze training contexts, transfer only unique matches and exclude incomplete projections. (FR-008, FR-009, A08, A09, SC-005)
- [X] T026 [US3] Extend `src/analysis/thermo/componentContribution/new/componentContribution.m` for signed changes, moiety weights and both fragment combinations, retaining joint coefficient covariance, per-block support, common priors and aligned factor outputs. Keep explicit reasons for unavailable mapped fits. (FR-006, FR-008, FR-009, FR-015, A08, A09, SC-004)
- [X] T027 [US3] Run `test/verifiedTests/analysis/testThermo/testIdentifyTrainingMoieties.m`, the group and estimator cases and `test/verifiedTests/analysis/testReactingMoieties/testConservedReactingMoieties.m`. Report six published bonds, seven direct pairs and ten incidence rows separately. Check the 0.0000000001 bond-order tolerance and all seven cancelling equations among the 214 records. (FR-007, FR-008, FR-009, FR-014, A07, A08, A09, SC-004, SC-005)

**Checkpoint.** Retain the distinction between an optimal set cover and a valid signed predictor. Do not certify a scientific comparison on an unresolved mapping.

## Phase 6 — User Story 4 · Evidence comparison and calculation priorities (P3)

**Independent test.** Use synthetic observation groups and frozen factors first. Verify both ranked lists, marginal gains, sensitivity and overlap without requiring a future quantum calculation.

- [X] T028 [P] [US4] Add `test/verifiedTests/analysis/testThermo/testCompareThermoPredictions.m` with `prepareTest()`. Link duplicate, amended, rescaled and reversed observations across studies. Test state mismatches, missing MOL files, family leakage, fixed split groups, perturbed held-out records, paired intervals and an inconclusive outcome. (FR-010, FR-011, A10, SC-006)
- [X] T029 [P] [US4] Add `test/verifiedTests/analysis/testThermo/testRankThermoCalculations.m` with `prepareTest()`. Exercise seven versus eight, stoichiometric multiplicity, cancellation, water, protons, cofactors, compartment aliases, scaling, reversal, empty nets, chemical eligibility, unsupported formation references and missing variants. Keep the network audit separate from toy tests. (FR-012, FR-015, FR-018, A11, A12, A14, SC-007, SC-009, SC-010)
- [X] T030 [US4] Extend `test/verifiedTests/analysis/testThermo/testRankThermoCalculations.m` with all six three-target permutations, explicit marginal comparisons, block conditioning, invalid covariances, shared and independent errors, exact redundancy, negligible gains, tie ordering, empty support and 100 independent candidates per pool. Assert schema, shortfalls and unchanged inputs. (FR-013, FR-015, FR-016, FR-017, A11, A12, A13, SC-007, SC-008, SC-009)
- [X] T031 [P] [US4] Add `src/analysis/thermo/experimentalDesign/compareThermoPredictions.m` to ingest versioned training and openTECR records separately, preserve amendments, conditions and original units, reconcile evidence and validated MOL files and report every disposition. Isolate formation and half-reaction evidence from the whole-reaction graph. (FR-005, FR-010, A10, SC-006)
- [X] T032 [P] [US4] Add `src/analysis/thermo/experimentalDesign/rankThermoCalculations.m` with the configurable target model and Recon3D 3.01 benchmark. Count distinct nonzero model rows across both sides before alias collapse. Apply the inclusive seven limit, both signs and subsequent internal, balance, structure and support checks. Track exclusions and never trim training data here. (FR-012, FR-018, A11, A12, A14, SC-010)
- [X] T033 [US4] In `src/analysis/thermo/experimentalDesign/compareThermoPredictions.m`, construct connected split groups, keep the pilot out of final assessment and rebuild all learned quantities per training split. Compare common observations, report population coverage, bias, widths, calibration, cost and paired 95% group-resampled intervals. Separate reproduction runs from immutable final design fits and retain all variant labels. (FR-009, FR-010, FR-011, FR-015, A10, A13, SC-006)
- [X] T034 [US4] In `src/analysis/thermo/experimentalDesign/rankThermoCalculations.m`, freeze the common eligible targets and candidates. Preserve signed original equations, deduplicate equivalent scale and orientation, resolve species aliases only after filtering and require anchored formation observables. Validate joint factors, reference states and positive initial traces. Expose variant-only coverage separately. (FR-012, FR-015, FR-018, A11, A12, A13, A14, SC-007, SC-009, SC-010)
- [X] T035 [US4] In `src/analysis/thermo/experimentalDesign/rankThermoCalculations.m`, compute blockwise conditional gains, average initial-trace fractions equally across the fixed variants and restart both pools from identical fits. Recompute tied or near-zero gains directly, apply the FR-013 threshold and stable identifier rule, and stop at 100 or exhaustion. (FR-013, FR-015, A11, A12, A13, SC-007, SC-008)
- [X] T036 [US4] In `src/analysis/thermo/experimentalDesign/rankThermoCalculations.m`, repeat under independent and shared errors at half and full initial standard deviations. Condition the reaction sequence on the formation sequence using the same joint model. Keep exact information as the upper bound and reject inconsistent covariances. (FR-013, FR-016, A12, A13, SC-008, SC-009)
- [X] T037 [P] [US4] Return the comparison table and optional `comparisons.tsv` in `src/analysis/thermo/experimentalDesign/compareThermoPredictions.m` with versioned fit and split metadata, reproducible seed and all record dispositions. Run the evidence tests and reconcile 3,894 observations, 454 equations, 434 Wang matches and 1,192 openTECR names against the pinned audit. (FR-010, FR-011, FR-014, A10, SC-006)
- [X] T038 [P] [US4] In `src/analysis/thermo/experimentalDesign/rankThermoCalculations.m`, return and optionally export `metabolites.tsv`, `reactions.tsv`, `coverage.tsv` and `manifest.json` per `contracts/thermodynamics.md`. Include stable identities, links to participating species, tie records, per-variant gains, shortfalls, sensitivity, overlaps and checkpoints. Use distinct run folders and link the immutable comparison manifest. (FR-014, FR-017, FR-018, A11, A12, A13, A14, SC-007, SC-010)
- [X] T039 [US4] Run `test/verifiedTests/analysis/testThermo/testRankThermoCalculations.m` first. Check exact A, C, B and noisy A, B, C orders, dense agreement and reproducible 100 plus 100 rows under sufficient support. Reproduce the pinned Recon3D counts through `quickstart.md`. Record remaining exclusions by stage. (FR-012, FR-013, FR-015, FR-016, FR-017, FR-018, A11, A12, A13, A14, SC-007, SC-008, SC-009, SC-010)
- [X] T040 [US4] Run the integrated comparison and two rankings via `src/analysis/thermo/experimentalDesign/compareThermoPredictions.m` and `src/analysis/thermo/experimentalDesign/rankThermoCalculations.m` on the pinned model and authorised snapshots. Repeat under reordered inputs. Verify links, denominators, gains, error sensitivity, final overlap and no alteration of inputs. Save reports under `results/thermo/<run-id>/` or record blocked outputs and reasons. (FR-011, FR-012, FR-013, FR-014, FR-015, FR-016, FR-017, FR-018, A10, A11, A12, A13, A14, SC-006, SC-007, SC-009, SC-010)

**Checkpoint.** Coverage and predictive accuracy are separate results. Neither a training reproduction nor an idealised reduction constitutes empirical improvement.

## Phase 7 — Integrated verification and closeout

- [X] T041 Review changed interfaces against `contracts/thermodynamics.md` and `plan.md`. Check MATLAB static diagnostics, documentation, coverage exemptions, diary and stack handling, visible warnings, optional dependency behaviour and cross-language parameters. Reconcile runtime and peak memory with direct small-case accuracy. (FR-001, FR-003, FR-014, FR-015)
- [X] T042 Execute the approved checks in `quickstart.md` from narrow scripts through the relevant `test/testAll.m` selection. Review continuous integration evidence. Reconcile both standing completion checks in `checklists/requirements.md` and `checklists/thermodynamics.md` only when demonstrated. (FR-001, FR-014, SC-001, SC-010)
- [X] T043 Reconcile `tasks.md` and `human-loop.md` with changed files, approved scope, checks and limitations. Write the run receipt at `agent-runs/<UTC-timestamp>-<short-task-or-run-name>/implementation-receipt.md` with the actual final response verbatim and the other required categories. Request Gate 3 review. (FR-014)

**Each run**, including a partial slice, requires the applicable checks and a receipt under the feature as described in T041–T043. Apply these duties only to the approved work. A partial receipt does not mark the remaining integration tasks complete.

## Dependencies and execution order

- Setup T001–T002 precedes baseline T003–T005. No production edit before the approved scope, baseline and corresponding failing option tests.
- US1 needs T005. US2 needs T013. US3's graph fixture is independent of the Bayesian fit, while its joint estimate needs T019. Deliver US3 after US2. T028–T030 may use synthetic data. Production evaluation and design require T019 and T027. T040 requires T037–T039 and frozen inputs.
- Each phase's tests precede its implementation. Execute sequentially within a file. Run integrated checks after all selected stories. Skip no scientific gate because a dependency is missing. Mark the dependent claim unverified.

## Parallel examples

| Stage | Independent work | Join |
| --- | --- | --- |
| Foundations | T003 and T004 in separate scripts | T005 |
| US1 | T006, T007 and T008 in separate scripts | Before T009 |
| US2 | Keep T014–T018 sequential because each pair of edits shares a file. The existing `testTransform.m` can run independently in a separate MATLAB session. | T019 |
| US3 | T020, T021 and T022 in separate scripts | Before T023 |
| US4 | T028 with T029, then T031 with T032 after T030. T037 and T038 use different source files and distinct validation runs after T036. | T039–T040 |

## Implementation strategy

Deliver T001–T013 first and inspect the compatibility evidence. Add T014–T019 for matched uncertainty, T020–T027 for mapped variants and T028–T040 for comparison and selection. Finish the full feature with T041–T043. Never initiate quantum calculations or modify external evidence in this feature.
