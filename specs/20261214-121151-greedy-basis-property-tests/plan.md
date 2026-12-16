# Implementation Plan: Property checks, not reference bases, in the greedyExtremeRayBasis tests

**Branch**: `20261214-121151-greedy-basis-property-tests` | **Date**: 2026-12-14 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261214-121151-greedy-basis-property-tests/spec.md`

## Summary

Three sections of the greedyExtremeRayBasis tests require the returned non-negative nullspace basis
to equal one stored from another run (bias off, `greedyBiasOffBaseline.mat`; reproduction,
`greedyReproductionReference.mat`; iDopaNeuroC, `greedyIDopaNeuroCLeftBaseline.mat`). Such a basis is
never unique (positive rescaling; other choices of extreme rays), so each comparison is replaced by
assertions of the properties every valid answer has: `checkNullspaceBasis` returns `valid`
(non-negative, every ray within the function's acceptance target, rank = number of rays = nullity),
every ray is extreme (all three sections run the LP search, FR-005 = B), and two identically seeded
calls in the session agree bit for bit. Each property has a negative control. Unused helpers and the
three reference files are deleted, and the remaining exact comparisons of computed rays (F2, F4) gain
a comment stating why the cone leaves no other choice (FR-014). Test files only; no `src/` change.

## Technical Context

**Language/Version**: MATLAB; verified on R2026a and R2025a locally, R2024b on CI

**Primary Dependencies**: COBRA Toolbox `greedyExtremeRayBasis`, `checkNullspaceBasis`
(src/analysis/topology/extremeRays/optimalRays), `prepareTest`; an LP solver (gurobi on CI and locally)

**Storage**: three test fixture `.mat` files deleted; `greedySparseFixture.mat` and
`greedyRecon3TfullRankFR.mat` (input matrices) kept

**Testing**: the two tests run by name as CI runs them (`cd test; runScriptFile([name '.m'])`, or
`run` from the test folder); `testCheckNullspaceBasis` as a guard on the oracle

**Target Platform**: Linux, MATLAB headless (CI Docker runner, R2024b + gurobi 12)

**Project Type**: scientific MATLAB toolbox; test-suite change

**Performance Goals**: SC-005: each test's wall time within +10% or +5 s (whichever is larger) of its time on 25990cea6 (amended at Gate 3)

**Constraints**: no `src/` edit (FR-011); exact copied-ray checks untouched (FR-008); MATLAB standards
VII-A..C in the new test code

**Scale/Scope**: 2 test files (~1774 + ~291 lines); 3 sections rewritten; ~8 + 4 local functions
removed, 1 added per file; 3 `.mat` files deleted; comments at 3 class-(d) comparisons

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality**: no formulation, solver or interface boundary changes. The tests now
  assert the mathematical contract (non-negative basis of the nullspace, full rank, extreme rays)
  rather than one realisation; this is Principle I applied to tests.
- **Testing and reproducibility**: Principle III: "equality asserts are for integer/discrete values
  only" and "optimization tests MUST verify that a returned solution actually satisfies the imposed
  constraints". Narrowest checks: `testGreedyExtremeRayBasisResume` (291 lines, ~minute), then
  `testGreedyExtremeRayBasis`, then `testCheckNullspaceBasis`. Seeds stay fixed (determinism
  check). Reproducibility script: `research/probeProperties.m`.
- **User experience and diagnostics**: failure messages name the configuration and the property
  (`checkNullspaceBasis` `report.message`, ray index for extremality). Console output stays at
  `printLevel = 0`; one `fprintf` line per section as today.
- **Performance and numerical integrity**: added cost measured (research R3): one extra seeded call
  per configuration (<= 2.8 s) and checks (<= 0.35 s). No debug/verification step is removed from the
  function; the test's own trace-on-failure (`reproductionTrace`) goes with the comparison it served.
- **External-solver configuration audit**: N/A. No solver option is set or changed; the sections keep
  their current solver parameters (`'solver', 'gurobi'` where set today).
- **Dependency minimisation**: gurobi: the bias-off and reproduction sections currently run only with
  gurobi because the references were recorded with it. With property checks they hold for any LP
  solver; they now run with the LP solver `prepareTest('needsLP', true)` provides (FR-009), so the
  gurobi-only gating of these two sections is removed. Their `'solver', 'gurobi'` option is dropped
  likewise. No new dependency.
- **Spec-driven scope control**: edit only
  `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m` and
  `testGreedyExtremeRayBasisResume.m`; delete the three `.mat` files beside them. Read-only: all of
  `src/`, other tests, earlier features' `specs/` folders (their generators stay).
- **MATLAB coding standards**: no `evalc` added (VII-A); no warning suppressed (VII-B); no new
  `try/catch` (VII-C); the new local function uses `exist(...,'var')` defaults if any (VII-D);
  `check_matlab_code` on both files before and after, no new messages. Skill consulted:
  `matlab-core:matlab-testing` for assertion style only.
- **Parameter-setting fidelity**: N/A (no ported or literate output).
- **Alternative-runtime debt**: N/A.
- **Artifact placement**: no file created under `src/`; test helper code stays inside the test files
  (research R9); research scripts and verification logs stay under this feature's `specs/` folder;
  three fixtures removed from beside their tests.

**Gate result**: PASS, no violations.

**Post-design re-check**: PASS. The design (research R1-R10) adds no dependency and no file outside
the two tests; the one judgement call, removing the gurobi-only gating (FR-009), follows from the
spec and is recorded above.

## Design

### D1. The property assertion (`assertValidBasis`, local function in each test)

Inputs: `model`, `Zpos`, `status`, `param` (as passed to `greedyExtremeRayBasis`), `label` (text for
messages), `checkExtreme` (true when every ray is from the LUSOL seed or the LP search).

1. `status.outcome` is `'complete'`; else fail naming the outcome (spec edge case "incomplete run").
2. `report = checkNullspaceBasis(model, Zpos, struct('printLevel', 0, 'leftRight', leftRight,
   'internalStoichiometriMatrixLeftNullspace', <as param>))`; require `report.outcome == 'valid'`,
   failing with `report.message` and `label`.
3. Require `report.rankB == nRays == report.nullity` and `status.raysFound == report.nullity`
   (FR-004), where `nRays` is `size(Zpos, 1)` (left) or `size(Zpos, 2)` (right).
4. If `checkExtreme`, for each ray (left orientation, `Sop` as `checkNullspaceBasis` builds it)
   require `nnz(s) - rank(full(Sop(s, :))) == 1` with `s = ray > 0`; fail naming the ray index.
5. Return the verdicts, so negative controls can assert which property failed.

Contract: [contracts/assertValidBasis.md](contracts/assertValidBasis.md).

### D2. Determinism (FR-007)

In each replaced section, after the first call: `rng(<same seed>)`, call again with the same
arguments, `assert(isequal(Zpos2, Zpos) && isequal(status2.raysFound, status.raysFound) &&
isequal(status2.nLPSolves, status.nLPSolves))`. Counts are compared here because both runs are in
one session (class b), unlike the stored counts that go. Section 1b keeps `nRestarts == 0` as the
precondition of this check (research R10).

### D3. Negative controls (FR-006, SC-003)

Once, in `testGreedyExtremeRayBasis.m`, on the reproduction P basis (research R5): negative entry,
residual too large, duplicate ray, missing ray, non-extreme ray (row 1 := row 1 + row 2). Each
asserts that the assertion rejects it and that the failed property is the expected one, via
`assertValidBasis`'s returned verdicts (no `try/catch` needed).

### D4. Sections rewritten

| Section | Today | After |
|---|---|---|
| `testGreedyExtremeRayBasis.m` "Orthogonal bias and sparse basis off" | loads `greedyBiasOffBaseline.mat`; per baseline: gurobi only, bit-for-bit `Zpos`, counts | for left (ecoli `S`) and right (ecoli `S'`), the same call and seed as the baseline used (seeds and `leftRight` written in the test, read once from the file during implementation): D1 with `checkExtreme = true`, D2; keep the "bias off, no biased objective" status assertion |
| `testGreedyExtremeRayBasis.m` "Reproduction of earlier releases" | P and D vs `greedyReproductionReference.mat`, counts, trace, negative controls of comparison and trace | renamed "Search settings of earlier releases: valid and reproducible": P and D, D1 with `checkExtreme = true`, D2, keep the `lusolSeed off / search` status assertion; then D3 |
| `testGreedyExtremeRayBasisResume.m` section 1b | iDopaNeuroC vs `greedyIDopaNeuroCLeftBaseline.mat` up to rounding, path counts | same call and skip; D1 with `checkExtreme = true`, D2; `fprintf` reports rays and validity |

### D5. FR-014 comments

Add a comment at F2 (l. 801-802 and the right-mode 882) and F4 (l. 837, 848) stating the cone's
extreme rays (research R6, verified by enumeration during implementation). No assertion changes.

### D6. Headers (FR-012)

Rewrite the comments of the replaced sections and the Resume header's "Purpose" bullets that cite
the references: state that the basis is checked by its properties, why no stored basis is compared
(non-uniqueness), and that copied rays are still compared exactly. The "Known defects documented"
entries are unchanged.

## Project Structure

### Documentation (this feature)

```text
specs/20261214-121151-greedy-basis-property-tests/
├── spec.md
├── plan.md              # this file
├── research.md          # R1-R10, measurements
├── data-model.md
├── quickstart.md
├── contracts/
│   └── assertValidBasis.md
├── research/
│   └── probeProperties.m
├── checklists/requirements.md
├── human-loop.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
test/verifiedTests/analysis/testTopology/
├── testGreedyExtremeRayBasis.m         # edited: two sections, helpers, comments
├── testGreedyExtremeRayBasisResume.m   # edited: section 1b, helpers, header
├── greedyBiasOffBaseline.mat           # deleted
├── greedyReproductionReference.mat     # deleted
├── greedyIDopaNeuroCLeftBaseline.mat   # deleted
├── greedySparseFixture.mat             # kept (input matrix)
└── greedyRecon3TfullRankFR.mat         # kept (input matrix)
```

**Structure Decision**: test-only change inside the existing test folder; no `src/` file.

## Complexity Tracking

No constitution violations.
