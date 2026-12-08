# Implementation Plan: Orthogonally biased random directions in greedyExtremeRayBasis

**Branch**: `20261114-195926-greedy-orthogonal-directions` | **Date**: 2026-11-14 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261114-195926-greedy-orthogonal-directions/spec.md`

## Summary

`greedyExtremeRayBasis` draws each objective uniformly at random. Late in the search, those objectives point
almost entirely into the span of the rays already held, so most LP solves return rays that are rejected.

This feature adds a random component drawn uniformly from the *unspanned* part of the nullspace, and gives it
more weight as the basis fills (`beta` ramps with the fraction found). The unspanned directions come from a
one-off orthonormalisation of the nullspace basis the function already computes. The held rays' coordinates in
that basis are updated incrementally, so a draw costs about `O(nVar*d)` (research R2).

What stays the same:
- the targeted objective, the sign retry and restarts;
- acceptance, `status` semantics, `initialBasis` and `checkpointFile`.

The bias is on by default and documented as a change of default numerical behaviour. `param.orthogonalBias =
false` reproduces earlier runs bit-for-bit. `status.nBiasedObjectives` reports how many objectives used it.

## Technical Context

**Language/Version**: MATLAB R2026a (development); the code stays compatible with R2024b and later (no new
language features).

**Primary Dependencies**:
- COBRA Toolbox: `findExtremePool`, `getNullSpace`, `solveCobraLP`.
- LP solver: gurobi 13.0.3 is the function's nominated solver.
- No new dependency.

**Storage**:
- The bit-for-bit baseline fixture (`.mat`) sits beside the test.
- Measurements go to `results/` (gitignored).

**Testing**:
- Script-style tests run by `runScriptFile`/`testAll`: `testGreedyExtremeRayBasis`,
  `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis`, `testNullspaceAccuracyTarget`.
- A benchmark script for Recon3D.

**Target Platform**: Linux workstation (Recon3D benchmark); CI for the unit tests.

**Project Type**: scientific library function (single file in `src/`).

**Performance Goals**:
- **SC-001**: median tail `nLPSolves` falls by at least 50%, and median full-run time does not increase.
- **SC-002**: completes without restart under a tight `maxNewBasisTime` in at least 4 of 5 seeds.
- **SC-006**: per-draw overhead is at most 10% of the mean LP time.

**Constraints**:
- Every accepted ray still meets `status.acceptanceTarget`, and `Zpos >= 0`.
- With the bias off the function is bit-for-bit unchanged.
- The bias is not initialised above `maxElementsForSpectrum`.

**Scale/Scope**:
- Recon3D (5824 x 8748, `d` = 251) is the benchmark. iDopaNeuroC and the small fixtures are covered by the
  unit tests.
- Whole-body (58k x 78k, `d` about 2.2k) exceeds the default gate and runs unbiased.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality**:
  - **Boundary touched**: the objective-generation step of the greedy search, inside
    `greedyExtremeRayBasis.m`. Not touched: the LP formulation, the solver interface and the acceptance rule.
  - **Public interface**: `[Zpos, Z, status] = greedyExtremeRayBasis(model, param)`, unchanged. One optional
    `param` field and one `status` field are added (additive).
  - **Compatibility** (Principle I): the default numerical behaviour changes. It is documented as a NOTE entry,
    and `param.orthogonalBias = false` reproduces the old results.
- **Testing and reproducibility**:
  - **Narrowest**: a fixed-seed bit-for-bit fixture with the bias off (SC-004). Then a small fixture whose last
    rays are slow unbiased, asserting `nBiasedObjectives > 0` and the guarantees (US2, US4).
  - **Existing tests**: the four greedy and nullspace tests, unchanged in their assertions (SC-005).
  - **Benchmark**: a Recon3D script with 5 seeds for the full and tail runs (SC-001, SC-002, SC-006).
  - **Seeds and settings**: seeds, solver, MATLAB version and budget are recorded in `measurements/`.
- **User experience and diagnostics**:
  - `status.nBiasedObjectives` is present on every call (0 when the bias is off or not initialised).
  - `status.orthogonalBias` reports `'on'`, `'off'` or `'notInitialised'` with the reason, in the same style
    as `regime`/`notAssessed`.
  - At `printLevel > 1`, one line reports the bias weight when a ray is accepted.
  - The help text gains the param, the two status fields and a CHANGE OF DEFAULT NUMERICAL BEHAVIOUR NOTE.
- **Performance and numerical integrity**:
  - The speed goal is subordinate to solution quality: the acceptance target, the rank test,
    non-negativity, the outcome classification and `shortfallKind` are unchanged.
  - No verification step becomes skippable.
  - The overhead is measured (SC-006). The one-off orthonormalisation is bounded by the
    `maxElementsForSpectrum` gate, which reuses the existing parameter.
- **External-solver configuration audit**: gurobi through `solveCobraLP`. Only the objective vector changes;
  there are no new options and the structural profile is unchanged (research R6). The settings recorded in
  feature 20261003-132730 still apply.
- **Spec-driven scope control**:
  - **Edit**: `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`,
    `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`, and a new fixture
    `test/verifiedTests/analysis/testTopology/greedyBiasOffBaseline.mat`.
  - **Feature files**: under `specs/20261114-195926-greedy-orthogonal-directions/`, a benchmark script and
    `measurements/`.
  - **Read-only**: `findExtremePool.m`, `getNullSpace.m`, `solveCobraLP.m`, callers (moietyRank etc.),
    `external/`, `deprecated/`, submodules.
  - No new abstraction or dependency.
- **MATLAB coding standards**:
  - No `evalc`; warnings stay visible; no `nargin` (`exist`/`isfield` for optional params, as the file
    already does); `try/catch` propagates `ME.stack`; MATLAB tests run with diaries.
  - No `{}` literals in new code (RunMat).
  - Skill: `matlab-core:matlab-review-code` before commit.
- **Parameter-setting fidelity**: N/A (no ported or literate output).
- **Alternative-runtime debt**: N/A (no runtime-specific path). New code uses only `orth`/`qr`/`randn`/`norm`,
  which RunMat supports; checked at implementation if a RunMat binary works.
- **Artifact placement**:
  - The baseline `.mat` is a test fixture, so it sits beside its test; it is tracked, and LFS is used if the
    repo's IX-G rule applies to its size (expected to be under 100 kB).
  - The benchmark script is a feature artifact under `specs/<feature>/research/`.
  - Benchmark output goes to `results/20261114-greedy-orthogonal-directions/`, which is gitignored.
  - Curated numbers are copied into `specs/<feature>/measurements/*.md`.

**Post-design re-check (after Phase 1)**: passes. The contracts add only optional fields, and nothing in the
design touches a read-only path.

## Project Structure

### Documentation (this feature)

```text
specs/20261114-195926-greedy-orthogonal-directions/
├── spec.md
├── plan.md              # this file
├── research.md          # R0-R7
├── data-model.md
├── quickstart.md
├── contracts/
│   └── greedyExtremeRayBasis-interface.md
├── research/            # benchmark scripts (tailBaseline.m, benchmarkBias.m), created at implementation
├── measurements/        # curated benchmark results (markdown)
├── human-loop.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
src/analysis/topology/extremeRays/optimalRays/
└── greedyExtremeRayBasis.m          # edited: param.orthogonalBias, biased draw, status fields, help text

test/verifiedTests/analysis/testTopology/
├── testGreedyExtremeRayBasis.m      # edited: bias-off bit-for-bit, bias-on fixture, status fields
└── greedyBiasOffBaseline.mat        # new: pre-change fixed-seed output
```

**Structure Decision**: a single-function change in the existing COBRA layout. The new local functions live in
`greedyExtremeRayBasis.m`:
- `initOrthogonalBias`: builds `Q` and the gate verdict.
- `appendHeldCoordinates`: adds one row to `C`.
- `biasedObjective`: forms `obj` from `u`, `g` and `beta`.

## Complexity Tracking

No constitution violations to justify.
