# Implementation Plan: Sparsest non-negative left nullspace basis from greedyExtremeRayBasis

**Branch**: `20261114-235801-sparse-left-nullspace-basis` | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261114-235801-sparse-left-nullspace-basis/spec.md`

## Summary

The basis `greedyExtremeRayBasis` returns has rays as sparse as LP vertices allow. Which rays it holds,
though, is decided by random objectives, so the basis is far from the sparsest. On Recon3D its weight is 42,233
non-zeros (research R1). The minimum-weight basis of a matroid is found by choosing the sparsest independent
ray at each step, and then no single exchange can improve it. This plan approximates both halves with LPs that
scale to Harvey.

1. **Anchored construction** (R2). Each candidate solves `min 1'*w` subject to `w'*S = 0`, `w >= 0` and
   `g'*w = 1`.
   - **The anchor `g`**:
     - in phase A, `g = e_i` for a metabolite `i` that no held ray covers;
     - in phase B, once every reachable metabolite is covered, `g` is a random vector projected off the span
       of the held rays, with one sign retry.
   - **Independence**: any feasible `w` has `g'*w = 1`, while every held ray has `g'*h = 0`, so `w` is
     independent of the held rays by construction.
   - **Ray**: every optimal vertex lies on an extreme ray.
   - Candidates are pooled and accepted sparsest first.
   - No dense nullspace basis is needed, so this works on Harvey, which lies above `maxElementsForSpectrum`.
2. **Exchange pass** (R3). Once the basis is complete (or the search has ended), the largest rays are visited
   in decreasing support. For each, a few anchored LPs at its metabolites are solved, with a penalty on its
   own support. A sparser candidate replaces the ray if the basis keeps full rank.
3. **Accounting**: the sparsity of the returned basis and of the pass is reported in `status`.

**Prototype evidence** (plan phase; research R1-R4):
- **ecoli_core** (internal, nullity 11): the exact minimum is 238 non-zeros. The current search gives 250-255,
  and a pool of 20 gives 238 on 3 of 3 seeds.
- **Recon3D**: 42,233 now; 34,555-34,582 after construction plus exchange, a cut of 18%.
  - 120 extra LPs, 15 s; the construction itself takes 14 s against the current 24 s.
  - At least 10 rays of more than 1,000 non-zeros are forced, because the nullspace restricted to the 3,601
    metabolites they alone cover has rank 10.

The aim is on by default (clarification), with `param.sparseBasis = false` reproducing earlier runs
bit-for-bit.

## Technical Context

**Language/Version**: MATLAB R2026a (development). The code stays compatible with R2024b and later.

**Primary Dependencies**:
- COBRA Toolbox: `solveCobraLP` (anchored LPs, built directly), `getRankLUSOL` (independence, as now) and the
  existing acceptance machinery.
- gurobi 13.0.3 is the nominated solver.
- No new dependency. `findExtremePool.m` is not modified: the anchored LP is a different problem (an equality
  `g'*w = 1` instead of `sum(w) = 1`, and a minimised cost), so it is built locally, like `findExtremePool`'s
  own LP.

**Storage**:
- Fixtures beside the test:
  - `greedySparseFixture.mat`: the ecoli_core internal S, its exact minimum weight of 238, and the supports
    enumerated by `research/exactMinBasis.m`;
  - the existing `greedyBiasOffBaseline.mat`, reused for the bit-for-bit check.
- The prepared Harvey matrix is cached under `results/` (gitignored), extracted from the variationalKinetics
  `prepareHarveyConsistentModel` output (R0).

**Testing**: script tests `testGreedyExtremeRayBasis` (new sections), `testGreedyExtremeRayBasisResume`,
`testCheckNullspaceBasis`, `testNullspaceAccuracyTarget`; the fast-mode `testAll` before and after; benchmark
scripts on Recon3D and Harvey.

**Target Platform**: Linux workstation (benchmarks: 36 cores, 188 GB); CI for unit tests.

**Project Type**: scientific library function (single file in `src/`).

**Performance Goals**:
- **SC-001**: Harvey complete (2,215 rays) within 8 h; weight recorded against R1 (Gate 2, no fixed margin).
- **SC-005**: Harvey completes within the baseline's 8 h budget.
- **SC-007**: Recon3D median wall time is at most 2x, and the weight is lower.

**Constraints**:
- Acceptance is unchanged: accuracy target, rank, non-negativity, outcome and `shortfallKind`.
- With `sparseBasis = false` the function is bit-for-bit unchanged.
- The exchange pass never makes a complete basis incomplete, and it stops at `maxTime`.

**Scale/Scope**:
- Harvey prepared: 57,974 x 78,375, nullity 2,215.
- Harvey raw 1.04c: structural, 2,206 of 2,212 rays.
- Recon3D: 5,824 x 8,748, nullity 251.
- ecoli_core internal: 72 x 74, nullity 11.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality**:
  - **Boundary touched**: candidate generation (a new anchored LP path), and a post-search exchange pass inside
    `greedyExtremeRayBasis.m`. The acceptance rule, the rank test and the solver interface are not touched.
  - **Public interface**: the signature is unchanged. The additions are:
    - optional `param.sparseBasis` (logical, default `true`) and `param.sparseExchangeAttempts` (default 10);
    - `status` fields `.sparseBasis`, `.basisNonzeros`, `.maxRowSupport`, `.nAnchoredObjectives`,
      `.nExchanges`.
    - All are additive.
  - **Compatibility (Principle I)**: the default numerical behaviour changes. It is documented as a NOTE, and
    `sparseBasis = false` reproduces the old results exactly (FR-005).
- **Testing and reproducibility**:
  - **Narrowest**: the ecoli_core internal fixture with the recorded exact minimum (SC-002). Then a
    bit-for-bit check with the aim off (SC-004, reusing `greedyBiasOffBaseline.mat`). Then status fields,
    right mode, the structural fixture G1 and early returns.
  - The four existing tests (SC-006); seeds, solver and versions are recorded in `measurements/`.
- **User experience and diagnostics**: the new `status` fields are present on every return path, including
  early returns. At `printLevel > 1` one line reports each exchange. The help text gains the params, the fields
  and a CHANGE OF DEFAULT NUMERICAL BEHAVIOUR NOTE.
- **Performance and numerical integrity**:
  - Sparsity is subordinate to accuracy: every candidate, constructed or exchanged, passes the same accuracy
    test, and an exchange is accepted only after a rank check of the whole basis.
  - The time bound (2x) is measured on Recon3D, the 8 h budget on Harvey,, and the exchange respects `maxTime`.
- **External-solver configuration audit** (R5): gurobi through `solveCobraLP`.
  - The new LP has `S'` plus one row of equalities, `w >= 0` and a cost vector. Its structure matches
    `findExtremePool`'s LP: the same `S'`, one dense row and non-negative bounds.
  - No new solver options. `param.solverSettings` passes through. Exact vertices come from simplex with
    crossover, as recorded in feature 20261003-132730.
- **Spec-driven scope control**:
  - **Edit**:
    - `greedyExtremeRayBasis.m`;
    - `testGreedyExtremeRayBasis.m`;
    - `testGreedyExtremeRayBasisResume.m` (pin `sparseBasis = false` where it compares with a pre-change
      reference, as the previous feature had to; listed here in advance this time);
    - the new fixture `greedySparseFixture.mat`.
  - **Feature files**: research scripts, measurements and the receipt under this feature directory.
  - **Read-only**:
    - `findExtremePool.m`, `getNullSpace.m`, `solveCobraLP.m`, `getRankLUSOL.m`;
    - callers (moietyRank etc.);
    - the cardinality tools;
    - `external/`, `deprecated/`, submodules.
- **MATLAB coding standards**:
  - No `evalc`; warnings stay visible; no `nargin`; `ME.stack` is propagated; no `{}` literals in new code
    (RunMat); no shadowed built-ins.
  - `matlab-core:matlab-review-code` runs on the diff.
- **Parameter-setting fidelity**: N/A.
- **Alternative-runtime debt**: N/A. New code uses only sparse algebra, `randn`, `sort` and `solveCobraLP`. It
  is checked if a RunMat binary starts.
- **Artifact placement**:
  - The fixture `.mat` (a few kB) sits beside its test.
  - The research scripts sit under `specs/<feature>/research/`.
  - Raw output and the Harvey cache are under `results/20261114-sparse-left-nullspace-basis/` (gitignored).
  - Curated numbers go to `measurements/*.md`.

**Post-design re-check (after Phase 1)**: passes. The contracts add only optional fields. The anchored LP is a
local function, so no read-only file changes.

## Project Structure

### Documentation (this feature)

```text
specs/20261114-235801-sparse-left-nullspace-basis/
├── spec.md
├── plan.md              # this file
├── research.md          # R0-R7
├── data-model.md
├── quickstart.md
├── contracts/
│   └── greedyExtremeRayBasis-interface.md
├── research/            # protoSparse, exactMinBasis, protoCompare, protoPhaseSplit, protoGiantRank,
│                        # protoExchange, harveyBaseline; benchmark scripts added at implementation
├── measurements/        # curated results (markdown)
├── checklists/requirements.md
├── human-loop.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
src/analysis/topology/extremeRays/optimalRays/
└── greedyExtremeRayBasis.m          # edited: param.sparseBasis, anchored construction, exchange pass, status, help

test/verifiedTests/analysis/testTopology/
├── testGreedyExtremeRayBasis.m      # edited: exact-minimum fixture, aim-off bit-for-bit, status fields
├── testGreedyExtremeRayBasisResume.m# edited: pin sparseBasis = false for the pre-change comparison
└── greedySparseFixture.mat          # new: ecoli_core internal S and its exact minimum weight
```

**Structure Decision**: a single-function change. New local functions in `greedyExtremeRayBasis.m`:
- `anchoredCandidate(Sop, g, param)`: builds and solves the anchored LP, returning the untruncated ray, or
  empty if infeasible.
- `phaseBAnchor(held, nVar)`: a random vector projected off the span of the held rays, through a sparse
  least-squares solve.
- `sparseExchange(...)`: the exchange pass.
- `addSparseBasisStatus(...)`: the status fields on every path.

The construction plugs in where the objective is formed today. With the aim on and a candidate available,
`solveCandidate` is bypassed for that attempt. On an accuracy rejection, or if phase B is infeasible in both
signs, the attempt falls back to the existing random or targeted path, so the stall remedies and restarts still
apply (FR-004).

## Complexity Tracking

No constitution violations to justify.
