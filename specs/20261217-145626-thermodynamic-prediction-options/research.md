# Research decisions for optional thermodynamic predictions

17 December 2026 · [Specification](spec.md) · [Plan](plan.md) · COBRA Toolbox revision `513df9744`

## 1. Recon3D population

**Decision.** Count distinct nonzero rows of the supplied net stoichiometric column, across both sides, before removing cofactors, merging aliases, converting reference states or applying eligibility masks. Combine repeated terms with identical model identifiers first. Use an inclusive threshold of seven. Require valid distinct row identifiers and finite coefficients. Count water, protons and compartment-specific identifiers if present. Neither reaction direction nor nonzero coefficient magnitude affects membership. Do not apply this cut to training equations.

**Why.** The user explicitly chose distinct participants. A coefficient sum would count two copies twice. A reactant-only count could change on reversal. Grouping by uncharged structure would obscure the original equation. Report this measure as `participantCount`.

**Reproduction evidence.** Both a read-only MATLAB calculation and an independent sparse-column count gave the following results on variable `Recon3D` from `test/models/mat/Recon3D_301.mat`, submodule `75c070d01e16b3adfa764e9b090e7b3c85a04751`. File SHA-256 is `53ebac3f4e758746871bbd96d9c81661adc4c46c9060d4d014f2b778034b9dbc`. The file was read from the populated checkout of this same submodule revision. The linked worktree has an uninitialised model submodule.

| Stage | Retained | Excluded at stage |
| --- | ---: | ---: |
| Input, 8,399 distinct metabolite rows | 13,543 | 0 |
| One to seven participants | 13,145 | 398 |
| Both negative and positive coefficients | 11,253 | 1,892 |

The counts for one through eight participants are 1,892, 2,560, 586, 3,289, 2,485, 1,311, 1,022 and 68. No empty columns occurred. `1a_24_25VITD2Hm` passes the size test with seven. `4HBZCOAFm` fails with eight. Further internality, transport, balance, identity, atom mapping, duplication and uncertainty checks are still required. These counts establish no final coverage or rankings.

## 2. Extend the group builder before changing the estimator

**Decision.** Extend [createGroupIncidenceMatrix](../../src/analysis/thermo/groupContribution/new/createGroupIncidenceMatrix.m) at its fragmentation selector. Preserve existing `abinito`, `manual`, radius and saved-data paths. Use the existing [autoFragment](../../src/analysis/thermo/groupContribution/wang/autoFragment.m) bridge with an explicit mode for [the shipped counter](../../src/analysis/thermo/groupContribution/wang/autofragment.py). Add the new mode before any legacy path, name-only cache or environment initialisation. Read the local Python module by verified file origin. The bundled counter already uses the centre when the requested shell is empty. Exclude ordinary hydrogen centres and reject unresolved isotopic conventions. Record canonical isomeric fragments with each radius. Remove the unused pandas import only if the new bridge reuses that file.

**Why.** The current radius loop combines dictionaries by fragment text and the existing regularisation path can identify equal counts across species. The first would collapse the 143 strings present at both radii. The second risks losing the very isomers under investigation. Use stable training identities and an explicit map. Preserve original rows in the result. A new clone or a global replacement of the current code would introduce unnecessary dependencies.

**Chemistry settings.** Use sanitised InChI input for the selected microspecies, explicit charge and stereo checks, ordinary attached hydrogen removal, one centre per heavy atom, bond radii 1 and 2, exact-radius edges, canonical isomeric fragment text, no additional recanonicalisation. Retain the centre for a valid empty shell. Validate the installed chemistry version with water, a small chain, repeated groups, a charged pair and a stereocentre. The bundled utility's general SMILES file writer and its broad exception handler are outside this route. No automatic environment installation. Saved counts must work without the bridge.

## 3. Distinguish estimation, reproduction and evaluation

**Decision.** Keep the three-argument [componentContribution](../../src/analysis/thermo/componentContribution/new/componentContribution.m) and add a guarded option. First pass the new group matrix to the current estimator on a copy. Then compare a zero-intercept Bayesian model on the identical evidence. Use the active `new/` signatures directly. The existing `addThermoToModel` call uses a different estimator signature, and `prepareTrainingData` calls the transform with a different argument order from the active definition. Neither wrapper is a safe entry point for this change.

**Evidence.** [Wang et al.](https://doi.org/10.1371/journal.pcbi.1009448) and the [pinned fitting code](https://github.com/maranasgroup/dGPredictor/blob/03733080fb4bc4068277cf318624fa4740dd3826/model_gen.py) govern reproduction. The [compact matrix](https://github.com/maranasgroup/dGPredictor/blob/03733080fb4bc4068277cf318624fa4740dd3826/data/Train_comb_NN_model.mat) has Git blob `e9ec61403c038a3d8e79ac1ab7fa75d6cf6d232e`. Retain both 44-column compound-indicator blocks for this comparison only. The exploration obtained 9.5989 (kJ/mol)² on 4,001 rows and 12.0407 after removing those blocks. Single-radius discrepancies remain open. No benchmark accuracy follows from a training fit.

**Alternative.** Replacing the default with ridge would confound estimator effects with group construction. Applying solution-condition corrections to a transformed response twice would change the prediction target.

## 4. Reacting moieties

**Decision.** Reuse the [transition graph](../../src/analysis/topology/reactingMoieties/buildAtomAndBondTransitionMultigraph.m), [conserved decomposition](../../src/analysis/topology/reactingMoieties/identifyConservedReactingMoieties.m) and [bond event tables](../../src/analysis/topology/reactingMoieties/identifyConservedReactingSubgraphs.m). Validate original stoichiometry and protons before the RXN reader. Process only matched files on a disposable submodel with aligned species and reaction names. Skip graph construction for an empty match. Contract atom-transition components as in [Rahou et al.](https://doi.org/10.1016/j.jtbi.2025.112348). Retain direct signed before/after changes and their binary incidence separately.

**Why.** The existing cover uses transitions touching bond endpoints. Its selected variables alone provide no optimality certificate for the changed-bond problem. The article shows six bonds, the local direct comparison seven pairs, and the Toolbox ten incidence rows. All allow a size-two cover. This agreement does not resolve the incidence discrepancy. Use the validated direct cover for the numerical example only. Inspect atom permutations, hydrogen pairing and reaction orientation before any transfer. The signed reference decomposition is a proposed predictor.

**Solver choice and configuration.** Use the [COBRA mixed-integer interface](../../src/base/solvers/solveCobraMILP.m) with the user's configured solver. The pilot has seven rows and three binary columns. Use sparse binary incidence, unit objective, lower bound zero, upper bound one, greater-than-or-equal rows with unit right-hand side and minimisation. No large constants, dense conversions or continuous surrogate. The [parameter list](../../src/base/solvers/param/getCobraSolverParamsOptionsForType.m) and [defaults](../../src/base/solvers/param/getCobraSolverParams.m) specify the following.

| Setting | Default at inspected revision | Decision |
| --- | --- | --- |
| `solver`, `problemType` | Configured backend, MILP | No vendor calls or global changes. Capture effective settings and raw status. |
| `feasTol`, `optTol` | 1e-6 each | Keep for unit-scale rows. Independently validate rounded binary coverage exactly. |
| `intTol` | 1e-12 | Record effective tolerance. Refuse nonintegral incumbents beyond the effective tolerance capped at 1e-6. |
| `relMipGapTol`, `absMipGapTol` | 1e-12 each | Request zero relative gap and absolute gap strictly below one objective unit. Retain the smaller default absolute tolerance. Require proven optimality before declaring a minimum. |
| `timeLimit` | 1e36 | Honour any stricter user budget. Cap new cover solves at 300 seconds per partition where supported. Treat timeouts as unresolved. |
| `printLevel`, `debug`, `saveInput`, `logFile` | 0, 0, empty, empty | Bounded summary, opt-in diagnostics in the run folder. No routine solver dumps. |

Check effective values after toolbox overrides. Record `stat`, `origStat`, objective, gap or bound when available, unrounded integrality residual, coverage and solve time. Enumerate the tiny pilot independently. On production ties use sorted identifiers and a recorded optimum. If the solver cannot guarantee a reproducible selection, fix the optimum cardinality and choose the lexicographically first feasible set by ordered binary fixing within the shared solve budget. Withhold an unverified fit. The conserved-only path and arithmetic checks need no solver.

## 5. Prospective design without computed quantum energies

**Decision.** Use a fixed common set of reaction predictions and the joint error factors in [the numerical design](data-model.md). Recompute marginal benefits after each selection. Evaluate noisy calculations with both independent and shared-species errors. Preserve the supplied models.

**Why.** Current component contribution constructs a diagonal formation covariance and includes an assigned variance for unconstrained groups. A downstream reaction mask zeros means but a later uncertainty calculation uses the original covariance. Use explicit exclusion masks. Keep the legacy calculation unchanged and label any diagonal approximation. A propagation model for the fitted estimator must include a defensible observation covariance and reference convention. Exclude unsupported directions with reasons. The default method remains a comparator. Its assigned variance cannot decide the priority of a calculation.

**Alternatives.** Sorting marginal standard deviations ignores the effect on other reactions. Adding two separate list totals double counts shared information. The [existing equilibrium prioritiser](../../src/analysis/thermo/experimentalDesign/priorityKeqMeasurement.m) counts missing equilibrium evidence and plots results. Its [test](../../test/verifiedTests/analysis/testThermo/testPriorityKeqMeasurement.m) records known failures. Leave it intact. Reuse its experimental-design location and the existing thermodynamic outputs for the new calculation lists.

## 6. Versioned evidence

The original exploration `specs/20261217-124940-quantum-thermodynamics-exploration` is local to the other worktree. Its `research.md`, `moieties.md`, `opentecr.md` and `structures.md` are evidence notes, never runtime inputs by fixed path. The current training cache SHA-256 is `7bf1514146c20af89083a0976e1a841707adea9cbca5239d5e4a496e123a5bf8`. The December 2026 structure manifest SHA-256 is `13d4e79f7b9ca331f3c0864aeee6b6e8ff58f075bb60831075dbc67f18c2291b`. CTF revision `53bb0eb6097aea52b5f3e9f19898ce7b325568d4` supplied candidate atom maps. The 212 candidate matches to 454 training equations are an audit of training data. They are not coverage estimates for Recon3D.

Preserve the 115 unresolved names and 341 provisional files in the audit. Correct identity ambiguities before admitting structures. The isocitrate fixture lacks specified stereochemistry. Report an explicit omission if a snapshot, licence or reference state prevents use. Never distribute the private proposal, publisher copies or third-party raw datasets with an implementation.
