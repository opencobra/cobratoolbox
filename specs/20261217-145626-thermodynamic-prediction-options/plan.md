# Implementation Plan — Thermodynamic prediction options

**Branch** `20261217-145626-thermodynamic-prediction-options` · **Date** 2026-12-17 · **Input** [Approved specification](spec.md) · **Base** `513df9744`

## Summary

First add an opt-in dGPredictor group representation to the existing component contribution workflow. Hold the estimator fixed while checking the new counts. Then compare a zero-intercept Bayesian ridge fit, followed by Rahou reacting moieties and combined predictors. Evaluate each contribution on common evidence. Use the resulting uncertainty to prioritise up to 100 formation and 100 reaction Gibbs energy calculations for Peter Coveney. No quantum results are assumed.

Use **Recon3D 3.01** first. Count distinct model metabolite identifiers across both sides of each net equation, including water, protons, cofactors and separate compartments. A coefficient counts once regardless of magnitude. Combine identical terms, drop exact cancellations and retain at most seven participants before chemical deduplication. Use this rule for the target reactions, the reaction candidates and the reactions supplying metabolite candidates. Keep the training observations independent of this restriction.

The [population audit](research.md) found 13,145 of 13,543 columns within the limit. Requiring both signs leaves 11,253. Report further exclusions for transport, artificial or unbalanced reactions, chemical identity, structure, mapping, fit support and reference compatibility. Only score supported common targets. A valid reaction difference may survive a missing formation reference.

## Technical Context

| Aspect | Decision |
| --- | --- |
| Language and platform | MATLAB R2024b or newer, local R2026a, headless MATLAB continuous integration on Linux. Use the existing MATLAB–Python bridge only for fresh fragmentation. |
| Project and dependencies | COBRA Toolbox library. Base MATLAB sparse linear algebra, the shipped counter with optional RDKit, existing topology routines and a configured mixed-integer solver through the Toolbox for minimum cover. |
| Inputs and storage | Preserve the current training cache. Supply pinned Wang, openTECR, CTF and Recon3D manifests separately. Keep observations, identities, validation status and versioned structures linked. Use existing MAT files read-only, sparse in-memory matrices and optional per-run UTF-8 reports. |
| Testing | Small offline `prepareTest` scripts, independent calculations, existing transformation and moiety regressions, separately pinned reproduction checks, then network integration through the existing test harness. See [validation guide](quickstart.md). |
| Scale and performance | Fit on training rows and project to selected targets in blocks. Avoid dense square matrices over all Recon3D reactions and candidates. Reuse factors for up to 100 sequential steps per pool per scenario. Measure elapsed time, memory, solver status, ranks, residuals and coverage against direct small cases. |
| Scientific boundaries | Conditional variance reduction is a prospective objective. Assess accuracy separately with paired, grouped holdouts. No ranking by cost or frequency. No updates to fluxes, reaction directions, thermodynamic observations or upstream datasets. |

## Constitution Check

[Constitution](../../.specify/memory/constitution.md) v1.11.0 · pre-research review passed · post-design review passed for planning. Implementation and scientific acceptance remain pending.

| Principles | Design check and required evidence |
| --- | --- |
| I, II | Preserve model identity, stoichiometry, masks, defaults, errors, old caches and output order. Only explicit manual selection adds a migration warning. Test original calls, direct comparisons on copies, sign reversal, common-condition cycles and the distinction between chemical and transformed energies. |
| III | One script per function under `test/verifiedTests/analysis/testThermo/`. Header with tier, authors, date and explained coverage exemptions. Use the standard directory setup then `prepareTest()` for small fixtures. Use `prepareTest('needsMILP',true)` for minimum cover and `getDistributedModel` for distributed fixtures. Run focused tests before `testAll` and continuous integration. Track untested lines and blockers. |
| IV | The [solver and chemistry audit](research.md) covers the actual seven-by-three binary pilot, options, effective tolerances, solver status and chemistry settings. Use `solveCobraMILP` with the configured solver. Check integrality, optimality and signed reconstruction independently. No solver changes for users. Use tested factorisations, rank and finite-value checks. Never skip certificate checks for speed. |
| V, VI | Scope is limited to the approved feature. The first implementation decision is still pending. Record each authorised implementation run under this feature's `agent-runs/` and link the receipt in the ledger. |
| VII | Follow existing MATLAB documentation conventions and consult the MATLAB testing and review skills when implementing. Keep a diary, preserve warnings and `ME.stack`, avoid `nargin`, `evalc` and built-in name shadowing in new code. Respect `printLevel`. Default to concise coverage and method summaries. Make detailed diagnostics available on request. |
| VIII | Preserve every chemistry setting and cross-language shape, index, state and unit in [the contract](contracts/thermodynamics.md) and test them independently. No literate port, standalone alternative-runtime path, runtime builtin request or register change. |
| IX, X | Follow the repository layout in Principle IX. Only source under `src/`, small fixtures beside tests and regenerable tables and diaries in `results/thermo/<run-id>/`. No new tracked raw binaries or private proposal files. Maintain the feature documents here and use the managed plan pointer. |
| XI | Base MATLAB suffices for the ridge, uncertainty, numerical checks and ranking. Reuse the free shipped counter and configured RDKit because canonical, stereo-aware molecular fragmentation needs chemical graph operations. Saved counts require neither Python nor RDKit. Use the existing solver abstraction because minimum cover needs certified binary optimisation. No named commercial solver, extra paid toolbox, environment installation or new library required. |

## Project Structure

### Documentation

- [Research and decisions](research.md) records the verified network counts, implementation boundaries, references, solver and dependency audit.
- [Data model](data-model.md) defines quantities, uncertainty propagation, reacting-moiety coordinates, conditioning and numerical checks.
- [Contract](contracts/thermodynamics.md) defines options, compatibility, statuses and machine-readable outputs.
- [Validation guide](quickstart.md) separates reproducible counts from future checks.
- [Tasks](tasks.md) and [implementation review](implementation-review.md) give the sequence and approval scope. The [human loop](human-loop.md) is the decision record.

### Source code

All paths below are relative to `src/analysis/thermo/`. Keep validation and numerical helpers local to their owning functions. No replacement workflow or global configuration.

| File | Planned insertion and purpose |
| --- | --- |
| `groupContribution/new/createGroupIncidenceMatrix.m` | Before legacy defaults and cache handling, dispatch the new selector and validate saved counts. Preserve distinct radius keys and a reversible identity map. Add one warning at the manual branch only. |
| `groupContribution/wang/autoFragment.m` | At entry, recognise an optional trailing mode and return producer and failure details on request. Preserve the existing six arguments. |
| `groupContribution/wang/autofragment.py` | Reuse the bundled per-molecule counter. Remove the unused pandas import and invoke the bundled file by absolute path through the configured Python executable. Use a batch JSON interface to isolate the interpreter. Leave independent file utilities unchanged. |
| `componentContribution/new/componentContribution.m` | Leave untouched for the first slice. Later dispatch the opt-in comparison before legacy output mutations. Use local routines for the Bayesian fit, condition history, support and correlated factors. Verify the component contribution map against the active estimator on small inputs. |
| `groupContribution/new/identifyTrainingMoieties.m` | New adapter for validated training mappings, graph decomposition, direct cover certificate, signed coordinates and frozen assignment. Preserve the existing topology implementation and its diagnostics. |
| `experimentalDesign/compareThermoPredictions.m` | New entry point for reconciling snapshot observations, constructing independent splits, rebuilding training-only representations and fitting comparisons. Separate reproduction, assessment and design fits. |
| `experimentalDesign/rankThermoCalculations.m` | New entry point for target and candidate eligibility, two sequential rankings, overlap, sensitivity, coverage and export. Consume immutable fitted factors. |

Use `testCreateGroupIncidenceMatrix.m`, `testAutoFragment.m`, `testComponentContribution.m`, `testIdentifyTrainingMoieties.m`, `testCompareThermoPredictions.m` and `testRankThermoCalculations.m` in the test directory above. Reuse `trainingModel/Transform.m`, the existing loader, topology functions and solver interfaces read-only. Exclude wrapper repairs, `priorityKeqMeasurement.m`, data curation, mapping generation, quantum computations, changes to builds, `external/`, `deprecated/`, `binary/` and retired directories.

## Delivery sequence

1. **US1, smallest independent release.** Characterise the current estimator, add two-radius saved and fresh groups and compare using the same estimator. The first release stops before estimation code changes.
2. **US2.** Verify the chemical target, transformations and uncertainty on matched evidence. Keep historical component contribution uncertainty available. Supply distinct correlated factors for prospective ranking. Withhold scores lacking credible error support.
3. **US3.** Validate conserved and reacting moieties on the training network. Establish signed reconstruction before assigning energy contributions. Compare full changes, moieties and the two fragment combinations. Preserve fragment-only results if mapping fails.
4. **US4.** Evaluate on grouped holdouts, freeze declared design fits and rank only eligible Recon3D targets. Report exact-information upper bounds, assumed errors, disagreement and gain after reuse of shared species. Stop at 100 per list or earlier with reasons. Validate on independent small examples before the network run.

## Complexity Tracking

No constitutional exception requested. Separate entry points are necessary for the training graph, split-aware evaluation and independent experimental design. The existing estimator remains callable without any of them. The main scientific risks are the unresolved bond incidence comparison, limited common support and reference-dependent formation energies. Track their effects through explicit eligibility and sensitivity reports.
