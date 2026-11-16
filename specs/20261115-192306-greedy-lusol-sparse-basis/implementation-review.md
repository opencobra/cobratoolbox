# Implementation Review

## Summary

`greedyExtremeRayBasis` will by default start from the exact extreme rays in its LUSOL nullspace basis: 220 of 236 on
Recon3T fullRankFR, 6 of 11 on ecoli_core. It then completes the basis with pooled anchored LPs in nullspace
coordinates, choosing rays by the matroid greedy rule over the pool.

Prototype results:
- **ecoli_core**: exact minimum weight, 238 on 5 of 5 seeds; today 255.
- **Recon3T fullRankFR**: 31,700 on 5 of 5 seeds in a median 3.7 s; today 32,131 in 21.6 s, and 35,658 in 35.4 s
  with the current `sparseBasis` default.

An opt-in MILP exchange (`remainingDirections = 'milp'`, never the default) improves rays to a certified global
minimum. It runs with tightened tolerances and verifies every candidate exactly. On Recon3T it found one genuine
improvement, 5,376 → 5,353, at about 2 min per large ray.

When LUSOL is unavailable, one warning is issued and the function runs without the seed. `sparseBasis` now defaults
to false.

## Embedded Core Commands Completed

- constitution: checked
- specify: done, with 2 questions (FR-010, FR-011)
- clarify: 1 question (SC-001), later revised by the user to "sparsity first, at most 2x time"
- checklist: requirements 16/16, numerics 24/26 (CHK003 and CHK019 resolved in the plan, R2 and T011)
- plan: done, with Phase 0 baselines, options (b)–(h) and the MILP certificate
- tasks: 24 tasks
- analyze: 0 critical, 1 high (H1, MILP tolerance leakage, now fixed in plan/tasks/research), 3 medium, 3 low; all
  addressed

## Cross-Artifact Analysis Summary

Every requirement (FR-001..014, SC-001..006) has at least one task. H1 was confirmed by experiment and fixed: default
MILP tolerances gave a false support of 423 against a true 5,353, so candidates are now verified exactly.

## Proposed Implementation Scope

- **Tasks proposed**: T001–T024, all.
- **First independently testable slice**: Phases 1–3 (T001–T012, US1), the LUSOL seed with the warning and
  reproduction.
- **Files likely to change**:
  - `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`
  - `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`
  - new `test/verifiedTests/analysis/testTopology/greedyRecon3TfullRankFR.mat`
  - new `test/verifiedTests/analysis/testTopology/greedyReproductionReference.mat`
  - `specs/<feature>/measurements/*`, `agent-runs/*`
- **Files that should NOT change**: `getNullSpace.m`, `nullSpaceOperator*.m`, `partitionInitialBasis` semantics (it
  is reused, not altered), `external/`, every other `src/` file.

## Proposed margins (SC-002, SC-003), measured first

- **SC-002 (Recon3T)**: the benchmark median weight of the default is at most **31,750**, which is 31,700 + 0.16%,
  and strictly below seed + search (32,138). The test asserts at most 31,750 on `rng(1)`.
- **SC-003 (ecoli_core)**: weight **exactly 238**, the enumerated minimum, on seeds 1–3.
- **SC-001**: median time at most 2 × 21.6 s = 43.3 s. The prototype takes 3.7 s.

## Tests and Validation Expected (narrowest first)

1. The T sections in `testGreedyExtremeRayBasis.m`, run in `matlab -batch` with the worktree `src` first:
   - seed, no-LUSOL, reproduction, precedence and right mode;
   - pooled on ecoli and Recon3T;
   - MILP on ecoli.
2. `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis`, `testNullspaceAccuracyTarget`.
3. Fast-mode `testAll` before and after; nothing that passed before may fail after.
4. `measurements/benchmark.m`: 5 seeds, Recon3T and ecoli; MILP with seed 1.

## Blocking Issues

None.

## Acceptable Risks

- **Harvey** is not benchmarked here. The fill of `Z` there is unknown; it is mitigated by `maxTime` and by falling
  back to the search for any missing ray.
- **The MILP certificate** is exact only up to replacements whose coordinate along a ray is below 1e-3 per unit mass
  (stated in the contract).
- **Changes of default numerical behaviour**: seed on, `'pooled'` and `sparseBasis` false. All three are documented in
  the header, with the reproduction settings.

## Human Approval

- Approved: yes (Gate 2)
- Approved option: "Approve all (Recommended)"
- Approved tasks/scope: T001–T024; margins SC-002 at most 31,750 (Recon3T), SC-003 exactly 238 (ecoli_core)
- Required implementation invocation per constitution: `/speckit-implement`, or the agent-assign pipeline
  (assign → validate → execute)
- Date (UTC): 2026-11-15
- Awaiting: the explicit implementation invocation
