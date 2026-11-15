# Feature Specification: Seed greedyExtremeRayBasis from a LUSOL nullspace and sparsify the remaining directions

**Feature Branch**: `20261115-192306-greedy-lusol-sparse-basis`

**Created**: 2026-11-15

**Status**: Draft

**Input**: User description: "seed from getNullSpace by default, but warn if LUSOL not available on that
computer('arch'). sparsify the rest for the last directions, biasing to the directions needed. try and benchmark a
variety of options given a LUSOL left nullspace. Always use the Recon3T_problem_3_fullRankFR.mat for tests and
benchmarking as well as ecoli core."

The function is `greedyExtremeRayBasis`
(`src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`). It follows features
20261114-195926-greedy-orthogonal-directions and 20261114-235801-sparse-left-nullspace-basis.

## Background

`greedyExtremeRayBasis` returns a non-negative basis `Zpos` (`d x m`, left mode) of the left nullspace of a
stoichiometric matrix `N` (`m x n`), with `d = m - rank(N)`. It finds the basis one extreme ray at a time by solving
LPs. Each ray must be non-negative, meet the derived accuracy target, and be linearly independent of the rays already
held.

The function already computes a linear (signed) nullspace basis `Z` with `getNullSpace`. On Linux and macOS
`getNullSpace` uses a sparse LUSOL factorisation. The columns of that basis have a special structure:

- After a row permutation, the basis is `[X; I]`. Each column `z_j` has a single identity entry on one "free"
  metabolite `j`, and its other non-zeros lie only on the pivot metabolites `B`.
- So `z_j` is the only nullspace vector, up to scale, whose support lies in `B ∪ {j}`. It is a *fundamental
  circuit*: no other nullspace vector has a support strictly inside it.
- The extreme rays of the cone `{y ≥ 0 : yᵀN = 0}` are exactly its non-negative circuits. A sign-definite LUSOL column
  (after a sign flip if needed) is therefore an **exact extreme ray**, obtained without an LP.
- The identity block also makes these columns linearly independent of each other.

A mixed-sign column is not in the cone and cannot be used directly. In general no single pivot set makes every
fundamental circuit non-negative, so the LUSOL basis can seed the search but cannot replace it.

Evidence gathered before this specification (MATLAB R2026a, gurobi, `rng(1)`, develop at `1cf14bd32`, current
defaults including `param.sparseBasis = true`; single runs):

| Instance | Left nullity `d` | Sign-definite LUSOL columns | Their total nnz | Mixed-sign columns |
|---|---|---|---|---|
| ecoli_core (consistent internal `N`) | 11 | 6 (all positive) | — | 5, median 55 nnz |
| Recon3T_problem_3_fullRankFR (`N = model.S(:, model.SConsistentRxnBool)`, 5,795 × 8,734) | 236 | **220** (all positive) | 1,236 | 16, median 13 nnz, largest 5,282 |

On Recon3T fullRankFR, supplying the 220 columns through the existing `param.initialBasis`:

| | Outcome | Rays | Basis nnz | Wall time |
|---|---|---|---|---|
| Plain search | complete | 236 | 31,699 | 30.0 s |
| Seeded with 220 LUSOL columns | complete | 236 | 31,703 | 12.8 s |

All 220 seeds were kept; none were rejected for accuracy or dependence. Seeding cut the time by about 2.3x but left the
weight unchanged: the 220 seeded rays hold 1,236 non-zeros, while the last 16 rays hold about 30,500, roughly 1,900
each. **The remaining weight is concentrated in the few directions the LUSOL seed does not cover**, which is the target
of the sparsification in this feature.

Relation to the previous feature: 20261114-235801 added `param.sparseBasis` (default true). On prepared Harvey it
produced a basis about 4x heavier than the baseline and did not finish. The maintainer decided to set that default to
off and fix it in a follow-up (`specs/20261114-235801-sparse-left-nullspace-basis/human-loop.md`, 2026-11-15). The
default of `param.sparseBasis` is still `true` on develop.

## Clarifications

### Session 2026-11-15

- Q: How does this feature relate to `param.sparseBasis`, whose default the maintainer decided to turn off? → A: It
  subsumes it. `param.sparseBasis` defaults to false, the new sparsification becomes the default sparsity aim, and the
  earlier aim stays as an opt-in, benchmarked option (FR-010).
- Q: How do automated tests obtain Recon3T fullRankFR? → A: A slim fixture under `test/` holds only `N` and its
  provenance; benchmarks load the full instance (FR-011).
- Q: Which remaining-directions strategy, and is an exact method wanted? → A: The pooled strategy (option (g)) is the
  default. An exact MILP exchange that certifies the global minimum is available only when explicitly requested,
  never by default. Every strategy starts from the LUSOL basis (FR-001, FR-006, FR-014).
- Q: What wall-time bound must the new default meet on Recon3T fullRankFR? → A: Sparsity matters more than time. The
  default is the sparsest option whose median time is at most 2x that of the current plain search (SC-001). This
  replaces an earlier answer of "no slower than the plain search".

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The search starts from the exact extreme rays already present in the LUSOL nullspace (Priority: P1)

A modeller computes a non-negative left nullspace basis (conserved moieties) of a genome-scale model. By default the
search first takes every sign-definite column of the LUSOL nullspace basis as an accepted ray. LPs are spent only on the
directions those columns do not cover. The modeller gets the same kind of verified basis, faster.

**Why this priority**: The search becomes about 2.3x faster on Recon3T with no loss of accuracy or completeness. The
seed is also the starting point for Story 2.

**Independent Test**: On ecoli_core and on Recon3T fullRankFR, run with default parameters. Check that the seeded rays
are reported in `status`, that they are exact extreme rays (non-negative, accurate, independent), and that the basis is
complete and verified.

**Acceptance Scenarios**:

1. **Given** a model on a computer where LUSOL is available, **When** the function runs with default parameters,
   **Then** every sign-definite LUSOL nullspace column that meets the acceptance test is kept as a ray of `Zpos`, and
   `status` reports how many were seeded, kept and rejected.
2. **Given** the same model, **When** the seed is turned off by a parameter, **Then** the function behaves exactly as
   before this feature, with the same random stream and results for the same seed.
3. **Given** a computer where LUSOL is not available (for `computer('arch')` values that have no LUSOL, or where the
   LUSOL interface is missing from the path), **When** the function runs with default parameters, **Then** it issues
   a visible warning that names the architecture and says the LUSOL seed is skipped, and it completes the search
   without the seed.
4. **Given** a supplied `param.initialBasis`, **When** the LUSOL seed is also on, **Then** the supplied vectors are kept
   first, in their supplied order, and only LUSOL rays that raise the rank are added after them.

---

### User Story 2 - The remaining directions get sparse rays, biased to the directions still needed (Priority: P2)

After the seed, a few directions of the nullspace are not yet covered. The search aims its LPs at those directions,
and aims each one for a ray with few non-zeros. The final basis is sparser than both the plain search and the seeded
search.

**Why this priority**: On Recon3T fullRankFR the last 16 rays carry about 96% of the basis weight. Reducing them is
the main way to make the basis sparser and easier to interpret.

**Independent Test**: On ecoli_core, compare the basis weight with the exact minimum, obtained by enumerating all
extreme rays. On Recon3T fullRankFR, compare the weight and time of the new default with the plain search and with the
seeded search, over the same seeds.

**Acceptance Scenarios**:

1. **Given** the seeded rays, **When** the search continues, **Then** each LP is aimed at a direction that the held
   rays do not span, and every accepted ray is non-negative, meets the accuracy target and raises the rank.
2. **Given** Recon3T fullRankFR and the benchmark seeds, **When** the new default runs, **Then** the median basis weight
   is strictly below that of the seeded-only search, by the margin fixed at Gate 2 (SC-002).
3. **Given** ecoli_core, **When** the new default runs, **Then** the basis weight is within the margin of the exact
   minimum fixed at Gate 2 (SC-003).

---

### User Story 3 - A benchmark compares the options available once a LUSOL nullspace is known (Priority: P3)

A maintainer chooses the default strategy from evidence. Several strategies for the remaining directions are run on
ecoli_core and on Recon3T fullRankFR, and their basis weight, wall time, LP count and completeness are recorded in one
table.

**Why this priority**: The best way to cover the remaining directions is not known in advance. The benchmark decides
the default and records why.

**Independent Test**: A reproducible benchmark script runs every option on both instances over a fixed set of seeds
and writes one table plus a log.

**Acceptance Scenarios**:

1. **Given** the two instances, **When** the benchmark runs, **Then** it reports, for each option and seed: outcome,
   number of rays, basis weight (nnz), largest ray support, wall time and number of LPs.
2. **Given** the benchmark result, **When** the default is chosen, **Then** the choice and its evidence are recorded in
   the feature's measurements, and options that lose are kept only if the plan justifies them.

---

### Edge Cases

- **No LUSOL**: `computer('arch')` is Windows, or the LUSOL interface is not on the path. The function warns visibly
  and runs without the seed. The warning is not suppressed and is issued once per call.
- **Every LUSOL column is sign-definite**: the basis is complete without any LP, and the sparsification step has
  nothing to do. `status` says so.
- **No LUSOL column is sign-definite**: the seed adds nothing, and the search runs as before on all directions.
- **Negative-sign columns**: a column whose entries are all non-positive is used after its sign is flipped.
- **Tiny entries of the wrong sign** from round-off: a column is sign-definite only within a tolerance tied to the
  accuracy target. Its clipped form must still pass the existing acceptance test, or it is rejected and reported, as
  with any supplied vector.
- **Right-nullspace mode** (`param.leftRight = 'right'`): the seed and the sparsification apply identically, as all
  earlier guarantees do.
- **Badly scaled `N`**: when the function already returns `outcome = 'badlyScaled'`, the seed is not attempted.
- **Time budget**: when `param.maxTime` ends the search, the seeded rays and every ray accepted so far are returned and
  checkpointed, as now.
- **`param.sparseBasis = true` set explicitly**: the earlier anchored construction runs after the seed, in place of the
  new sparsification (FR-010).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: By default, the function MUST seed the basis with the sign-definite columns of the LUSOL nullspace basis
  it already computes, flipping all-non-positive columns, before solving any LP.
- **FR-002**: Every seeded column MUST pass the same acceptance test as every other ray: non-negative, meets
  `status.acceptanceTarget`, and raises the rank. A column that fails MUST be rejected and reported in `status`, never
  returned.
- **FR-003**: When LUSOL is not available on the computer, the function MUST issue a visible warning naming
  `computer('arch')` and stating that the LUSOL seed is skipped, then continue without the seed. The warning MUST NOT
  be suppressed (Constitution VII-B).
- **FR-004**: A parameter MUST turn the seed off. With the seed off, and with any new sparsification off, the function
  MUST reproduce the results of the previous release exactly for the same random seed.
- **FR-005**: Vectors supplied through `param.initialBasis` MUST keep precedence: they come first, in supplied order,
  and LUSOL columns are added only where they raise the rank.
- **FR-006**: After the seed, the search MUST aim its LPs at directions the held rays do not span, and MUST aim each
  remaining ray for few non-zeros.
- **FR-007**: The feature MUST benchmark at least the following options for the remaining directions, on ecoli_core
  and Recon3T fullRankFR, over a fixed set of seeds:
  - (a) seed only, then the existing search;
  - (b) seed, then LPs anchored on the free metabolite of each mixed-sign LUSOL column, which is the uncovered
    direction that column names;
  - (c) seed, then a minimum-support LP posed in nullspace coordinates, with `y = Zλ`, so the variables number `d`,
    not `m`;
  - (d) seed, then repair of each mixed-sign LUSOL column by combining it with held rays or by exchanging its pivot;
  - (e) any of the above followed by the existing exchange pass.

  The plan MAY add options; it MUST justify dropping any of these.
- **FR-008**: `status` MUST report the seed and the sparsification. At least:
  - whether the seed was attempted, and why not if it was not;
  - columns that were sign-definite, kept and rejected;
  - rays found by LP;
  - the strategy used for the remaining directions;
  - `basisNonzeros`.

  Earlier `status` fields MUST keep their meaning.
- **FR-009**: The function header MUST carry a "CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, November 2026" note for this
  feature, as earlier features did. It MUST state the measured effect and the parameter values that reproduce earlier
  results (Constitution II).
- **FR-010**: This feature subsumes the sparsest-basis aim of feature 20261114-235801. `param.sparseBasis` MUST default
  to false, carrying out the maintainer's decision of 2026-11-15. The new sparsification of the remaining directions
  (FR-006) becomes the default sparsity aim. The earlier anchored construction and exchange pass stay available when
  `param.sparseBasis = true` is set, and form one of the benchmarked options (FR-007 (e)). The change of default MUST be
  recorded in the header note of FR-009.
- **FR-014**: An exact mode, available only when explicitly requested, MUST start from the LUSOL seed and the
  default completion (when LUSOL is unavailable, from the basis the existing search returns). It MUST then replace rays with strictly sparser independent ones until none can be replaced,
  and report whether the result is certified a global minimum of the basis weight. It MUST never be on by default
  and MUST respect the time budget.
- **FR-011**: Automated tests MUST run on ecoli_core and on Recon3T fullRankFR. For Recon3T fullRankFR the repository
  MUST carry a slim fixture under `test/`, holding only `N = model.S(:, model.SConsistentRxnBool)` (5,795 × 8,734,
  sparse) and a provenance record (source file, its size and date, how `N` was extracted, and a checksum of `N`). The
  test always runs on that fixture. Benchmarks load the full instance from
  `variationalKinetics/repo/data/interim/Recon3T_problem_3_fullRankFR.mat`.
- **FR-012**: The benchmark MUST be reproducible: one script, fixed seeds, solver recorded, a log, and a results table
  under the feature's measurements.
- **FR-013**: Every returned basis MUST remain verified as now: non-negative, accurate to the acceptance target, of full
  rank `d` when `outcome = 'complete'`.

### Key Entities

- **LUSOL nullspace basis `Z`** (`m x d`): the signed basis returned by `getNullSpace`. Each column is a fundamental
  circuit, with one identity entry on a free metabolite.
- **Seed**: the sign-definite columns of `Z`, flipped to non-negative, and the subset kept after acceptance.
- **Remaining directions**: the part of the nullspace that the held rays do not span. Initially it is spanned by the
  mixed-sign columns of `Z`.
- **Basis weight**: `nnz(Zpos)`, the measure of sparsity.
- **Benchmark table**: one row per instance, option and seed, with outcome, rays, weight, largest support, time and LP
  count.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On Recon3T fullRankFR the default call returns a complete, verified basis, and its median wall time over
  the benchmark seeds is at most 2x the median wall time of the current search with no seed, the new sparsification off
  and `param.sparseBasis = false`. Sparsity (SC-002) has priority: among options that meet this bound, the default is
  the sparsest. Single-run evidence: 30.0 s for the plain search, 12.8 s for the seed alone.
- **SC-002**: On Recon3T fullRankFR the median basis weight of the new default is strictly lower than that of the
  seed-only option. The margin is fixed at Gate 2 from the benchmark (measure first, then set).
- **SC-003**: On ecoli_core the basis weight of the new default is within a margin of the exact minimum. The exact
  minimum comes from enumerating all extreme rays, and the margin is fixed at Gate 2.
- **SC-004**: With the seed and the new sparsification turned off and `param.sparseBasis = true`, the results are
  identical to the previous release for the same random seed. With all three off, they are identical to the release
  before feature 20261114-235801.
- **SC-005**: Where LUSOL is not available, the call completes and a single warning naming the architecture is
  visible. A test that simulates the absence of LUSOL checks this.
- **SC-006**: All existing tests of `greedyExtremeRayBasis` still pass, and every returned basis meets the acceptance
  target.

## Assumptions

- LUSOL availability follows `getNullSpace`: available for `glnxa64` and `maci64` when the LUSOL interface is on the
  path, and not available on `win32`/`win64`, where `getNullSpace` falls back to `sparseNull` or `null`. The
  fallback's columns have no identity structure, so they are not used as seeds.
- The benchmarking solver is gurobi, the project default for LP (solver policy). Other solvers must still work.
- Harvey is out of scope for this feature's tests and benchmarks; the instances are ecoli_core and Recon3T fullRankFR,
  as the user directed. Turning `param.sparseBasis` off by default (FR-010) removes the Harvey regression from the
  default path; Harvey is not re-benchmarked here.
- Benchmark seeds: at least 5, as in earlier features.
- The seed is applied in both left and right modes because the right mode transposes the operative matrix.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|----------------------|------------------|-----------------------------------|
| US1-1 / FR-001, FR-002, FR-008, FR-011 | testGreedyExtremeRayBasis (test/verifiedTests/analysis/) | src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis |
| US1-2 / FR-004, SC-004 | testGreedyExtremeRayBasis | src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis |
| US1-3 / FR-003, SC-005 | testGreedyExtremeRayBasis | src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis |
| US1-4 / FR-005 | testGreedyExtremeRayBasis | src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis |
| US2-1 / FR-006, FR-013, SC-006 | testGreedyExtremeRayBasis | src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis |
| US2-2 / SC-001, SC-002 | benchmark script (specs/<feature>/measurements) — (no test) | src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis |
| US2-3 / SC-003 | testGreedyExtremeRayBasis (ecoli_core exact minimum) | src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis |
| US3-1, US3-2 / FR-007, FR-012 | benchmark script — (no test) | src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis |
| FR-009, FR-010 | testGreedyExtremeRayBasis (defaults) and header review |
| FR-014 | testGreedyExtremeRayBasis (MILP mode on ecoli_core: certified 238) | src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis |
