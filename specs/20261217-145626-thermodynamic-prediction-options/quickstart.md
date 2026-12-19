# Validation guide

[Plan](plan.md) · [Interfaces](contracts/thermodynamics.md) · [Acceptance cases](spec.md)

See the [implementation review](implementation-review.md) for the recorded results, eligibility limits and unresolved checks. The network reports and replay inputs are local, regenerable artifacts.

## Check the active worktree

Start at the root of `20261217-145626-thermodynamic-prediction-options`. Verify the worktree and dependencies before opening MATLAB.

```sh
git branch --show-current
git submodule status -- test/models
sha256sum test/models/mat/Recon3D_301.mat
```

Match the submodule and file hashes in [the population audit](research.md) before the network check. A leading minus sign means the model submodule is uninitialised here. Use the same pinned revision for integration. The small hand-built tests can proceed independently. Do not mix function paths from another worktree. Run the existing agent-mode setup in a clean, configured MATLAB session. Inspect `which -all` for `createGroupIncidenceMatrix`, `autoFragment`, `componentContribution`, `Transform`, `prepareTest` and `getDistributedModel`. Resolve the first and third to their `new/` implementations. Keep a diary in a fresh run directory and record solver and environment versions.

## Reproduce the population check

From a configured root with the distributed model available, the following read-only calculation checks the denominator. The two example identifiers are `1a_24_25VITD2Hm` with seven participants and `4HBZCOAFm` with eight.

```matlab
initCobraToolbox(false,'agent')
model = getDistributedModel('Recon3D_301.mat');
assert(isequal(size(model.S),[8399 13543]))
assert(numel(unique(model.mets)) == size(model.S,1))
assert(all(isfinite(nonzeros(model.S))))
participantCount = full(sum(model.S ~= 0,1));
sizeEligible = participantCount >= 1 & participantCount <= 7;
bothSides = any(model.S < 0,1) & any(model.S > 0,1);
assert(isequal([nnz(sizeEligible),nnz(participantCount > 7), ...
    nnz(participantCount == 7),nnz(participantCount == 8), ...
    nnz(sizeEligible & bothSides)],[13145 398 1022 68 11253]))
```

Apply the limit before any alias, proton or cofactor processing. A coefficient of two counts once. Two compartment identifiers count twice. A repeated term that cancels completely counts zero. Apply subsequent chemical, mapping and fit checks independently. The four-variant run reported five source columns representing two distinct equations after these later checks.

## Verify the first slice

Run the selected test from the worktree root. Record the pre-change baseline, the expected failure for a new option and then the successful run. Use a fresh run directory for each invocation.

```sh
mkdir -p results/thermo
run_dir=$(mktemp -d results/thermo/groups.XXXXXXXX)
matlab -batch "diary('$run_dir/matlab.log'), initCobraToolbox(false,'agent'), run('test/verifiedTests/analysis/testThermo/testCreateGroupIncidenceMatrix.m')"
```

Use the same invocation pattern for the tests below. Check the process status and diary. Retain the original MATLAB stack on failure. A recorded prerequisite skip leaves that behaviour unverified.

1. `testCreateGroupIncidenceMatrix.m` exercises precomputed counts without chemistry software, radius collisions, row mapping, option conflicts and old behaviour including the explicit manual warning. Confirm no writes to saved groups, bounds or fluxes. Repeat after reordering identities and rebuilding.
2. `testAutoFragment.m` checks actual heavy-atom counts, stereo and charge with the configured Python and RDKit. Check known molecule cases against fixed counts. Confirm missing chemistry yields an actionable error only on the fresh path. No network or new clone.
3. `testComponentContribution.m` first compares a tiny supported example with positive residual degrees of freedom with the current estimator on equivalent hand-built counts. Use `debug=true` on a copy. Compare groups, target order, energy, masks and uncertainties. Check the original model and constraints for equality. Stop here for the first slice.
4. Separately reproduce the two pinned Wang vocabularies when available. Expect 1,643 radius-specific labels and 143 shared strings. Do not make a local third-party snapshot a prerequisite for the small continuous integration tests.

## Verify subsequent slices in order

- **Estimation.** Extend `testComponentContribution.m` with independent dense reference calculations, rank deficiency, missing and prior-only directions, reversals, cycles, condition conversions and fit failures. Run the existing `testTransform.m`. Require SC-003 accuracy and compare fitted and predictive uncertainty separately. Validate both the current diagonal result and the new correlated factors. Report reproduction on 4,001 records separately.
- **Moieties.** Use `testIdentifyTrainingMoieties.m`, then the existing `test/verifiedTests/analysis/testReactingMoieties/testConservedReactingMoieties.m` with its prerequisites. Enumerate the tiny binary cover independently. Recheck all three direct covers, reconstruction and negative cases, then run joint-fit assertions. Report the published, direct and Toolbox incidences individually. Do not infer identity from equal cover sizes.
- **Evidence.** Use `testCompareThermoPredictions.m` on related studies, corrections and reversed equations. Recheck train-only transformations with perturbed held-out values. Reconcile all source counts, the 214-record cancellation pilot, provenance and excluded structures. Report paired grouped confidence limits and coverage even if performance is inconclusive.
- **Ranking.** Use `testRankThermoCalculations.m` on the seven/eight boundary and the independent three-target example. Require order A, C, B with gains 16.29, 4 and 1.71 (kJ/mol)² for all permutations under exact information. With independent error equal to the initial standard deviation expect A, B, C. Check dense block conditioning, shortfalls, two 100-row outputs, stable ties and repeated calculations. Run the network audit above before attempting full-scale selection.
- **Integration.** Match versioned input hashes. Run the comparison and design twice with reordered inputs. Compare target counts after each filter, ranked identifiers, numerical gains, output schemas, runtime and peak memory. Verify that every ranked species belongs to a qualified equation. Reconcile the remaining uncertainty after the two sequences together. Run the relevant `test/testAll.m` selection and review continuous integration results before closeout.

Record passed, failed, skipped and unverified checks separately in the implementation receipt. Preserve unresolved data and software limitations. No computation from the collaborator is required for these checks.

## Recheck the implementation

After initialising the Toolbox in MATLAB, with the selected paths above, run the focused test harness. The chemistry bridge uses the Python interpreter configured by `pyenv` as a separate process. RDKit must be importable there for fresh fragmentation. The bridge uses a JVM and transient JSON files. Supplied validated group snapshots bypass the bridge.

```matlab
thRunFilter = 'testThermo/test(AutoFragment|CreateGroupIncidenceMatrix|ComponentContribution|IdentifyTrainingMoieties|CompareThermoPredictions|RankThermoCalculations|Transform)\.m$';
[thResults, thTable] = runTestSuite(thRunFilter);
disp(thTable)
assert(numel(thResults) == 7 && all([thResults.passed]))
```

Run `testConservedReactingMoieties.m` separately with the pinned distributed model and a mixed integer linear programming solver available. For runnable minimal examples of model alignment, group snapshots, variant requests and both report types see the scripts in `test/verifiedTests/analysis/testThermo/`.

## Replay the local Recon3D selection

The December 2026 run saved its model, frozen prediction factors and ranking parameters locally. From this worktree root, replay the selection without refitting, exporting or running quantum chemistry. In a new checkout the local results directory must first be regenerated from validated inputs as described in [the contract](contracts/thermodynamics.md).

```matlab
base = fullfile('results','thermo','recon3d-20261217-consensus');
snapshot = load(fullfile(base,'replay.mat'));
[metabolites, reactions, coverage] = rankThermoCalculations( ...
    snapshot.thReplayModel, snapshot.thReplayFits(1:4), snapshot.thReplayParams);
assert(height(metabolites) == 6 && height(reactions) == 2)
disp(metabolites(:,{'rank','id','score'}))
disp(reactions(:,{'rank','source','score'}))
```

Compare these to `metabolites.tsv` and `reactions.tsv` in the same directory. Check `coverage.tsv` for each original column, `manifest.json` for scenario and run metadata and the linked fit manifest for its observation digest. The replay verifies selection conditional on the saved fits. It does not recompute the structure screen or repeat the independent evaluation.
