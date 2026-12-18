# Implementation Plan: Certified zero flux entries

**Branch**: `20261216-143300-certified-zero-flux` | **Date**: 2026-12-16 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261216-143300-certified-zero-flux/spec.md`

## Summary

`cycleFreeFlux`'s default regularised repair leaves loop flux of 0.5–5 × feasTol. Downstream code then decides "nonzero" with one scalar threshold set at the same scale. This plan has two parts:

- **Exact zeros (research R2).** After the regularised QP, solve one LP with the same constraints. That LP fixes every off-support internal flux to exactly zero and minimises the internal 1-norm. It falls back visibly to the QP result if it fails.
- **Per-reaction zero rule (R4).** A new function, `classifyFluxSign`, uses eps_j = τ / max_i |A_ij| with a joint check, where τ = 10·feasTol. It chooses the polishing support and replaces the scalar tests in `findThermoConsistentFluxSubset` and `optCardThermo`.

Both are on by default. This is an approved, documented behaviour change (FR-013), and switches restore the old behaviour.

## Technical Context

**Language/Version**: MATLAB. R2026a locally, R2024b on CI.

**Primary Dependencies**: COBRA solver interface: `solveCobraLP` (new polishing LP) and `solveCobraQP` (existing). gurobi by default; solver-independent.

**Storage**: N/A. Verification logs go under `specs/<feature>/verification/`.

**Testing**: `test/verifiedTests` scripts using `prepareTest`. Run by name: `testClassifyFluxSign`, `testCycleFreeFlux`, `testCheckModelProperties`.

**Target Platform**: Linux (local and CI Docker).

**Project Type**: Library (scientific toolbox).

**Performance Goals**: `findThermoConsistentFluxSubset` on Recon3D at most 25% slower (SC-004).

**Constraints**:
- Returned flux satisfies steady state, bounds and coupling to τ (absolute, ∞-norm).
- Off-support entries are exactly zero.
- Existing two-output calls and parameters stay compatible.

**Scale/Scope**:
- 3 source files edited, 1 source file added.
- 2 tests edited, 1 test added.
- `test/known-defects.md` regenerated.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality**:
  - The flux v keeps its meaning. Polishing only removes flux the cycle-free problem does not need, under the same S, b, C, d, bounds and objective condition. Status semantics are kept: `polishInfo.stat`/`origStat` come from `solveCobraLP`.
  - Two output-changing defaults are approved under Principle II by the spec (Clarifications, FR-013): `exactZero = true` and `nonZeroRule = 'perReaction'`. The old behaviour is restored with `exactZero = false`, and with `nonZeroRule = 'scalar'` plus `epsilon = 0`.
- **Testing and reproducibility**:
  - Tests, narrowest first: `testClassifyFluxSign` (no solver), then `testCycleFreeFlux` (loop, forced and fallback sections), then `testCheckModelProperties` (loop section, seeds 1–5).
  - Assertions check constraint satisfaction, exact zeros (a discrete property) and classification. No stored vectors (III).
  - Seeds are fixed.
  - Recon3D and e_coli_core before/after evidence goes in `verification/`.
- **User experience and diagnostics**:
  - A fallback prints a warning at printLevel ≥ 1 and is always recorded in `polishInfo`.
  - No new output at printLevel 0.
  - Help text documents the change.
- **Performance and numerical integrity**:
  - One extra LP per flux vector, measured on Recon3D (SC-004, at most 25%). Correctness comes first.
  - The polishing LP cannot weaken the result. Its constraints are the hard (unrelaxed) versions, and its objective condition is relaxed only by feasTol·|c0'v0| in the correct direction.
  - No verification step is removed.
- **External-solver configuration audit**: Research R7.
  - gurobi through `solveCobraLP`: Method −1 (default, concurrent) with crossover, FeasibilityTol and OptimalityTol of 1e-6, presolve on.
  - The problem is a sparse continuous LP of size (n + p) × (m + clt + 1 + 2p).
  - No default is mismatched. Exactness comes from the bounds, not the algorithm.
  - Representative instances: the loop model and Recon3DModel_301.
- **Dependency minimisation**: None new.
  - Tests declare `prepareTest('needsLP', true, 'needsQP', true)` for the `cycleFreeFlux` sections, because the regularised approach is a QP.
  - `testClassifyFluxSign` needs no solver.
- **Spec-driven scope control**:
  - **Edit**:
    - `src/analysis/thermo/thermoFBA/cycleFreeFlux.m`
    - `src/analysis/thermo/findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m` (default and classification lines 470–476, plus help text)
    - `src/analysis/thermo/optCardThermo/optCardThermo.m` (line 1524, the `cycleFreeFluxParam` pass-through at 1444–1447, plus help text)
    - `test/verifiedTests/analysis/testThermo/testCycleFreeFlux.m`
    - `test/verifiedTests/reconstruction/testCheckModelProperties/testCheckModelProperties.m`
    - `test/known-defects.md` (regenerated)
  - **Add**:
    - `src/analysis/thermo/thermoFBA/classifyFluxSign.m`
    - `test/verifiedTests/analysis/testThermo/testClassifyFluxSign.m`
  - **Read-only**:
    - `checkThermoFeasibility.m` (passes param through unchanged)
    - `checkModelProperties.m`
    - solver interface files
    - the existing QP/LP rows of `cycleFreeFlux`. Known defects 1–3 there are not fixed (III-Defects).
- **MATLAB coding standards**:
  - No evalc; warnings visible; try/catch rethrows with `ME.stack`; no nargin (use `exist`/`isfield`, as the files already do).
  - Run `checkcode` before and after. The matlab-review-code skill is available for review.
- **Parameter-setting fidelity**: N/A (no ported or literate output).
- **Alternative-runtime debt**: N/A.
- **Artifact placement**:
  - The new src function goes beside `cycleFreeFlux` (thermoFBA).
  - The new test goes in `test/verifiedTests/analysis/testThermo/`.
  - Verification logs and scripts go in `specs/<feature>/verification/`. The baseline `.mat` evidence there is untracked or small; nothing goes to `results/`.

Gate result: **PASS**. The Principle II behaviour change is approved in the spec, so no violation is left to justify.

## Project Structure

### Documentation (this feature)

```text
specs/20261216-143300-certified-zero-flux/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/classifyFluxSign.md, contracts/cycleFreeFlux.md
├── checklists/requirements.md
├── human-loop.md
├── verification/              # logs, loopResidue.m, before/after evidence
└── tasks.md                   # /speckit-tasks
```

### Source Code (repository root)

```text
src/analysis/thermo/
├── thermoFBA/
│   ├── cycleFreeFlux.m            # edit: exact-zero LP, polishInfo output, exactZero/zeroMargin params
│   └── classifyFluxSign.m         # new: per-reaction / scalar zero rule
├── findThermoConsistentFluxSubset/
│   └── findThermoConsistentFluxSubset.m   # edit: classification via classifyFluxSign, nonZeroRule
└── optCardThermo/
    └── optCardThermo.m            # edit: line 1524 count, pass exactZero to cycleFreeFlux

test/verifiedTests/
├── analysis/testThermo/
│   ├── testCycleFreeFlux.m        # edit: loop, forced, fallback, exactZero=false sections; exemption lines
│   └── testClassifyFluxSign.m     # new
└── reconstruction/testCheckModelProperties/
    └── testCheckModelProperties.m # edit: loop-model section (seeds 1–5, both rules)
```

**Structure Decision**: The existing toolbox layout. The new helper lives with the thermoFBA functions that use it.

## Phases

1. **Baseline evidence** (quickstart step 1), before any src edit.
2. **US3 foundation**: `classifyFluxSign` and its test. Both later stories use it.
3. **US1**: the exact-zero LP in `cycleFreeFlux` and the `testCycleFreeFlux` sections.
4. **US2**: classification in `findThermoConsistentFluxSubset` and `optCardThermo`, plus the `testCheckModelProperties` loop section.
5. **Polish**:
   - help text (FR-013);
   - `checkcode`;
   - known-defects regeneration;
   - after-evidence: e_coli_core, Recon3D and SC-006;
   - PR text with the PR #2742 relationship (R8).

## Complexity Tracking

No violations.
