# Implementation Plan: Seed greedyExtremeRayBasis from a LUSOL nullspace and sparsify the remaining directions

**Branch**: `20261115-192306-greedy-lusol-sparse-basis` | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261115-192306-greedy-lusol-sparse-basis/spec.md`

## Summary

The function already computes a LUSOL nullspace basis `Z` (`m x d`). Every column of `Z` has a **private row**: a
metabolite where only that column is non-zero. Two facts follow (research R1):

- A sign-definite column is an exact extreme ray, found without an LP.
- For any `w` in the left nullspace, `w = Z*λ` with `λ_j = w(r_j)/Z(r_j,j)`. So each ray's coordinates, and
  independence from the rays held, can be read off `d` entries of `w`.

The new default has three steps:

1. **Seed**: keep every sign-definite LUSOL column (220 of 236 on Recon3T fullRankFR).
2. **Pooled completion**, option (g) (R3):
   - In rounds, anchor K = 10 LPs on metabolites that no held ray covers.
   - Solve each LP in nullspace coordinates: `d` free variables, `Z*λ >= 0`, anchor row = 1, minimise `1'*Z*λ`.
   - Accept the sparsest candidate that raises the rank.
   - At the end, run the matroid greedy rule over every candidate generated.
3. **Hand-over**: the seed and pooled rays go through the existing supplied-basis acceptance as kept vectors.
   Anything that fails acceptance is left to the existing search, unchanged.

An **opt-in** MILP exchange (`param.remainingDirections = 'milp'`, never the default, as the user directed) then
tries to replace each non-seed ray with a strictly sparser independent one (R4). When no ray can be replaced, the
basis is a certified global minimum, because a matroid basis with no improving single exchange is minimum-weight.
`param.sparseBasis` now defaults to false (FR-010).

**Phase 0 evidence** (research R2-R4; gurobi 13.0.3; 5 seeds):

| Recon3T fullRankFR | Median nnz | Median time |
|---|---|---|
| Plain search (no seed, `sparseBasis` off), the SC-001 baseline | 32,131 | 21.6 s |
| Develop default (`sparseBasis` on) | 35,658 | 35.4 s |
| Seed + existing search | 32,138 | 8.3 s |
| **Seed + (g), K = 10** | **31,700** | **3.7 s** (prototype) |

- **ecoli_core**: (g) reaches the exact minimum of 238 on 5 of 5 seeds. The plain search gives 255 and the develop
  default 242.
- **Acceptance**: every prototype basis passes the function's own acceptance test as `param.initialBasis`: 236/236
  kept, 0 rejected, target 3.93e-13.

## Technical Context

**Language/Version**: MATLAB R2026a (development); the code stays compatible with R2024b and later.

**Primary Dependencies**:
- COBRA Toolbox: `getNullSpace`/`nullSpaceOperator` (LUSOL, `lusol_obj`), `solveCobraLP`, `solveCobraMILP` (the MILP
  mode only), and the existing acceptance machinery (`partitionInitialBasis`).
- gurobi 13.0.3 is the nominated solver.
- No new dependency.

**Storage**: a new test fixture `test/verifiedTests/analysis/testTopology/greedyRecon3TfullRankFR.mat`, holding:
- `N` (5,795 × 8,734, sparse, nnz 38,121, 0.07 MB);
- a provenance struct (FR-011, R5).

The existing `greedySparseFixture.mat` (ecoli_core internal S, exact minimum 238) and `greedyBiasOffBaseline.mat`
are reused.

**Testing**: `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m` (extended, one file per function,
III-Naming); `testGreedyExtremeRayBasisResume.m` still passes; fast-mode `testAll` before and after.

**Target Platform**: Linux `glnxa64`, the LUSOL path. Windows and other architectures, and Linux without
`lusol_obj`, take the warned fallback.

**Project Type**: MATLAB library function.

**Performance Goals** (SC-001):
- Recon3T default median time at most 2 × 21.6 s.
- Sparsity takes precedence. Prototype: 3.7 s.

**Constraints**:
- Bit-for-bit reproduction of earlier releases with the documented parameters (SC-004).
- Warnings stay visible (VII-B).
- Every ray meets `status.acceptanceTarget`.

**Scale/Scope**: ecoli_core (d = 11) and Recon3T fullRankFR (d = 236). Harvey is out of scope; the default must not
regress it (R6).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.* **Status: PASS (pre and post design).**

- **Scientific code quality**:
  - The seed is an exact extreme-ray construction (R1).
  - Pooled rays are LP vertices of `{w >= 0, N'w = 0, a'w = 1}`, so they lie on extreme rays.
  - Independence is tested on `λ` coordinates.
  - Every ray still passes the unchanged acceptance test: non-negative, within the target, raises the rank.
  - `S`, `Z` and `Zpos` keep their documented meaning and orientation.
- **Testing and reproducibility**: in `testGreedyExtremeRayBasis.m`:
  - ecoli_core at the exact minimum 238 under the default;
  - Recon3T fixture complete, seeded 220, weight within the Gate 2 margin;
  - the no-LUSOL warning through a test hook;
  - bit-for-bit runs with the reproduction parameters;
  - initialBasis precedence, right mode, MILP mode on ecoli (certified 238).

  Plus the benchmark `measurements/benchmark.m` (5 seeds, both instances).
- **User experience and diagnostics**:
  - New `status` fields on every return path (contract).
  - One warning `greedyExtremeRayBasis:noLUSOL` per call that names `computer('arch')`.
  - printLevel 1 adds one summary line: seeded, pooled, LPs.
- **Performance and numerical integrity**:
  - The time goal is subordinate to sparsity and acceptance.
  - No verification step is skipped: seed and pooled rays go through `partitionInitialBasis`.
  - The MILP mode is bounded by `param.maxTime` and a per-MILP time limit.
- **External-solver configuration audit**: R7. The audit covers:
  - LUSOL (`nullSpaceOperator`): TRP pivoting, factor tolerance 1.5, gmscale on, kept as is;
  - gurobi LP: the λ-space LP is small and dense-ish, d free columns, defaults are fine;
  - gurobi MILP: integer objective, so `MIPGap` is 0 to certify, with a `TimeLimit` per MILP.
- **Spec-driven scope control**:
  - Edits: `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m` (local functions added in the
    same file), its test, and the new fixture.
  - Read-only: `getNullSpace.m`, `nullSpaceOperator*.m`, `external/`.
  - No new helper files in `src/`.
- **MATLAB coding standards**:
  - no `evalc`;
  - the warning uses an identifier and is visible;
  - try/catch rethrows with stack;
  - optional params use `isfield`, not `nargin`;
  - help text documents each new param and status field, with a CHANGE OF DEFAULT NUMERICAL BEHAVIOUR note (FR-009).
- **Parameter-setting fidelity**: N/A (no ported or literate output).
- **Alternative-runtime debt**: N/A (no runtime-specific path).
- **Artifact placement**:
  - the fixture goes beside the test;
  - prototypes and benchmark scripts go under `specs/<feature>/research` and `measurements`;
  - no generated output in `src/`;
  - benchmark logs go under `specs/<feature>/measurements`, as in earlier features.

## Project Structure

### Documentation (this feature)

```text
specs/20261115-192306-greedy-lusol-sparse-basis/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md, tasks.md, human-loop.md
├── contracts/greedyExtremeRayBasis-interface.md
├── checklists/ (requirements.md, numerics.md)
├── research/   (phase0Baseline.m/.csv/.log, phase0Options.m/.csv/.log, protoRemaining.m, protoCertify.m,
│                phase0Certify.m/.log, protoForced.m)
├── measurements/ (benchmark.m, benchmark.md, logs)
└── agent-runs/<UTC>-<short-name>/implementation-receipt.md
```

### Source Code (repository root)

```text
src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m      # edited
test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m       # extended
test/verifiedTests/analysis/testTopology/greedyRecon3TfullRankFR.mat       # new fixture (N + provenance)
```

**Structure Decision**: single-function change with local functions in the same file, following earlier
features. In `greedyExtremeRayBasis.m` the new step sits immediately after the existing `getNullSpace` call and the
`param.initialBasis` partition (current lines 592-626). It extends `keptBasis` before the search state is
initialised, so restarts, the checkpoint, the orthogonal bias and the stall remedies all treat the new rays as kept
vectors without change.

## Design

**New parameters** (all optional, `isfield` defaults):
- `lusolSeed` (true);
- `remainingDirections`: `'pooled'` (default) | `'search'` | `'milp'`;
- `remainingPoolSize` (20; changed from 10 during implementation, see the receipt);
- `milpTimeLimit` (300 s per MILP);
- `sparseBasis` default changes to false.

Contract in `contracts/greedyExtremeRayBasis-interface.md`.

**Every strategy starts from the LUSOL basis** (user direction, 2026-11-15): `'pooled'`, `'search'` and `'milp'` all
hold the LUSOL seed first, and `'milp'` starts from the seed plus the pooled completion. The only way to start without
it is `lusolSeed = false`, which exists to reproduce earlier releases bit for bit (FR-004), or LUSOL being unavailable
(warned, FR-003). The MILP exchange is never on by default.

**Flow, inserted after the supplied-basis partition**:

1. **LUSOL availability** (FR-003): `lusolAvailable = any(strcmp(computer('arch'), {'glnxa64','maci64'})) &&
   ~isempty(which('lusol_obj'))`, or the test hook `param.testHook.lusolUnavailable`.
   - If LUSOL is unavailable and `lusolSeed` or a non-`'search'` strategy is requested: one
     `warning('greedyExtremeRayBasis:noLUSOL', ...)` naming the architecture. Then there is no seed and `'pooled'`
     falls back to `'search'`. An explicit `'milp'` still runs its exchange (step 5) on the basis that the search
     returns, because the exchange needs only the basis, not LUSOL.
   - On Unix without `lusol_obj`, `getNullSpace` currently errors. The nullspace is then computed by
     `null(full(S'))`, which is today's Windows behaviour (R8).
2. **Private rows** (R1): for each column `j` of `Z`, `r_j` is the row, non-zero in column `j` only, with the largest
   `|Z(r_j,j)|`.
   - A column without one is not usable as a coordinate. That can only happen when LUSOL is not used.
   - In that case `'pooled'` falls back to `'search'`, and `status.remainingDirections` says so.
3. **Seed** (FR-001, R2): column `j` is sign-definite when `all(Z(:,j) >= -1e-9*max|Z(:,j)|)` (or `<=`, then
   flipped). Entries below that threshold are zeroed.
   - Seeds are appended after the supplied kept vectors.
   - They pass through `partitionInitialBasis` (FR-002, FR-005).
   - Supplied vectors keep precedence; seeds that do not raise the rank are reported as dependent.
4. **Pooled completion** (FR-006, R3), when `remainingDirections` is `'pooled'` or `'milp'` and rays are missing:
   - **Held set**: kept supplied vectors and seeds, with `λ`-coordinates `Λ`.
   - **Rounds**:
     - `U` = metabolites in no held ray's support and not marked unreachable;
     - pick `min(K, |U|)` metabolites at random (the only draws from the random stream);
     - for each, solve the λ-space LP: `min 1'*Z*λ` subject to `Z*λ >= 0` and `Z(i,:)*λ = 1`;
     - infeasible means unreachable, marked and never retried;
     - accept the sparsest candidate whose `λ` raises `rank(Λ)`.
   - **When U is exhausted**, anchor on the private rows of the basis vectors whose coordinate direction is least
     spanned, in one pool, accepted sparsest first while they raise the rank. As a last resort, complete with random
     directions `g` in the orthogonal complement of the rows of `Λ` (constraint `g'*λ = 1`, then `-g`); these are
     independent by construction. Added during implementation: random directions alone gave 33–36k on Recon3T.
   - **Pool greedy**: sort every candidate generated by support, rebuild the non-seed part by the matroid greedy
     rule, and keep it if it is no heavier.
   - **Acceptance**: the pooled rays pass through `partitionInitialBasis`. A rejected ray is simply missing, and the
     existing search finds it.
   - **Time**: bounded by `param.maxTime`; a cut-short state is reported.
5. **MILP exchange**, opt-in only (`'milp'`; R4):
   - For every ray except the caller's kept vectors (seeds included, which a certificate needs), in decreasing
     support, solve two MILPs (one per sign), with the cut `1'z <= nnz(ray) - 1`:
     `min 1'z` subject to `N'w = 0`, `1'w = 1`, `0 <= w <= z`, `z` binary, and `±g_k'w >= 1e-3`, where
     `g_k = B'((BB')\e_k)` scaled to the ray's unit mass.
   - Solve each MILP with `feasTol = intTol = 1e-9` and `MIPGap = 0` (R7).
   - Verify each candidate exactly on its support `S`: `null(full(N(S,:)'))`, then an LP for a non-negative vector
     with coordinate `>= δ`. The verified vector is the candidate, never the MILP's `w` (R4: default tolerances gave
     a false support of 423 for a true 5,353).
   - Replace the ray when the verified candidate is strictly sparser and passes acceptance; repeat until a full pass
     makes no replacement.
   - `status.globalMinimumCertified` is true only when every MILP of the final pass was solved to optimality.
   - The tolerance caveat is in the contract: replacements whose coordinate is below 1e-3 per unit mass are not
     considered.
   - Bounded by `milpTimeLimit` and `maxTime`.
6. The **existing search** runs only for rays still missing. It is unchanged, including `sparseBasis` when the caller
   sets it to true.

**Reproduction** (SC-004):
- `lusolSeed = false, remainingDirections = 'search', sparseBasis = true` reproduces develop `1cf14bd32`.
- The same with `sparseBasis = false` reproduces the release before 20261114-235801.
- Both are verified against `greedyBiasOffBaseline.mat` and a new seeded reference.

## Complexity Tracking

No violations.
