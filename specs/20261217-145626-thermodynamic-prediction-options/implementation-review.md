# Implementation Review

17 December 2026 · [Plan](plan.md) · [Task list](tasks.md) · [Specification](spec.md) · [Decision record](human-loop.md)

## Summary

The four-variant Recon3D run supports **six formation calculations and two distinct reaction calculations**. Adenosine leads the formation list. AMP hydrolysis (NTD7) leads the reaction list. Under exact information, the first reaction explains 96.58% of the equally weighted, normalised variance reduction for these two targets only. Computing both reaction energies after all six exact formation energies adds zero information under the same model. Treat these as alternative sequences when choosing calculations.

The fragment-only comparison supports 14 formation calculations and 10 informative reactions. The largest limits on the common set are independently checked structures, reference states and transfer of signed changes from mapped training equations. A useful next experiment is to validate additional structures and mappings and repeat the same selection. Prospective precision does not establish improved predictive accuracy.

## Embedded Core Commands Completed

The requirements, clarification, checklists, plan, tasks and cross-artifact analysis preceded implementation. The user approved T001–T043 and invoked the core implementer. The [decision record](human-loop.md) and [receipt](agent-runs/20261217T185457Z-thermodynamic-predictions/implementation-receipt.md) identify this run. No changes were made to external data or the unrelated checkout.

## Cross-Artifact Analysis Summary

All 18 functional requirements map to the tasks below. The 14 acceptance cases and ten success criteria have local evidence or a stated limitation. The export ambiguity was resolved in the [contract](contracts/thermodynamics.md). Each integrated ranking links a comparison run identifier to the SHA-256 digest of its manifest. The comparison records the digest of its own observation table. Both links were verified from disk.

### Coverage by requirement

| Requirement | Task IDs | Check |
| --- | --- | --- |
| FR-001 | T001, T003–T006, T008–T009, T011, T013, T041–T042 | Compatibility and manual warning |
| FR-002 | T006–T013 | Radius-specific groups |
| FR-003 | T006–T013, T022, T041 | Saved counts and negative cases |
| FR-004 | T014, T016–T019 | Estimator comparison |
| FR-005 | T015–T016, T019, T031 | Reference conventions and corrections |
| FR-006 | T014–T019, T026 | Support and fitted uncertainty |
| FR-007 | T020, T022–T024, T027 | Validated maps and cover |
| FR-008 | T020–T022, T025–T027 | Signed reconstruction |
| FR-009 | T021, T025–T027, T033 | Joint representations |
| FR-010 | T023, T028, T031, T033, T037 | Observation and structure provenance |
| FR-011 | T028, T033, T037, T040 | Grouped assessment |
| FR-012 | T029, T032, T034, T039–T040 | Eligibility and canonical identities |
| FR-013 | T030, T035–T036, T039–T040 | Marginal variance reduction |
| FR-014 | T002, T005, T012–T013, T015–T016, T024, T027, T037–T038, T040–T043 | Diagnostics and evidence |
| FR-015 | T014, T017–T018, T026, T029–T030, T033–T035, T039–T041 | Joint covariance and variant coverage |
| FR-016 | T030, T036, T039–T040 | Shared inputs and sensitivity |
| FR-017 | T030, T038–T040 | Ranked tables and coverage |
| FR-018 | T029, T032, T034, T038–T040 | Seven distinct participants |

## Proposed Implementation Scope

All selected tasks were executed. Existing defaults and the three-argument component contribution entry point remain available. The [validation guide](quickstart.md) includes the focused test command and a replay of the selection.

| Files under `src/analysis/thermo/` | Effect |
| --- | --- |
| `groupContribution/new/createGroupIncidenceMatrix.m` | Opt-in `dGPredictor`, radius-specific sparse groups, provenance, reuse and manual migration warning |
| `groupContribution/wang/autoFragment.m` and `autofragment.py` | Bundled per-structure heavy-atom counter, diagnostics and an explicit batch mode |
| `componentContribution/new/componentContribution.m` | Optional `thermoPrediction` request, correlated component contribution, Bayesian ridge, reference corrections and joint mapped variants |
| `groupContribution/new/identifyTrainingMoieties.m` | Validated atom transitions, conserved moieties, changed bonds, minimum cover and signed reconstruction |
| `experimentalDesign/compareThermoPredictions.m` | Linked assessment, amendment handling, design fits and observation reports |
| `experimentalDesign/rankThermoCalculations.m` | Population audit, canonicalisation, conditional ranking, sensitivity, overlap and report export |

## Tests and Validation Expected (narrowest first)

### Source and estimator checks

- **T001–T005, SC-001.** The feature pointer, branch and base revision agreed. MATLAB paths were checked explicitly. `testCreateGroupIncidenceMatrix` and `testComponentContribution` established the local baseline, including legacy group reuse, flags, model order and integrity. Existing paths remain the default. Explicit manual use emits `COBRA:createGroupIncidenceMatrix:ManualDeprecated`. No end-to-end rerun of an external legacy dGPredictor clone or the Python 2 manual workflow.
- **T006–T013, SC-002.** The same tests and `testAutoFragment` checked charge, stereo, radii, count and identity collisions, per-input diagnostics, stale groups, offline reuse and fresh agreement. The two Wang lists had 263 and 1,380 labels, 1,643 radius-qualified entries with 143 shared strings. The embedded Python interface failed in this environment. A subprocess using `pyenv().Executable` and the bundled script worked with the locally available RDKit. The batch protocol added to `autofragment.py` is the additional change beyond removing the unused pandas import. No dependency was downloaded.
- **T014–T019, SC-003.** `testComponentContribution` and `testTransform` checked dense references, rank deficiency, priors, corrections, reversals, cycles, covariance, prediction error and failure modes at the specified 0.000001 kJ/mol tolerance. The Wang combined design (4,001 by 1,731 with two 44-indicator blocks, Git blob `e9ec61403c038a3d8e79ac1ab7fa75d6cf6d232e`) took nine iterations. Training mean squared error was 9.5989 (kJ/mol)². This reproduces a training result.
- **T020–T027, SC-004–005.** `testIdentifyTrainingMoieties`, the estimator and group scripts and `testConservedReactingMoieties` passed. Two conserved groups reconstructed the aconitase fixture exactly. All three size-two covers for seven changed pairs reconstructed to within 0.0000000001 bond-order units. A deficient cover failed as intended. The published six bonds and ten Toolbox incidence rows remain separately labelled. The diagnostic example has unresolved isocitrate stereo. The existing test emitted warnings about `syntheticMet[c]` and the identifier in `rh_14817.rxn`.
- **T028–T039, SC-006–009.** `testCompareThermoPredictions` checked amendments, related observations, exclusion reasons, grouping and held-out perturbations. `testRankThermoCalculations` checked all six orderings of the small reference. Exact selection A, C, B gained 16.29, 4 and 1.71 (kJ/mol)². Full independent error gave A, B, C. Direct block conditioning, reversals, scaling, ties, redundancy, empty support and the seven/eight boundary passed. With sufficient independent evidence the synthetic case returned 100 distinct entries in each pool.

The frozen Wang cancellation audit counted 194 nonzero and 20 cancelling rows of 214. Keep the following seven equations out of independently validated mapped evidence until their indicated checks succeed.

| Equation | Rows | Disposition |
| --- | ---: | --- |
| T373 | 2 | Verify phosphate transfer site |
| T2521 | 1 | Verify phosphate transfer site |
| T2639 | 1 | Verify phosphate transfer site |
| T2575 | 1 | Verify transaldolase atom assignment |
| T764 | 13 | Resolve hydride and aromaticity conventions |
| T2870 | 1 | Exclude conflicting tautomer identity |
| T3904 | 1 | Exclude conflicting tautomer identity |

### Evidence, assessment and selection

**T031–T040.** The cached equilibrium audit counted 3,894 observations over 454 equations, 434 matched to Wang. The openTECR structure snapshot had 1,192 names, including 736 reference candidates, 341 provisional entries and 115 unresolved entries. All 1,077 available file hashes were checked. The SHA-256 digest of `SHA256SUMS` was `13d4e79f7b9ca331f3c0864aeee6b6e8ff58f075bb60831075dbc67f18c2291b`. No provisional energies were added. Aligned amendments were exercised separately in the evidence test.

The [pinned cache](research.md) had 4,129 observations including formation and redox records. We used chemical standard energies at 298.15 K with the cache's corrections, excluding redox observations, failed pseudoisomer metadata and ambiguous structures. The fragment design used 1,190 observations. The mapped design had 85 reaction and seven formation observations. We screened exact structure identity, stereo, formula and charge against hashed CTF MOL files at `53bb0eb6097aea52b5f3e9f19898ce7b325568d4`. Only compatible unique measured formation states were used as anchors.

Three cytosolic mapped training equations matched. ENO and NTD7 formed the cover. RPE had no signed bond-order change. CHLP lacked eligible temperature data. The Toolbox mixed integer interface with Gurobi returned `stat=1` and `origStat=OPTIMAL`, integrality error zero, maximum reconstruction residual 2.2204e-16 bond-order units. Only exact verified matches transferred. For the pure mapped fit with formation anchors, a second initial prior precision gave a higher log evidence (−60.10 versus −573.66). The [numerical design](data-model.md) records the conserved offsets and initialisation rule.

The grouped pilot used seed 17 and 2,000 resamples. On 233 common observations the one-radius component contribution comparator, two-radius component contribution and two-radius Bayesian ridge gave mean absolute errors of 17.6299, 18.0024 and 8.3139 kJ/mol. The comparator used the new counter with one radius. The paired 95% interval for ridge minus comparator was [−10.8870, 2.2724] kJ/mol. It includes zero. A held-out advantage for the mapped variants remains unverified.

**SC-010.** The read-only model came from the original checkout at the pinned submodule revision `75c070d01e16b3adfa764e9b090e7b3c85a04751`. The linked worktree's model submodule was uninitialised. The SHA-256 digest of `Recon3D_301.mat` was `53ebac3f4e758746871bbd96d9c81661adc4c46c9060d4d014f2b778034b9dbc`.

| Successive Recon3D filters | Retained |
| --- | ---: |
| Input columns | 13,543 |
| One to seven distinct nonzero rows across both sides | 13,145 |
| Both signs | 11,253 |
| Internal, excluding transport | 6,438 |
| Balanced | 5,709 |
| Screened structures | 123 |
| Supported in all four fits | 5 |
| Distinct canonical reactions | 2 |

There were 1,022 columns with seven participants and 68 with eight. The cutoff removed 398 columns. Water, protons, cofactors and separate compartments count before aliases are collapsed. Coefficient magnitude has no effect. The training sample was independent of this cutoff.

The equal-weight objective used two-radius component contribution, two-radius Bayesian ridge, reacting moieties and the joint fragment and moiety fit. In order, the formation targets were adenosine (C00212), AMP (C00020), orthophosphate (C00009), water (C00001), phosphoenolpyruvate (C00074) and 2-phospho-D-glycerate (C00631). The independent reaction list was AMP hydrolysis (NTD7, NTD7e, NTD7l and r0047) followed by enolase (ENO). The 94 and 98 vacant positions reflect exhaustion of supported candidates. The two-fragment-fit run retained 20 source columns, 11 unique equations and 10 positive-gain reaction choices.

Independent and shared errors at half and full initial standard deviations preserved the consensus order. Diagonal formation uncertainty changed the order of the last two species and increased the component contribution target trace from 4.3814 to 11.4167 (kJ/mol)². The reaction order remained stable. A seed-17 permutation preserved identifiers and gains to 0.000001 (kJ/mol)². A direct rank-revealing projection for every prefix, including the combined list, agreed within 1.7833e-14 (kJ/mol)². Replaying the saved inputs reproduced both tables exactly.

Run folders are local under `results/thermo/recon3d-20261217-` with suffixes `assessment`, `fits`, `consensus`, `fragments`, `diagonal`, `component`, `ridge`, `moieties`, `joint`, `bonds`, `jointbonds` and `onebond`. The consensus folder contains the replay, two ranked tables, coverage and manifest. Each exported network audit accounted for all 13,543 columns.

### Final checks and limitations

**T041–T043.** The focused `runTestSuite` selection used by `test/testAll.m` passed seven of seven with zero skips. The existing reacting-moiety test passed separately. The new code had no MATLAB Code Analyzer findings. The three extended MATLAB files retained 27 diagnostics in pre-existing sections. Ranking took about 11 seconds. The MATLAB process peak was 5,054,136 KiB including other workspace data. Seven fit objects occupied 591,767,198 bytes. These measurements do not isolate ranking memory. The implementation diary is under `results/thermo/20261217-182010-implementation/`. The full test entry point, remote continuous integration and line coverage were not run in this local filtered verification. No coverage exemption is asserted.

## Blocking Issues

No failing local test remains. Additional data validation is needed to expand coverage or establish predictive improvement. No collaborator calculations were available or required.

## Acceptable Risks

All gains condition on the chosen covariance, retained targets, reference convention and fixed fits. They describe a greedy selection and an exact-information upper bound. The distinction between reported bond counts remains open. The legacy external preparation paths, independent larger mapped assessment and full continuous integration remain unverified.

## Human Approval

Gate 2 authorised T001–T043 via the core implementer on 17 December 2026. See [the decision record](human-loop.md) for Gate 3.
