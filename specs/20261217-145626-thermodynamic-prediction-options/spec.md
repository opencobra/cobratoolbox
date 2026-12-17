# Feature Specification — Thermodynamic prediction options

**Feature Branch** `20261217-145626-thermodynamic-prediction-options`

**Created** 2026-12-17 · **Status** [Accepted and closed at Gate 3](human-loop.md) on 2026-12-17

**Input** “now mature this into a new feature. build on the existing code, e.g. with new options, rather than replacing it.”

A modeller should be able to rerun an existing analysis, change only how molecular groups are identified, then change only the estimator. On mapped reactions the modeller should also be able to measure what reacting moieties contribute. The deliverable is an optional prediction with its uncertainty, evidence and limits. A change to reaction bounds or to the default estimator requires a separate decision.

The discussion draft *Predicting reaction Gibbs energies*, especially **Conserved and reacting moieties** and **How reacting moieties enter the prediction**, motivates the feature. [Wang et al.](https://doi.org/10.1371/journal.pcbi.1009448) supply the fragment model. [Rahou et al.](https://doi.org/10.1016/j.jtbi.2025.112348) supply the structural definition of reacting moieties. The fitted moiety contributions are a proposed extension.

The fourth outcome is a pair of ranked calculation lists for Peter Coveney’s team. We can estimate their value before any new energies are available. Actual quantum calculations, calibration and integration of returned energies are deferred.

## Clarifications

### Session 2026-12-17

- **What can be delivered before the calculations arrive?** Retain the first three capabilities. Rank the top 100 metabolites and the top 100 reactions for Gibbs energy calculations. Defer fitting to the new quantum results.

- **Which network and limit apply?** Begin with Recon3D. “At most 7 distinct participating metabolites across both sides” is the inclusive limit for ranking.

## User Scenarios & Testing

### User Story 1 — Change the groups and keep the estimator (Priority P1)

A modeller wants to use automatic groups from one and two bonds away from each atom in the existing component contribution workflow.

**Why this priority** — This is the smallest useful change. It offers an immediate comparison and preserves the baseline for every subsequent experiment.

**Independent test** — Compare a small training and target pair with saved legacy results and independently counted environments. Include repeated environments, an identical fragment at both radii, water, stereoisomers and two compartments.

**Acceptance scenarios**

1. **A01** Given an existing analysis, when options are omitted or existing choices are repeated, then outputs, ordering, masks, errors and numerical tolerances are preserved. Explicit manual identification alone adds one migration warning per request.
2. **A02** Given the same reaction model, when two-radius groups are selected, then both counts remain identifiable, each target maps back to its original identity, and component contribution uses those groups with its current estimator.
3. **A03** Given validated saved counts, when structure tools are unavailable, then reuse yields the same new-mode counts. A mismatched cache or incompatible option fails with a reason before fitting. No method is silently substituted.

### User Story 2 — Compare estimates and their uncertainty (Priority P2)

A scientist wants to compare the combined linear dGPredictor model with component contribution using identical groups, training observations and target conditions.

**Why this priority** — Pooling a change of estimator with a change of descriptors would obscure which change helped.

**Independent test** — Supply fixed counts, a small reference fit, a reverse pair, a closed cycle and targets with unseen or cancelling environments. No atom maps or quantum results are needed.

**Acceptance scenarios**

1. **A04** Given fixed evidence, when switching estimators, then the original component contribution result is recoverable. The alternative gives a separately labelled mean, uncertainty of the fitted mean and predictive uncertainty for a new observation.
2. **A05** Given reversed reactions, a closed cycle and a change of solution conditions, when obtaining estimates, then signs reverse, uncertainties are invariant to reversal, cycles close at common conditions and each biochemical correction is applied once.
3. **A06** Given unsupported or cancelling descriptors, missing structures, masked reactions or an unsuccessful fit, when reviewing the output, then each affected result carries its own reason. No placeholder is treated as an observed equilibrium or directionality constraint.

### User Story 3 — Learn from reacting moieties (Priority P2)

A curator wants to see which bonds change together. A modeller wants those changes to contribute to the energy estimate even when the fragment counts cancel.

**Why this priority** — Five of the seven zero-change equations in the reference comparison show structural differences. The other two need distinct tautomer structures.

**Independent test** — Start with the existing three mapped aconitase equations and a small case in which two-radius fragment counts cancel while a validated reacting moiety changes. Include a cover that misses an independent signed change.

**Acceptance scenarios**

1. **A07** Given mapped training reactions, when identifying moieties, then conserved counts balance and the transitions recover stoichiometry. Each reacting moiety is the set of changing bonds associated with a reaction in a verified minimum cover. Overlap, alternative covers and the mapping source remain inspectable.
2. **A08** Given a verified cover, when fitting the moiety-only or joint model, then each reacting moiety has a fitted contribution applied with a signed weight. For the cancellation example a supported change can contribute a nonzero estimate. A reversal negates the weights and energy, and a cycle closes.
3. **A09** Given ambiguous maps, an unresolved cover or incomplete reconstruction, when requesting mapped results, then the report identifies the affected reactions, disagreement and lost coverage. The independent fragment comparison remains available.

### User Story 4 — Choose 100 metabolites and 100 reactions for calculation (Priority P3)

A modeller wants two ranked lists for Peter Coveney’s team. One requests standard Gibbs energies of formation for 100 distinct metabolites in specified chemical states. The other requests standard Gibbs energies of reaction for 100 distinct balanced reactions. Each rank answers which additional calculation would most reduce uncertainty in predictions across the target network.

**Why this priority** — The fitted variants supply the information needed for prospective design. A completed quantum calculation is unnecessary for estimating the potential benefit of the next one.

**Independent test** — Start with supplied covariances, a shared reference state and three target reactions, two strongly correlated. Add a duplicate, a reversed reaction and one masked target. Also use a case with over 100 eligible candidates of each kind. No computed energy, cost estimate or response from the collaborator is required.

**Acceptance scenarios**

1. **A10** Given overlapping sources, when comparing methods, then the report traces every record to its source and disposition, rebuilds learned quantities within training partitions and compares models on common eligible cases. Results on the published training set and independent evaluations are separate.
2. **A11** Given the fitted variants and eligible targets, when prioritising metabolites, then the report ranks 100 unique chemical species by the additional benefit of learning their formation energies. It identifies the reference required for each calculation, records uncertainty reduction by variant and explains any shortfall.
3. **A12** Given the same starting fits, when prioritising reactions, then the report ranks 100 unique balanced equations by the additional benefit of learning their reaction energies. It includes signed stoichiometry, shared molecular inputs and the gain remaining after the metabolite list. Reversals and scaled copies occupy a single place.
4. **A13** Given a previously selected calculation, when selecting the next one, then the benefit reflects what is still uncertain. A redundant direction receives zero additional credit under exact information. The report shows sensitivity to assumed calculation errors and identifies proposals whose priority varies across methods or assumptions.
5. **A14** Given Recon3D, when defining the design population, then a net equation with seven distinct metabolites passes the size filter and one with eight fails. A repeated coefficient, scaling or reversal does not change the count. The same restriction applies to the ranking objective and both candidate pools.

### Edge Cases

- A molecule too small for a radius follows the reference centre convention. Missing, invalid and ambiguous molecules have separate outcomes. Equal counts never establish chemical identity.
- Empty evidence, conflicting settings or a nonconverged fit produce a named failure and leave the input and existing results intact. Partial coverage is reported per reaction. Empty overlap yields no comparison.
- A zero net change of a novel fragment differs from an unseen net change. A completely cancelling representation can yield an algebraic zero with zero fitted variance even when the chemistry remains unresolved.
- No changing bonds permits an empty cover. Failure to establish optimality or lack of a solver is a different outcome. A conserved-only result remains useful.
- Without a defined formation reference, an absolute molecular energy cannot be interpreted as a standard formation energy. Flag missing reference information and keep eligible reaction differences available. A free energy reference chosen only by numerical convention is insufficient.
- A zero masked uncertainty, a missing covariance and an exact constraint are different. Exclude masked, invalid or unsupported targets with reasons. Never use an artificial variance assigned to an unconstrained direction as evidence of high scientific value.
- When fewer than 100 distinct candidates have demonstrable benefit, return the shorter list with counts by exclusion reason. Never pad with duplicates, unknowns or zero-gain entries. Report an empty common target set explicitly.

## Requirements

### Functional Requirements

- **FR-001** Extend the existing group-building and prediction workflow with explicit choices. Preserve existing arguments, the one-bond automatic default, explicit radius semantics, manual capability, saved group interpretation, component contribution outputs, solver settings and file locations. Deprecate only explicit manual identification with one actionable warning and no removal date. No new prerequisite or warning applies to unchanged automatic calls.
- **FR-002** Identify overlapping environments per non-hydrogen atom at radii one and two. Keep radius, canonical stereo-aware identity, charge convention, multiplicity and deterministic order. Retain the source identity, state and compartment of every species. Report compound-specific indicators separately.
- **FR-003** Permit compatible precomputed counts. Validate species order, identities, version, settings, labels and counts. Keep prior caches intact. Report missing prerequisites, conflicting choices and invalid input without silent fallback or installing dependencies. Keep existing predictions, model stoichiometry, fluxes and bounds intact.
- **FR-004** Let users compare component contribution and Wang’s zero-intercept Bayesian ridge estimator on the same two-radius inputs. Estimate noise and coefficient precisions, record convergence and return uncertainties with their definitions. Preserve existing component contribution uncertainty and exclusion semantics. Label each estimate by method, source version, reaction and direction.
- **FR-005** Report chemical and requested transformed standard Gibbs energies separately in kJ/mol. Record reference species, temperature, pH, ionic strength, free magnesium convention, solvent and measured versus assumed conditions. Return both corrected and original quantities with the correction history. Correct once using compatible species data. Withhold an unsupported transformed value while retaining any valid chemical result. Allow temperature adjustment only with a documented enthalpy, reference temperature and stated range of validity.
- **FR-006** Distinguish missing identity, excluded or masked reactions, zero net descriptors, unsupported net descriptors, extrapolation beyond training support and a failed fit. Retain prior uncertainty for unseen net changes. Withhold estimates for missing inputs and failed fits. Label a fully cancelling estimate as unresolved and report exclusions separately from measured zeros. Keep sign, ordering, cycle closure and uncertainty consistent. Avoid claims of unique formation energies from reaction differences alone.
- **FR-007** Use the existing atom and bond mapping analysis on unique, balanced, oriented training equations. Validate element, charge, stoichiometry, hydrogen, stereochemical and tautomer conventions. Preserve multiplicity, endpoint correspondence and before/after bond orders. Keep conserved counts, signed changes and binary coverage separate. Record the cover, optimality status and provenance. Retain every original observation with direction and conditions.
- **FR-008** For each selected reacting moiety use the signed bond-order change of its representative reaction as its reference. Express each reaction by minimum-norm least-squares weights on those references. Derive signed changes from a common species inventory, measure reconstruction residual and rank, and report sensitivity to alternative covers. A minimum cover alone establishes no basis for energies. Exclude unresolved maps and incomplete reconstructions from the primary moiety fit. Treat a maximum absolute residual above 0.0000000001 bond-order units as incomplete for the normalised integer fixtures. Record the tolerance before assessing any other scale. Retain diagnostic comparisons with full signed changes.
- **FR-009** Compare fragments, full signed changes and reacting moiety weights separately, and fragments combined with either mapped representation. Fit one energy contribution per selected moiety and include cross-covariance with fragment contributions in the joint uncertainty. Keep priors and training conditions comparable. Freeze the training definitions before assigning targets. Unmatched sites remain unsupported.
- **FR-010** Preserve the existing training snapshot. Accept separately versioned openTECR observations and amended records with links to their predecessors. Reconcile repeats, direction, scale, study, condition corrections and solvent before splitting. Require a traceable, validated molecular structure file for species admitted to the mapped comparison. Record every unresolved name or candidate mapping. Keep formation and half-reaction evidence outside the whole-reaction graph.
- **FR-011** Separate published-data reproduction from evaluation. Keep related studies, corrections, reversals, reaction families and shared calibration records together. Exclude the development pilot from final evaluation. Learn descriptors, covers, calibration and fitted quantities only from training data. Report paired errors, bias, uncertainty coverage, interval width, eligibility, exclusions and cost for identical eligible observations and coverage over the full population.
- **FR-012** Define a versioned target population and two candidate pools. Use the same fixed set of eligible, unique, balanced internal reaction predictions at stated conditions for all variants in the consensus. Draw candidate reactions and participating species from this network. Require resolved structures and a defined common formation reference for metabolite candidates. A reaction difference can be eligible even if the absolute formation reference is unavailable. Exclude transport, exchange, demand, artificial sinks, unresolved chemical states and masked estimates. Count aliases or copies of a metabolite in multiple compartments once when the chemical calculation is identical. Preserve their links to model identifiers. Distinguish stereoisomers, charge states, tautomers and reference conditions. Canonicalise equivalent reaction scale and orientation while retaining the requested direction.
- **FR-013** Rank the two pools separately from the same unmodified fits. Select the candidate with the largest expected additional reduction in total fitted reaction-energy variance at each step. Recompute the remaining gains after every hypothetical selection, up to 100 selections per pool. Weight distinct targets equally. Score each candidate by the equally weighted mean across variants of the marginal reduction divided by that variant’s initial total variance. Report absolute gains per variant as well. Cost and frequency can be reported separately and never determine the primary order. For the dimensionless consensus score, treat gains at or below $10^{-12}$ as negligible. Among positive gains above that threshold, take the smallest stable identifier within $10^{-12}$ of the largest score. Describe this as a sequential design with no claim of global optimality over all sets of 100.
- **FR-014** Keep routine diagnostics to a method and coverage summary. Provide per-record details, support flags, source versions, tolerances, solver outcome and residuals on request. Require a small reproducible check for each option before comparisons on published data.
- **FR-015** Cover the two-radius component contribution baseline, the Bayesian fragment estimate and the mapped reacting-moiety and joint variants. Retain the current default as a comparator. Preserve the estimator labels. For each variant use a documented, finite, positive semidefinite joint covariance for target predictions and candidate observables, conditional on existing training evidence. Use the full covariance or an equivalent factor representation. Explicitly label independence approximations and test their influence. An unsupported or zero-total variant must be identified, never silently dropped or assigned zero gain. Report variant-specific lists on broader eligible sets separately when common coverage is limited.
- **FR-016** In the absence of error data use the idealised reduction from an exact, reference-compatible calculation as an upper bound for a fixed fitted model. Repeat with assumed error standard deviations of half and one times the initial candidate standard deviation as sensitivity cases. Model shared species errors in reaction differences when the same calculation is reused. Disclose assumptions and rank changes. Do not invent calculation outcomes, alter means or update stored fits. Project out exact dependencies and reject inconsistent covariances. Show how much further uncertainty the reaction list could remove conditional on the metabolite list, accounting for shared calculations. Never sum the two standalone gains.
- **FR-017** Deliver two machine-readable ranked tables and a short coverage report. Each row gives rank, stable identifiers, name or signed equation, chemical state and reference, links to validated structures, initial uncertainty, incremental and cumulative benefit, variant-specific gains, error sensitivity and overlapping inputs. The report gives model and evidence versions, target and candidate counts, variant coverage, assumptions, ties, exclusions and remaining uncertainty after 10, 25, 50 and 100 selections or the last available rank. Include sufficient information to reproduce the order without access to any future calculation.
- **FR-018** Use Recon3D 3.01 as the initial ranking network. Before grouping aliases, count distinct model metabolite identifiers with nonzero net coefficients across both sides of each reaction. Retain at most seven, inclusive. Count a coefficient of any magnitude once. Include explicit water, protons and cofactors. Compartment-specific identifiers are distinct at this step. Combine repeated terms and omit exact net cancellations. Keep a reason for each exclusion. Apply all FR-012 eligibility rules as well. Limit ranked metabolite candidates to participants in eligible reactions. Keep training evidence independent of this size filter.

### Meaning of a ranking score

Consider one variant and $\nu$ eligible target reactions. Let $y\in\mathbb{R}^{\nu}$ be their uncertain fitted Gibbs energies and $\eta\in\mathbb{R}$ the result of a proposed calculation, all in kJ/mol. For a fixed fit, define $c\coloneqq\mathrm{Cov}(y,\eta)\in\mathbb{R}^{\nu}$ and $\alpha\coloneqq\mathrm{Var}(\eta)$ after conditioning on earlier selections. Include any assumed calculation error in this joint distribution. Under the linear Gaussian model, the decrease in summed target variance is $\delta\coloneqq c^{\mathsf T}\cdot c/\alpha$ for $\alpha>0$. A fully determined candidate adds zero. Only covariances enter this score, so it requires no new energy values.

Let $\beta>0$ denote the initial sum of target variances for this variant, in (kJ/mol)². Average $\delta/\beta$ across variants at each step. The denominator stays fixed throughout the list. A candidate with large uncertainty can have little value if it tells us little about the target reactions.

### Key Entities

| Entity | Identity and evidence |
| --- | --- |
| Reference species | Structure, charge, stereochemistry, state, compartment and provenance. A biochemical parent may have several species. |
| Observation | Signed equation, primary record, conditions, correction history and comparison partition. Repeats share structural analysis. |
| Descriptor | Radius and fragment identity, signed bond change or reacting moiety reference tied to one training network. |
| Prediction | Reaction, estimator, descriptor set, reference scale, mean, uncertainty, support and evidence version. |
| Calculation candidate | One reference-state formation energy or one balanced reaction difference, with links to the required molecular calculations. |
| Ranked selection | Candidate identity, rank in its own list, uncertainty removed given earlier selections, sensitivity and overlap with the other list. |

## Success Criteria

### Measurable Outcomes

- **SC-001** All existing comparison cases retain results within their established tolerances, with identical mappings, masks and constraints. Only an explicit manual request adds one warning. No automatic request invokes manual identification.
- **SC-002** On the pinned Wang lists, recover 1,643 radius-specific labels including 143 shared strings. Counts and mappings agree exactly under reordering. Incompatible saved inputs are rejected in all negative cases.
- **SC-003** For well-scaled small reference cases the means, standard deviations, reversals, common-condition cycle residuals and corrections agree within 0.000001 kJ/mol. Every unsupported example has its expected status. A published combined fit with both sets of 44 indicators rounds to 9.60 (kJ/mol)² training mean squared error over 4,001 rows.
- **SC-004** Account for 194 nonzero and 20 cancelling changes among the 214 reference records. Report a disposition for each of the seven distinct cancelling equations. A controlled example with zero fragment change and a nonzero fitted moiety contribution recovers its reference energy within the SC-003 tolerance.
- **SC-005** The aconitase fixture has two conserved moieties, exact integer conservation and stoichiometric reconstruction, and minimum cover size two. In the direct seven-pair analysis all three optimal pairs reconstruct signed changes with maximum absolute residual at most 0.0000000001 bond-order units. Report the six published bonds and ten Toolbox incidence rows separately until reconciled. A deliberately deficient cover must fail the reconstruction check.
- **SC-006** Account for 3,894 cached equilibrium observations over 454 equations, including 434 matched to Wang, and the 1,192 openTECR names in the December 2026 audit. Report all exclusions. No study or reaction group crosses partitions. Claim improved accuracy only if the upper bound of a paired 95% confidence interval for the change in mean absolute error (candidate minus baseline), resampling independent groups, is below zero. Inconclusive results are valid outcomes.
- **SC-007** With at least 100 eligible, independent positive-gain candidates in each pool, return exactly 100 distinct metabolite rows and 100 distinct reaction rows numbered consecutively. Reordering candidates, renaming aliases without changing canonical identities or reversing the source equations leaves the selections unchanged. On restricted inputs, account for every shortfall and exclusion. No external calculation or cost file is required.
- **SC-008** For three targets with variances 9, 9 and 4 in (kJ/mol)² and only the first two sharing covariance 8.1 in the same units, use one exact candidate per target. With identifiers A, B and C, the order is A, C, B. The incremental reductions in summed variance are 16.29, 4 and 1.71, respectively, within 0.000001 (kJ/mol)². All six candidate input orders must agree. At every step compare against all remaining candidates on the small case. The first choice leaves B less useful than C even though B initially tied for first.
- **SC-009** On small reference problems for each variant, sequential and joint conditioning agree within 0.000001 (kJ/mol)² for each selected prefix. Total variance never increases beyond that tolerance. Count exact duplicates and directions already determined by the metabolite set only once. With independent assumed error standard deviations equal to the initial target standard deviations, the SC-008 order becomes A, B, C. A missing reference, disallowed covariance or empty intersection gives an explicit status. Published predictions and fitted parameters remain unchanged.
- **SC-010** On the pinned Recon3D 3.01 model the size check alone retains 13,145 of 13,543 columns and excludes 398. Exactly 1,022 columns have seven participants and 68 have eight. Requiring both signs leaves 11,253 before the remaining scientific checks. Every ranked reaction must have at most seven participants and every ranked metabolite must link to an eligible reaction. Report all successive denominators.

## Assumptions

The first deliverable is the opt-in group choice and its component contribution comparison. The rankings require fitted uncertainty from the first three capabilities. Prospective scores describe expected precision under declared assumptions. They do not establish improved accuracy. Running quantum chemistry, fitting to Coveney’s future results, generating atom maps, modifying upstream databases, changing flux directionality and retiring legacy readers are outside this feature.

Keep the target model configurable. The first benchmark uses the Recon3D 3.01 snapshot from the existing aconitase test. The exact model version, target equations, coverage and error assumptions must accompany each ranking. Training evidence and the population whose prediction uncertainty is being reduced serve different roles.

The December 2026 audit is a fixed reproduction reference. CTF supplies candidate structures and mappings. A candidate needs independent identity checks. Incomplete coverage is an outcome to report. The evaluation uses available compatible records and does not assume all proposed structures, maps or measurements already exist.

## Traceability

The paths below are existing integration points for planning. Test names are proposed unless already present. They describe future acceptance evidence. The first independent check uses saved counts and needs neither atom maps nor quantum calculations.

Under `src/analysis/`, **Groups** denotes `thermo/groupContribution/new/createGroupIncidenceMatrix`, **Fragments** denotes `thermo/groupContribution/wang/autoFragment`, **Estimate** denotes `thermo/componentContribution/new/componentContribution`, **Conditions** denotes `thermo/trainingModel/Transform` and **Moieties** denotes `topology/reactingMoieties/identifyConservedReactingMoieties` together with `identifyConservedReactingSubgraphs` in the same folder. Experimental design refers to the `thermo/experimentalDesign/` area. The existing equilibrium measurement routine has documented failures and is excluded from ranking acceptance evidence. Tests are under `test/verifiedTests/analysis/testThermo/` unless stated.

| Acceptance criterion | Discharging test or evidence | Existing function under test or integration point |
| --- | --- | --- |
| A01 · FR-001 · SC-001 | testCreateGroupIncidenceMatrix and testComponentContribution | Groups, Estimate |
| A02 · FR-002 · SC-002 | testAutoFragment and testCreateGroupIncidenceMatrix | Fragments, Groups |
| A03 · FR-003 · SC-001, SC-002 | testCreateGroupIncidenceMatrix with saved counts | Groups |
| A04 · FR-004 · SC-003 | testComponentContribution and pinned combined fit | Estimate |
| A05 · FR-005 · SC-003 | testTransform and testComponentContribution | Conditions, Estimate |
| A06 · FR-006, FR-014 · SC-001, SC-003 | testComponentContribution support cases | Estimate |
| A07 · FR-007 · SC-005 | testReactingMoieties/testConservedReactingMoieties and the three-equation audit | Moieties |
| A08 · FR-008, FR-009 · SC-004, SC-005 | testComponentContribution with signed moiety weights | Moieties, Estimate |
| A09 · FR-007, FR-008, FR-014 · SC-004, SC-005 | testCreateGroupIncidenceMatrix with missing maps and deficient cover | Groups, Moieties |
| A10 · FR-010, FR-011 · SC-006 | Frozen observation and structure audit, paired comparison report | thermo/trainingModel/new/loadTrainingData, Groups, Estimate |
| A11 · FR-012, FR-013, FR-017 · SC-007 | Formation-reference, identity, coverage and 100-species selection examples | Estimate, Groups and experimental design |
| A12 · FR-012, FR-013, FR-016, FR-017 · SC-007, SC-009 | Balanced-equation, reversal and 100-reaction selection examples | Estimate, Moieties and experimental design |
| A13 · FR-013, FR-015, FR-016 · SC-008, SC-009 | Independent covariance calculation, overlap and error-sensitivity examples | Estimate and experimental design |
| A14 · FR-012, FR-018 · SC-010 | Seven/eight boundary, scaling, reversal, empty net and Recon3D count audit | Experimental design, target selection before Estimate |
