# Numerics & Compatibility Requirements Checklist: LUSOL seed and sparse remaining directions

**Purpose**: Unit tests for the requirements on numerical correctness, backward compatibility and benchmark
reproducibility. They test whether the spec is written well enough, not whether the code works.
**Created**: 2026-11-15
**Feature**: [spec.md](../spec.md)
**Depth / audience**: Standard; reviewer at Gate 1 and Gate 2.

## Numerical Correctness Of The Seed

- [x] CHK001 - Does the spec state the mathematical reason a sign-definite LUSOL column is an exact extreme ray, rather
  than assuming it? [Completeness, Spec §Background]
- [x] CHK002 - Are seeded columns required to pass the same acceptance test as LP rays (non-negativity, acceptance
  target, rank)? [Consistency, Spec §FR-002]
- [x] CHK003 - Is the tolerance that decides "sign-definite" quantified, or explicitly deferred to the plan with a stated
  link to the acceptance target? [Clarity, Spec §Edge Cases] — resolved in research R2: relative 1e-9 (plateau 1e-12 to 1e-6)
- [x] CHK004 - Is the handling of all-non-positive columns (sign flip) specified? [Completeness, Spec §FR-001]
- [x] CHK005 - Is it specified which `getNullSpace` outputs are NOT seeds, namely the non-LUSOL fallback without identity
  structure? [Coverage, Spec §Assumptions]
- [x] CHK006 - Are the domain and dimensions of `Z`, `N`, `Zpos` and `d` stated (Constitution I)? [Clarity, Spec
  §Background, §Key Entities]
- [x] CHK007 - Is the returned-basis guarantee (non-negative, accurate, full rank when complete) restated as unchanged?
  [Consistency, Spec §FR-013]

## Sparsification Of The Remaining Directions

- [x] CHK008 - Is "biasing to the directions needed" defined in measurable terms, as directions the held rays do not
  span? [Clarity, Spec §FR-006]
- [x] CHK009 - Is the set of options to benchmark enumerated, with a rule for adding or dropping options? [Completeness,
  Spec §FR-007]
- [x] CHK010 - Is the sparsity measure defined (basis weight = nnz) and the secondary measure (largest support) named?
  [Clarity, Spec §Key Entities, §US3]
- [x] CHK011 - Are the SC-002 and SC-003 margins explicitly "measure first, fix at Gate 2", so they are not left
  undefined? [Measurability, Spec §SC-002, §SC-003]
- [x] CHK012 - Is the reference for SC-003 (exact minimum on ecoli_core by enumeration) specified? [Measurability, Spec
  §SC-003]

## Backward Compatibility And Default Change

- [x] CHK013 - Does the spec require a "CHANGE OF DEFAULT NUMERICAL BEHAVIOUR" header note with the measured effect and
  the reproducing parameters (Constitution II)? [Completeness, Spec §FR-009]
- [x] CHK014 - Are the exact parameter settings that reproduce (a) the previous release and (b) the release before
  20261114-235801 stated? [Clarity, Spec §SC-004]
- [x] CHK015 - Is the `param.sparseBasis` default change and its relation to the new aim specified without conflict?
  [Consistency, Spec §FR-010, §Edge Cases]
- [x] CHK016 - Is precedence between `param.initialBasis` and the seed defined? [Consistency, Spec §FR-005]
- [x] CHK017 - Are new `status` fields required and earlier fields kept in meaning? [Completeness, Spec §FR-008]
- [x] CHK018 - Is right-nullspace mode covered by the same requirements? [Coverage, Spec §Edge Cases, §Assumptions]
- [x] CHK019 - Is the interaction with checkpoint resume specified, when a checkpoint already holds seeded rays? [Gap] —
  covered implicitly by FR-005 (supplied first; LUSOL adds only rank-raising columns); the plan should state it
- [x] CHK020 - Is the "LUSOL unavailable" path specified: a visible, unsuppressed warning naming `computer('arch')`,
  once per call, and continuation without the seed? [Completeness, Spec §FR-003, §SC-005]
- [x] CHK021 - Are badly-scaled and time-budget exits specified for the seeded path? [Coverage, Spec §Edge Cases]

## Benchmark Reproducibility

- [x] CHK022 - Are the benchmark instances, the seed count, the solver and the output artefacts (script, log, table)
  specified? [Completeness, Spec §FR-012, §Assumptions]
- [x] CHK023 - Is the extraction of `N` from Recon3T fullRankFR defined identically for the fixture and the benchmark?
  [Consistency, Spec §FR-011]
- [x] CHK024 - Does the fixture's provenance requirement include source path, date, extraction rule and a checksum?
  [Completeness, Spec §FR-011]
- [x] CHK025 - Is the time bound defined against a named baseline configuration and statistic (median over seeds)?
  [Measurability, Spec §SC-001]
- [x] CHK026 - Is the pre-spec evidence labelled as single-run, so it is not read as a benchmark result? [Clarity, Spec
  §Background] — yes; the SC-001 baseline is re-measured in the plan

## Notes

- 26/26 pass. CHK003 resolved by research R2; CHK019 by FR-005 + task T011 (seeds dependent on a resumed checkpoint are reported as dependent).
