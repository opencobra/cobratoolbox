# Implementation Plan: Fix the two CI failures of the certified zero flux pull request

**Branch**: `20261218-204616-certify-witness-ci-fixes` | **Date**: 2026-12-18 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261218-204616-certify-witness-ci-fixes/spec.md`

## Summary

Two CI failures of pull request #2744. (1) `certifyFluxSigns` accepts a correction that moves
an entry past its bound by less than `certTol`, then clips the entry, which leaves a residual
above `certTol`; the drop step then zeroes whole rows and the witness collapses. Fix: an entry
the correction moves outside its bounds by any amount is held fixed and the correction is
repeated (the existing mechanism for entries moved further), so clipping changes nothing.
(2) `testCycleFreeFlux` checks a flux from the regularised problem to `feasTol`, which is
also the solver's own feasibility tolerance: no margin. Fix in the test: a named
regularised-path tolerance of 10*`feasTol`, used only where the flux can come from the
regularised problem. Then measure every tolerance-based assertion of both tests over seeds and
gurobi thread settings, since CI never ran their later sections.

## Technical Context

**Language/Version**: MATLAB R2025a (CI: the matlab-cov Docker image)

**Primary Dependencies**: COBRA Toolbox; gurobi (11.0.3 locally; CI version not visible);
pdco (submodule)

**Storage**: N/A

**Testing**: COBRA test scripts run by name as `test/runTestSuite_Actions.m` does; MATLAB
profiler for line coverage; `known_defects.py --check`; `checkcode`

**Target Platform**: Linux (local and CI)

**Project Type**: library

**Performance Goals**: no measurable change; `certifyFluxSigns` may take a few more passes
(bounded by its existing 50) on inputs that touch a bound

**Constraints**: MATLAB only through `~/.local/bin/matlab-safe`; in this worktree, initialise
with `initCobraToolbox(false, 'agent')` and probe the solvers afterwards (agent mode never
calls `savepath`, so the user's saved path is not changed)

**Scale/Scope**: one source line (plus help text) in `certifyFluxSigns.m`; test changes in
`testCycleFreeFlux.m`; `testCertifyFluxSigns.m` only if the measurement requires it

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality**: the correction step of `certifyFluxSigns` (a least-norm
  solve on the rows that must hold as equalities). The change only makes the existing
  "hold entries that leave their bounds" rule strict; the certificate condition (witness
  meets rows and bounds to `certTol`, |Delta_j| < |v_j|, |w_j|·scale > `certTol`) is
  unchanged. No interface change (Principle II).
- **Testing and reproducibility**: test-first: both tests by name on the base (expected:
  `testCertifyFluxSigns` fails at line 130; `testCycleFreeFlux` passes locally but with a
  margin of 5%, which is recorded as the reproduction of the CI failure). After the fix: both
  by name, the seed-3 trace, the margin measurement (seeds 1:20 x Threads {1, 2, 4, default}),
  the callers' test `testCheckModelProperties`, coverage of `certifyFluxSigns`. Logs under
  `verification/`.
- **User experience and diagnostics**: no new output; the printed summary line of
  `certifyFluxSigns` is unchanged.
- **Performance and numerical integrity**: solution quality is not traded for anything: the
  witness must still meet `certTol`; no tolerance of `certifyFluxSigns` is loosened. The test
  tolerance raised in `testCycleFreeFlux` applies only to fluxes from the regularised problem,
  whose residual the solver bounds by its own feasibility tolerance (= `feasTol`) on its
  scaled problem; results that `cycleFreeFlux` checks to `feasTol` before returning keep
  `feasTol`.
- **External-solver configuration audit**: gurobi is called by the tests through
  `solveCobraLP`/`solveCobraQP` with the toolbox defaults (FeasibilityTol = OptimalityTol =
  `feasTol` = 1e-6); the tests' barrier case sets Method = 2, Crossover = 0. Only the
  measurement varies Threads (1, 2, 4, default) to emulate run-to-run variation of the
  barrier path; no solver setting of the toolbox changes. pdco: defaults, unchanged.
- **Dependency minimisation**: gurobi is already an optional test dependency of both tests
  (declared through `prepareTest`/`useSolversIfAvailable`); nothing added.
- **Spec-driven scope control**: edit `src/analysis/FBA/certifyFluxSigns.m`,
  `test/verifiedTests/analysis/testThermo/testCycleFreeFlux.m`, and (only if needed)
  `test/verifiedTests/analysis/testFBA/testCertifyFluxSigns.m`; feature folder. Read-only:
  `cycleFreeFlux.m` and every other file. Never stage the submodule links, `CLAUDE.md` or
  `.specify/feature.json`.
- **MATLAB coding standards**: no `evalc` shadowing, warnings visible, no `nargin` added; the
  edit keeps the existing style of the function.
- **Parameter-setting fidelity**: N/A.
- **Alternative-runtime debt**: N/A.
- **Artifact placement**: measurement and run scripts and their logs go in the feature folder
  `verification/` (records of this feature), not in `src/` or `test/`.

Post-design re-check: unchanged; no violation.

## Project Structure

### Documentation (this feature)

```text
specs/20261218-204616-certify-witness-ci-fixes/
├── spec.md
├── plan.md
├── research.md
├── quickstart.md
├── contracts/certifyFluxSigns.md
├── tasks.md
├── verification/        # run scripts and logs
├── review.md
├── pr-note.md
└── agent-runs/<UTC>-implement/implementation-receipt.md
```

### Source Code (repository root)

```text
src/analysis/FBA/certifyFluxSigns.m                              # line 164 and help NOTE
test/verifiedTests/analysis/testThermo/testCycleFreeFlux.m       # regularised-path tolerance
test/verifiedTests/analysis/testFBA/testCertifyFluxSigns.m       # only if the measurement requires
```

**Structure Decision**: existing files only. No data model (no new data entities).

## Complexity Tracking

No constitution violation to justify.
