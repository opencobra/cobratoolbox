# Scientific requirements checklist — Thermodynamic prediction options

**Purpose** Peer review before Gate 1, focused on compatibility and scientific interpretation.

**Created** 2026-12-17 · [Feature specification](../spec.md) · Spec Kit checklist

## Completion Integrity

- [x] Every `[X]` task in `tasks.md` maps to a real diff hunk (or a named non-code artifact) AND to verification evidence, a test that actually ran or an equivalent validation check for non-code work. No task is checked off without both.

## Completeness and clarity

- [x] CHK001 Does the specification distinguish a change of molecular representation from a change of estimator? [Clarity, Spec §A02, §A04]
- [x] CHK002 Are the unchanged default, explicit radius, manual warning and reuse of saved groups individually addressed? [Compatibility, Spec §FR-001–003]
- [x] CHK003 Are species, compartments and coincident fragment names at different radii distinguishable? [Identity, Spec §FR-002]
- [x] CHK004 Are the chemical scale, transformed scale, units and limits of temperature and magnesium corrections stated? [Completeness, Spec §FR-005]

## Scientific consistency

- [x] CHK005 Is the role of conserved counts separate from signed bond changes and minimum cover membership? [Consistency, Spec §FR-007]
- [x] CHK006 Is the energetic contribution of each selected reacting moiety defined, including signs, overlap and incomplete reconstruction? [Clarity, Spec §A08, §FR-008–009]
- [x] CHK007 Are direction reversal, cycle closure and the two forms of uncertainty specified separately? [Measurability, Spec §A04–005, §SC-003]
- [x] CHK008 Are published bonds, directly observed pairs and Toolbox incidence rows treated as separate counts requiring reconciliation? [Conflict, Spec §SC-005]
- [x] CHK009 Are shared quantum errors, duplicate calculations, calibration dependence and zero information gain addressed? [Coverage, Spec §FR-012, §SC-007]

## Failure modes and recovery

- [x] CHK010 Are unavailable structures, unsupported changes, cancellation, masked zeros and estimation failure distinguishable? [Exception flow, Spec §FR-006]
- [x] CHK011 Do missing mappings or a missing solver have defined consequences for the remaining analyses? [Recovery, Spec §A09, §Edge Cases]
- [x] CHK012 Is a failed or conflicting option prevented from silently changing the evidence or prior results? [Compatibility, Spec §FR-003]
- [x] CHK013 Is an unmatched site distinguished from a valid zero change when scoring held-out reactions? [Coverage, Spec §FR-006, §FR-009]

## Evaluation and dependencies

- [x] CHK014 Are structure provenance, source revisions, orientation, repeated studies and exclusion denominators specified? [Traceability, Spec §FR-010–011, §SC-006]
- [x] CHK015 Are there separate acceptance criteria for reproduction, predictive improvement and an inconclusive comparison? [Measurability, Spec §SC-003, §SC-006]
- [x] CHK016 Are shared computing costs and the absence of new quantum data covered? [Dependency, Spec §A12, §FR-013]
- [x] CHK017 Are routine output limits and the detailed audit information defined? [Non-functional, Spec §FR-014]
- [x] CHK018 Is each acceptance scenario tied to future evidence and an existing integration point? [Traceability, Spec §Traceability]

## Notes

These 18 items assess the written requirements. The standing completion check applies when implementation tasks exist. The six, seven and ten counts remain an open scientific issue. The requirements specify the response to an unresolved disagreement.

## Calculation priorities after the Gate 1 revision

The fourth outcome now concerns prospective information only. For CHK009, assessed error dependence means assumptions about possible calculations. Calibration to actual quantum results is deferred. For CHK016, a missing cost estimate cannot prevent ranking. The ranking objective is the reduction in prediction uncertainty.

- [x] CHK019 Are two distinct lists specified with a limit of 100 each and a transparent shortfall policy? [Completeness, Spec §A11–A12, §SC-007]
- [x] CHK020 Are eligible targets, chemical reference states, alias handling and reaction equivalence defined? [Identity, Spec §FR-012]
- [x] CHK021 Are the variant weights, common evaluation population and baseline variance denominator fixed before selection? [Consistency, Spec §FR-012–013, §FR-015]
- [x] CHK022 Is the value of the next calculation defined conditional on previous selections, including a tie and a correlated alternative? [Measurability, Spec §SC-008]
- [x] CHK023 Are the two standalone gains distinguished from the benefit of carrying out both lists? [Overlap, Spec §A12, §FR-016, §SC-009]
- [x] CHK024 Is the ideal-information scenario distinguished from noisy shared calculations, without requiring measured errors from the collaborator? [Assumption, Spec §FR-016]
- [x] CHK025 Are invalid covariance, missing reference, masked zero and zero-total uncertainty handled explicitly? [Edge case, Spec §Edge Cases, §FR-015, §SC-009]
- [x] CHK026 Are the tables, chemical inputs, rank changes, cumulative gains and reproducibility information specified? [Traceability, Spec §FR-017]
- [x] CHK027 Is the selection criterion precise about sequential maximisation and the limits of an accuracy claim? [Clarity, Spec §FR-013, §Assumptions]

All 27 scientific questions have been reviewed against the revised requirements. See [the implementation review](../implementation-review.md) for implementation evidence and limits.

## Recon3D population after Gate 1

- [x] CHK028 Is the seven-participant rule inclusive and independent of stoichiometric magnitude, sign, reversal and exact cancellation? [Clarity, Spec §A14, §FR-018]
- [x] CHK029 Are population counts before exclusions distinguished from usable targets, training observations and the two candidate lists? [Scope, Spec §FR-012, §FR-018, §SC-010]
