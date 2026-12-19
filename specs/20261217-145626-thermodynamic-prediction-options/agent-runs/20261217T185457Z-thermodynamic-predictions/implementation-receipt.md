# Implementation receipt

## Prompt

`$speckit-implement all`, confirmed with `Speckit-implement`. Implement T001–T043 as options in the existing thermodynamics workflow. Rank up to 100 formation and 100 reaction calculations for Recon3D using at most seven distinct participants across both sides.

## Final response

Implemented all 43 tasks and committed the [implementation receipt](/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox-thermodynamics/specs/20261217-145626-thermodynamic-prediction-options/agent-runs/20261217T185457Z-thermodynamic-predictions/implementation-receipt.md) with the code and tests on the [thermodynamics branch](/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox-thermodynamics). The existing defaults remain intact. Two-radius dGPredictor groups, Bayesian ridge and Rahou reacting moieties are opt-in. Manual grouping remains available with a deprecation warning.

**Recon3D supported [6 formation calculations](/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox-thermodynamics/results/thermo/recon3d-20261217-consensus/metabolites.tsv) and [2 reaction calculations](/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox-thermodynamics/results/thermo/recon3d-20261217-consensus/reactions.tsv) across all four variants.** Adenosine ranked first for formation energy. AMP hydrolysis ranked first for reaction energy, followed by enolase. Under the exact-information assumption, both reactions add no further precision once all six formation energies are known.

The seven-participant rule retained 13,145 reactions. Structure, mapping and reference-state checks limited the final lists. The fragment-only comparison yielded 14 metabolites and 10 reactions. The 100-by-100 test passed on synthetic data.

Seven focused MATLAB tests and the existing reacting-moiety test passed. The saved inputs reproduced both rankings exactly. **Improved accuracy remains unproven.** Full continuous integration and line coverage are unverified.

[Implementation review](/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox-thermodynamics/specs/20261217-145626-thermodynamic-prediction-options/implementation-review.md) · [Coverage by reaction](/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox-thermodynamics/results/thermo/recon3d-20261217-consensus/coverage.tsv) · [Replay instructions](/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox-thermodynamics/specs/20261217-145626-thermodynamic-prediction-options/quickstart.md)

Gate 3 closeout is awaiting your decision. I recommend a follow-up to expand validated mappings and formation references.

## Diff summary

- `.specify/feature.json` — select the dedicated feature.
- `CLAUDE.md` — update the managed plan pointer.
- `src/analysis/thermo/groupContribution/new/createGroupIncidenceMatrix.m` — add optional two-radius groups, validation, provenance and manual warning.
- `src/analysis/thermo/groupContribution/wang/autoFragment.m` — run the optional configured Python bridge and report per-record status.
- `src/analysis/thermo/groupContribution/wang/autofragment.py` — support the bundled batch counter and remove unused pandas.
- `src/analysis/thermo/componentContribution/new/componentContribution.m` — add opt-in estimates, uncertainty factors, transformations and mapped designs.
- `src/analysis/thermo/groupContribution/new/identifyTrainingMoieties.m` — verify training maps, signed changes and minimum covers.
- `src/analysis/thermo/experimentalDesign/compareThermoPredictions.m` — group evidence, compare estimators and freeze design predictions.
- `src/analysis/thermo/experimentalDesign/rankThermoCalculations.m` — filter and rank targets, condition on previous selections and export results.
- `test/verifiedTests/analysis/testThermo/testCreateGroupIncidenceMatrix.m` — check legacy and new group assembly, reuse and failures.
- `test/verifiedTests/analysis/testThermo/testAutoFragment.m` — check heavy atoms, radii, stereo and bridge failures.
- `test/verifiedTests/analysis/testThermo/testComponentContribution.m` — verify estimates, covariance, transformations, mapped effects and legacy invariants.
- `test/verifiedTests/analysis/testThermo/testIdentifyTrainingMoieties.m` — check graph, solver and reconstruction evidence.
- `test/verifiedTests/analysis/testThermo/testCompareThermoPredictions.m` — check grouping, exclusions, split isolation and reporting.
- `test/verifiedTests/analysis/testThermo/testRankThermoCalculations.m` — check eligibility, exact and noisy selection, overlap and shortfalls.
- `specs/20261217-145626-thermodynamic-prediction-options/tasks.md` — record T001–T043 and evidence.
- `specs/20261217-145626-thermodynamic-prediction-options/human-loop.md` — record approvals, changes and closeout status.
- `specs/20261217-145626-thermodynamic-prediction-options/implementation-review.md` — record results, eligibility, task coverage and verification limits.
- `specs/20261217-145626-thermodynamic-prediction-options/contracts/thermodynamics.md` — define the additive interfaces and report links.
- `specs/20261217-145626-thermodynamic-prediction-options/quickstart.md` — provide validation and replay instructions.
- `specs/20261217-145626-thermodynamic-prediction-options/data-model.md` — specify predictors, propagated uncertainty and selection.
- `specs/20261217-145626-thermodynamic-prediction-options/checklists/requirements.md` — reconcile requirements with evidence.
- `specs/20261217-145626-thermodynamic-prediction-options/checklists/thermodynamics.md` — reconcile scientific checks with evidence.
- `specs/20261217-145626-thermodynamic-prediction-options/plan.md` — record the bounded implementation plan.
- `specs/20261217-145626-thermodynamic-prediction-options/agent-runs/20261217T185457Z-thermodynamic-predictions/implementation-receipt.md` — record this implementation run.
- `specs/20261217-145626-thermodynamic-prediction-options/research.md` — pin evidence, numerical examples and source audits.
- `specs/20261217-145626-thermodynamic-prediction-options/spec.md` — define approved behaviour and acceptance criteria.

## Tests

MATLAB R2026a Update 3, with the working copy first on the path. Focused harness and replay commands included

```matlab
thRunFilter = 'testThermo/test(AutoFragment|CreateGroupIncidenceMatrix|ComponentContribution|IdentifyTrainingMoieties|CompareThermoPredictions|RankThermoCalculations|Transform)\.m$';
[thResults, thTable] = runTestSuite(thRunFilter);
run('test/verifiedTests/analysis/testReactingMoieties/testConservedReactingMoieties.m')
thReplay = load('results/thermo/recon3d-20261217-consensus/replay.mat');
[thM2,thR2,thCov2] = rankThermoCalculations(thReplay.thReplayModel, ...
    thReplay.thReplayFits(1:4),thReplay.thReplayParams);
assert(isequaln(ThAllMet,thM2) && isequaln(ThAllRxn,thR2))
```

Seven focused scripts passed without skips. The existing reacting-moiety script passed separately. The mapped cover returned `stat=1`, `origStat=OPTIMAL`, maximum residual 2.2204e-16 bond-order units. Wang reproduction, direct conditioning, reordered rankings, export hashes and exact replay passed. See the [implementation review](../../implementation-review.md) for the numerical checks, exclusions and diagnostics.

## Unresolved issues

- Limited reference states, structural identity and training maps. The six published bonds, seven mapped pairs and ten incidence rows remain separately identified.
- Paired assessment is inconclusive. The prospective scores are conditional on fixed fits. No collaborator calculations were used.
- Local selection only. Full continuous integration, line coverage, external legacy preparation paths and larger mapped validation remain unverified. Embedded Python was unavailable. The configured interpreter worked separately.
