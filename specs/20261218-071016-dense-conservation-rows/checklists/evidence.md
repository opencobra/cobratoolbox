# Scientific-Evidence Checklist: Why the conservation basis has a few dense rows

**Purpose**: Unit tests for the requirements of this exploration: can each hypothesis be decided from what the spec asks for, and is the evidence reproducible?
**Created**: 2026-12-18
**Feature**: [spec.md](../spec.md)
**Depth / audience**: standard; maintainer as reviewer, before planning (auto mode, defaults taken)

## Hypothesis Falsifiability

- [x] CHK001 - Is each hypothesis stated so that a numeric outcome could refute it? [Clarity, Spec §Background H1/H2, FR-009]
- [x] CHK002 - Is a decision rule specified for H1's count claim, i.e. when "the number of independent conserved element directions explains the number of dense vectors"? [Gap, Spec §FR-006] (set in research R4 (confirmed / partly / refuted / not testable))
- [x] CHK003 - Is a decision rule specified for H2, i.e. what degree rank or correlation of the unpivoted metabolites counts as "the hubs are left last"? [Gap, Spec §FR-007] (set in research R5 (top 5% by degree and Spearman ρ ≥ 0.5; refuted at ρ ≤ 0))
- [x] CHK004 - Is "partly confirmed" allowed and tied to numbers, so a mixed result is not forced into a yes or no? [Clarity, Spec §FR-009, SC-001]

## Element-Vector Construction

- [x] CHK005 - Are the elements and charge to be built listed explicitly? [Completeness, Spec §FR-002]
- [x] CHK006 - Are exclusions for missing and generic formulas required to be counted and listed? [Completeness, Spec §FR-002, Edge Cases]
- [x] CHK007 - Is "implausible" atom count quantified (a threshold), rather than left to judgement? [Ambiguity, Spec §Edge Cases] (set in research R2 (more than 1,000 atoms of one element; generic symbols; non-integer counts))
- [x] CHK008 - Is linear dependence among element vectors addressed (independent directions counted, not elements)? [Coverage, Spec §Edge Cases, FR-006]

## Definitions and Tolerances

- [x] CHK009 - Is the conservation residual defined (max imbalance relative to the vector's largest entry) with a tolerance (1e-9)? [Clarity, Spec §FR-003, FR-005]
- [x] CHK010 - Is the span distance defined (relative least-squares residual) with a tolerance (1e-8)? [Clarity, Spec §Clarifications, SC-002]
- [x] CHK011 - Is the dense threshold stated (10% of metabolites) and is the result required in a threshold-free form too (sorted supports)? [Clarity, Spec §FR-004, Assumptions]
- [x] CHK012 - Is "support" of a basis vector defined with a zero threshold relative to its scale? [Clarity, Spec §FR-004] (the toolbox's relative-residual convention, max|·|; numeric cut-off fixed in the plan)
- [x] CHK013 - Is metabolite "degree" defined in which matrix (the internal network, not the whole model)? [Ambiguity, Spec §User Story 2, FR-007] (set in research R5 (nonzeros of the metabolite's row of the internal N))

## Bounds Validity

- [x] CHK014 - Are the benchmark's upper and lower bounds each justified so that they are valid bounds, and labelled as such? [Consistency, Spec §FR-010, Clarifications]
- [x] CHK015 - Are the tolerances of the exact search for the benchmark stated, since an exact result is only exact to the solver's tolerances? [Gap, Spec §FR-010] (set in research R6 (gurobi FeasibilityTol 1e-9, IntFeasTol 1e-9, MIPGap 0, 1,800 s; exact refit residual reported))

## Model Selection and Provenance

- [x] CHK016 - Is each model's network required to be selected by its consistency Booleans, never by index? [Consistency, Spec §FR-001]
- [x] CHK017 - Are the three models named, with where their data comes from? [Completeness, Spec §Assumptions, User Story 3]
- [x] CHK018 - Is a rebuild path specified for Harvey's network if the scratch copy is gone? [Gap, Spec §Assumptions] (not applicable after Gate 1: Harvey deferred to a later slice)

## Reproducibility and Scope

- [x] CHK019 - Are scripts required to be re-runnable and to print the quoted numbers, with expected outputs recorded? [Completeness, Spec §FR-011]
- [x] CHK020 - Is the scope boundary stated as the feature folder only, with any needed source change sent to a separate feature? [Consistency, Spec §Kind, SC-005]
- [x] CHK021 - Are run-time limits stated per model? [Measurability, Spec §SC-004]

## Notes

- 21/21 after the plan (2026-12-18): CHK002, CHK003, CHK007, CHK013 and CHK015 were closed by research R2, R4, R5 and R6; CHK018 is not applicable after Gate 1.
