# Research: orthogonally biased random directions in greedyExtremeRayBasis

All measurements are on R2026a with gurobi 13.0.3, on the development workstation. Raw output is under
`results/20261114-greedy-orthogonal-directions/` (gitignored).

## R0. The LP the objective drives

`findExtremePool` solves: maximise `obj'*w` subject to `w*S = 0`, `sum(w) = 1`, `0 <= w <= 100`
(`findExtremePool.m:61-70`). Two consequences:

- Because `sum(w) = 1`, adding a constant to every entry of `obj` changes the objective value by that constant
  and leaves the optimal vertex unchanged.
  - So any direction `g` can be made non-negative by a shift without changing the vertex.
    `objectiveFromDirection` already does this for the targeted objective.
- A non-negative objective is a requirement of the function's history, not of the LP. The shift preserves it
  (FR-003).

## R1. Where the work goes today: the tail on Recon3D

**Question**: how much of the search's LP work is spent on the last 10% of rays, and does the unbiased search
restart there under a tight `maxNewBasisTime`?

**Method**: `tailBaseline.m` (scratchpad; copied into the feature directory at implementation as
`research/tailBaseline.m`). Recon3D internal matrix (VK file, left nullity 251), gurobi, 5 seeds.
1. A full run, recording `nLPSolves`, the rejections, the number of targeted objectives and the elapsed time.
2. A *tail run*: supply the first 90% of that run's basis as `param.initialBasis`, so the search finds only the
   last 10% (25 rays). Its `nLPSolves` is exactly the tail cost.

The tail run is reproducible and isolates the tail. It is the SC-001 instrument.

**Result**:

Measured 2026-11-14 on develop `bb0bdafd9` (`results/.../research/tail-baseline.txt`), seeds 20261114-20261118:

| | median | range |
|---|---|---|
| Full run: LP solves for 251 rays | 301 | 291-316 |
| Full run: dependence rejections | 50 | 40-65 |
| Full run: targeted objectives | 10 | 8-13 |
| Full run: wall time | 32.4 s | 30.2-33.2 |
| Full run: restarts / accuracy rejections | 0 / 0 | |
| Tail run (26 rays): LP solves | 81 | 66-86 |
| Tail run: dependence rejections | 55 | 40-60 |
| Tail run: targeted objectives | 11 | 8-12 |
| Tail run: wall time | 14.1 s | 13.0-15.7 |

**Reading**:
- **Waste**: almost all wasted solves are in the tail. The tail needs about 3.1 LP solves per ray against 1.0
  ideally. Each tail stall follows the same pattern, exactly 5 dependent random draws and then a successful
  targeted objective (`depRej = 5 x targeted` in every run).
- **Headroom**: the waste is about 55 of 81 tail solves (68%), so SC-001's 50% cut is attainable in principle.
  The saving in full-run wall time is small, about 50 of about 300 solves.
- **Budget**: no restart happens at the default budget. SC-002 needs a `maxNewBasisTime` below the time of
  those 6 solves (T002).
- **Other remedy**: lowering `nfailMax` in the tail would also remove much of this waste. It was not chosen
  because the maintainer asked for random biased draws, which keep the draws diverse. The targeted objective
  stays as the fallback (R4).

## R2. How the unspanned directions are computed cheaply

**Decision**:
- **Once per call**: orthonormalise the nullspace basis that the function already computes (`getNullSpace`,
  `greedyExtremeRayBasis.m:494`; it is not orthonormal) into `Q` (`nVar x d`, where `d` is the nullity).
- **On each acceptance**: keep the held rays' coordinates `C = Zpos(1:nBases,:)*Q` (`nBases x d`) by appending
  one row, at cost `O(nVar*d)`.
- **For a draw**:
  1. Draw `r = randn(d,1)`.
  2. Remove its projection onto the row space of `C`, through a thin QR of `C'` (`O(d^2*nBases)`, at most
     `O(d^3)`).
  3. Map back: `g = Q*u`.
  - `g` is a uniformly distributed random direction in the unspanned subspace.
- **On a restart**: rebuild `C` from the kept supplied vectors.

**Rationale**:
- Orthogonality in the coordinates equals orthogonality in `R^nVar`, because `Q` has orthonormal columns.
- The per-draw cost is independent of `nVar` apart from the final map. On Recon3D (`nVar` 5824, `d` 251) the
  one-off orthonormalisation is about 3.7e8 flops, and a draw is about 1.5e6 plus a 251-column QR. FR-011
  requires this to be measured against the LP time.
- The targeted objective recomputes a projection in `R^nVar` with a Gram solve and an SVD on every call. Doing
  that on every draw would cost `O(nVar*d*nBases)`, about 3.6e8 per draw on Recon3D.

**Alternatives rejected**:
- Recomputing `targetedObjective`'s projection per draw: too costly per draw (see above).
- Drawing `g` from the leading few singular vectors only: not uniformly random over the unspanned subspace, and
  it repeats the deterministic-objective weakness this feature addresses.

**Large matrices**: if `nVar*d` exceeds `param.maxElementsForSpectrum` (default 1e8), the bias is not
initialised: `Q` would be too large to hold and orthonormalise. The search then runs unbiased, and `status`
reports 0 biased objectives with the reason (edge case "very large operative matrices").

## R3. How the biased objective is formed and ramped

**Decision**:
1. `obj = (1 - beta)*u/norm(u) + beta*h`, where:
   - `u` is the current uniform draw, with covered metabolites zeroed exactly as now;
   - `h = objectiveFromDirection(g)`, the shifted, unit-norm form of the random unspanned direction `g`.
2. The weight `beta` is a function of the fraction found, `f = nBases/raysExpected`. The candidate schedules
   are `beta = f`, `beta = f^2`, and a step to 1 at `f >= 0.9`. The default is chosen from the R1 tail
   measurement, by median tail `nLPSolves` over 5 seeds, with the full-run time as a tie-breaker. The chosen
   schedule is fixed in code and documented in the help text; it is not a parameter.
3. `beta` is 0 when no ray is held (first ray, or a restart with nothing kept). The draw is then exactly
   today's.

**Rationale**:
- A convex combination keeps the objective non-negative.
- Keeping `u` early in the search keeps the existing coverage heuristic (zeroing covered metabolites) where it
  works. Weighting `h` late puts the randomness where it is needed (FR-002).
- Because `g` is random, the stalled search no longer repeats one LP (variationalKinetics exploration O2).

**Alternatives rejected**: replacing `u` entirely by `h` at all stages (it discards a heuristic that works well
early, and is one of the measured schedules in effect); a user-tunable exponent (one more knob without a
demonstrated need; it can be added later without breaking anything).

**Outcome (T011, 2026-11-14; `measurements/schedule-choice.md`)**:
- **As planned** (mixing only), the best schedule (step) cut the median tail LP solves from 81 to 41, a 49%
  cut. That is just short of SC-001.
- **Cause**: late in the search, the existing zeroing of covered metabolites removes every entry of `u`. A zero
  objective leaves the LP's vertex arbitrary, and it was usually dependent. This happened 5 times before every
  targeted objective, which is the source of R1's `depRej = 5 x targeted`.
- **Decision** (maintainer, "Fix + linear (Recommended)"):
  - When `u` is all zero, `obj = h`, the unspanned direction alone.
  - The default schedule is `beta = f` (linear).
  - With this fallback every schedule reaches one LP per tail ray. Linear gives the shortest full run: 251 LP
    solves and 22.1 s median, against 301 and 32.4 s before.
  - No sign retry on biased draws: it was prototyped and was not needed.
- **Plan deviation**: the fallback is recorded here and in the receipt. FR-003 still holds, because the
  zeroing still applies to the uniform part.

## R4. Interaction with the existing stall remedies

**Decision**: unchanged. After `nfailMax` consecutive failures, the deterministic targeted objective replaces
the draw, as now, including its sign retry and its testHook. Restarts on `maxNewBasisTime` are unchanged. The
bias applies to every draw that is not targeted (FR-004).

**Rationale**: the targeted objective is a proven remedy (40 of 40). The bias reduces how often the search
reaches it, and makes the draws between targeted attempts useful.

## R5. Reproducibility with the bias off

**Decision**: `param.orthogonalBias` (logical, default `true`).
- When `false`, no `Q` is formed, no `randn` is drawn, and the code path for the objective is byte-for-byte
  today's. The random stream is consumed identically, so `Zpos` is bit-for-bit the pre-change output for a
  given seed (SC-004).
- When `true`, the extra `randn(d,1)` per biased draw changes the stream. That is the documented change of
  default numerical behaviour (FR-006, FR-008).

**Verification**: a recorded fixed-seed fixture, produced by the pre-change function before any edit, beside
the test (`test/verifiedTests/analysis/testTopology/`). This follows feature 20261025-235131's
`baselineRecord.m`.

## R6. External-solver configuration audit

- **Solver**: gurobi through `solveCobraLP`, nominated by the function's existing `param.solver` (default
  `'gurobi'`).
- **What changes**: this feature changes only the objective vector `c`. No solver option or parameter changes,
  and `param.solverSettings` passes through unchanged.
- **Structure**: the LP is unchanged (sparse `A` of size `(n+1) x m`, box bounds).
- **Settings**: the defaults recorded in feature 20261003-132730 (exact vertices from gurobi's simplex with
  crossover) still apply, and nothing new needs to be overridden.

## R7. Benchmark: Harvey excluded

The Harvey whole-body stall at 2,206 of 2,212 rays is structural: 40,684 metabolites carry no non-negative
conservation vector (variationalKinetics `specs/20261103-195853-harvey-stoichiometric-consistency/exploration.md`,
M1). No sampling change can find rays that do not exist (spec clarification 2026-11-14). The structural edge
case is covered by the existing structural fixture in `testGreedyExtremeRayBasis` (G1, `shortfallKind
'structural'`). That test must give the same outcome with the bias on.
