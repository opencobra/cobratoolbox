# Implementation Review

## Summary

Late in `greedyExtremeRayBasis`'s search, uniformly random objectives point almost entirely into the span of
the rays already held, so most LP solves are wasted. This feature adds a random component drawn uniformly from
the unspanned part of the nullspace, with a weight that ramps with the fraction of rays found.

- The bias is on by default and documented as a change of default numerical behaviour.
- `param.orthogonalBias = false` reproduces earlier runs bit-for-bit.
- The stall remedies, acceptance rule and `status` semantics are unchanged.
- The benchmark is Recon3D (251 rays). Harvey is excluded because its stall is structural.

## Embedded Core Commands Completed

- constitution: checked
- specify: invoked 2026-11-14 (branch `20261114-195926-greedy-orthogonal-directions` from develop `bb0bdafd9`)
- clarify: 2 questions (bias on by default; SC-002 = Recon3D with tight `maxNewBasisTime`)
- checklist: `checklists/requirements.md`, all items pass
- plan: invoked 2026-11-14 (research R0-R7, data-model, contract, quickstart)
- tasks: invoked 2026-11-14 (18 tasks)
- analyze: invoked 2026-11-14. 0 critical, 1 medium (I1), 5 low.

## Cross-Artifact Analysis Summary

- **I1 (medium)**: the spec edge case says that above the size gate the bias applies after a stall. The plan
  says it is not initialised. Fix: edit the spec to match the plan.
- **I2, A1 (low)**: wording in spec US4 and SC-001 (the strength is printed, not in `status`; SC-001 uses the
  tail-run method).
- **G1 (low)**: add a `compareSolvers` note to T010.
- **C1 (low)**: the `testHook.biasSchedule` knob is test-only. It must be documented if kept.
- **U1**: verified, so no change.

## Proposed Implementation Scope

- **Tasks proposed**: T001-T018.
- **First independently testable slice**: Phases 1-3 (T001-T012). The bias works, bias-off is bit-for-bit, and
  the guarantees are tested.
- **Files likely to change**:
  - `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`
  - `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`
  - `test/verifiedTests/analysis/testTopology/greedyBiasOffBaseline.mat` (new fixture)
  - `specs/20261114-195926-greedy-orthogonal-directions/**` (research scripts, measurements, receipt)
- **Files that should NOT change**:
  - `findExtremePool.m`, `getNullSpace.m`, `solveCobraLP.m`
  - callers of `greedyExtremeRayBasis` (moietyRank etc.)
  - `testGreedyExtremeRayBasisResume.m`, `testCheckNullspaceBasis.m` and `testNullspaceAccuracyTarget.m`
    (they are run, not edited)
  - `external/`, `deprecated/`, submodules

## Tests and Validation Expected (narrowest first)

1. A bit-for-bit fixture with the bias off: `greedyBiasOffBaseline.mat`, recorded before any edit (T003,
   T004).
2. New `testGreedyExtremeRayBasis` assertions with the bias on:
   - `status` fields, accuracy and non-negativity;
   - right mode;
   - G1 still structural;
   - the `'notInitialised'` gate.
3. `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis` and `testNullspaceAccuracyTarget`.
4. Recon3D benchmark over 5 seeds:
   - tail `nLPSolves` falls by at least 50%, and full-run time does not increase;
   - tight budget: no restart in at least 4 of 5 seeds;
   - per-draw overhead at most 10% of the LP time.
5. `checkcode`, and the fast-mode `testAll` before and after.

## Blocking Issues

None.

## Acceptable Risks

- **R1 measured** (5 seeds): the 26-ray tail costs a median of 81 LP solves (66-86); 55 of them are
  dependence rejections, always 5 random failures and then a targeted success. So SC-001's 50% cut is attainable
  (about 68% of tail solves are waste). The full-run wall-time gain is small: about 50 of about 300 solves, in a
  32 s run. SC-002 needs a very tight `maxNewBasisTime`, below the time of 6 solves.
- Models above the size gate (whole-body) run unbiased. The bias does not help them until a cheaper `Q` exists;
  that would be a follow-up.
- With the bias on, the extra `randn` draws change the random stream, so seeded results differ from earlier
  releases. This is intended and documented.
- RunMat check only if a binary starts.

## Human Approval

- Approved: yes (2026-11-14)
- Approved option: Fix spec, approve all (Recommended). I1, I2 and A1 are fixed in spec.md, and G1 and C1 are
  noted in T010
- Approved tasks/scope: T001-T018 (T018 commits locally only; push/PR need explicit confirmation)
- Required implementation invocation per constitution: `/speckit-implement` (or the agent-assign pipeline)
- Date (UTC): 2026-11-14
