# Implementation Review

## Summary

`greedyExtremeRayBasis` returns support-minimal rays, but which rays make up its basis is decided by random
objectives. This feature makes it aim for the sparsest basis.

- **Anchored construction**: each LP is anchored on a metabolite no held ray covers yet, or on a direction
  orthogonal to the held span. Every candidate is independent by construction, and candidates are accepted
  sparsest first.
- **Exchange pass**: it replaces the largest rays with sparser ones while the basis keeps full rank.
- **Defaults**: on by default (clarified), documented as a change of default numerical behaviour;
  `sparseBasis = false` is bit-for-bit.
- **Scale**: no dense nullspace basis is needed, so it runs on Harvey.

**Prototype evidence (plan phase)**:
- **ecoli_core**: the exact minimum, 238 (current 250-255).
- **Recon3D**: 42,233 → about 34,560 non-zeros (−18%), in about the same time as the current search. The 10
  large rays are forced (rank argument, R1).
- **Harvey**: the current search does not complete prepared Harvey in 8 h: 2,200/2,215 rays (`sampling`),
  112,547 non-zeros, two rays of about 47,000 non-zeros each (T001, `measurements/harvey-baseline.md`).

## Embedded Core Commands Completed

- constitution: checked
- specify: invoked 2026-11-14 (branch `20261114-235801-sparse-left-nullspace-basis` from develop `7c037df16`)
- clarify: 3 questions:
  - on by default;
  - at most 2x time;
  - the SC-001 margin set at Gate 2 from the measurement.
- checklist: `checklists/requirements.md`, all items pass
- plan: invoked 2026-11-15:
  - research R0-R7, with prototypes;
  - data-model, contract, quickstart.
- tasks: invoked 2026-11-15 (17 tasks)
- analyze: invoked 2026-11-15. 0 critical, 1 high (C1), 1 medium (U1), 3 low.

## Cross-Artifact Analysis Summary

- **C1 (high)**: FR-002 claims the exact minimum on *any* enumerable fixture, but the method is heuristic.
  Fix: narrow it to the enumerable fixtures in the tests (as SC-002 already says).
- **A1 (low)**: count non-zeros as `nnz(Zpos)`. **G1 (low)**: add a same-seed determinism assertion to T006.
- **U1 (medium)**: the raw-Harvey structural check depends on rebuilding variationalKinetics 089's matrix. T003
  records it as not verified if it can't be rebuilt.
- **I1 (low)**: the exchange threshold is decided in T010.

## Proposed Implementation Scope

- **Tasks proposed**: T001-T017.
- **First independently testable slice**: Phases 1-3 (T001-T011). The ecoli exact minimum, bit-for-bit with the
  aim off, the guarantees, and the Recon3D defaults.
- **Files likely to change**:
  - `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`;
  - `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`;
  - `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m` (pin `sparseBasis = false`
    only);
  - `test/verifiedTests/analysis/testTopology/greedySparseFixture.mat` (new);
  - `specs/20261114-235801-sparse-left-nullspace-basis/**`.
- **Files that should NOT change**:
  - `findExtremePool.m`, `getNullSpace.m`, `solveCobraLP.m`, `getRankLUSOL.m`;
  - callers (moietyRank etc.);
  - the cardinality tools;
  - `testCheckNullspaceBasis.m`, `testNullspaceAccuracyTarget.m`;
  - `external/`, `deprecated/`, submodules.

## Tests and Validation Expected (narrowest first)

1. **ecoli_core fixture** with the exact minimum, 238. The default run must match it on 3 seeds (SC-002).
2. **Bit-for-bit with the aim off**, using `greedyBiasOffBaseline.mat` with both pins (SC-004).
3. **New assertions**: status fields, right mode, G1 structural, `initialBasis`, invalid input, early return,
   determinism.
4. **The four existing tests** (SC-006).
5. **Recon3D**, 5 seeds: the median weight is lower, and the time at most 2x (SC-007).
6. **Prepared Harvey**: complete; weight cut by at least the Gate 2 margin; time at most 2x (SC-001, SC-005).
   Raw Harvey must stay structural.
7. **`checkcode`**, and the fast-mode `testAll` before and after.

## Blocking Issues

None. At Gate 2 the Harvey criteria became: complete within 8 h, weight reported (the baseline is incomplete).

## Acceptable Risks

- **Not exact on Harvey**: exactness is shown only on fixtures, while Harvey gets a heuristic minimum. The
  exchange is locally optimal only against the candidates it tries.
- **Harvey runs are hours long**: few seeds are possible. The count and the reason are recorded.
- **Default change**: callers (moietyRank) get different, sparser bases. The fast-mode suite comparison (T015)
  is the regression check.
- **Raw Harvey**: the rebuild may not be reproducible here (U1).

## Human Approval

- Approved: yes
- Approved option: Approve all T001-T017
- Approved tasks/scope: all (T001 already done)
- SC-001 margin: none; Harvey must be complete within 8 h, weight reported ("Complete, weight reported")
- Implementation path chosen: `/speckit-implement`, to be invoked by the user
- Date (UTC): 2026-11-15
