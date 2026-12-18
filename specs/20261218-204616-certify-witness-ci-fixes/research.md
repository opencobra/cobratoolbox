# Research: Fix the two CI failures of the certified zero flux pull request

## R1. Why the seed-3 witness collapses

- **Decision**: make the "outside" test of the correction strict: an entry that the
  correction moves outside its bounds by any amount is held at its previous value, and the
  correction is repeated.
- **Rationale**: the trace (gurobi 11.0.3, e_coli_core, seed 3, barrier without crossover)
  shows pass 2 solving the target rows to 3.6e-15 and then the clip of entries moved past a
  bound by less than `certTol` leaving 2.04e-9 in 2 rows. With the strict test those entries
  are held, the next solve is exact, and the clip changes nothing. The mechanism already
  exists for larger moves, so no new concept is introduced.
- **Alternatives considered**:
  - Raise the slack of the test to several `certTol`: clipping still leaves a residual of the
    same order, and the witness may fail `certTol` again.
  - Restrict the drop step to entries of noise magnitude: it would also stop the cascade, but
    it changes asserted behaviour (the hand-built case where every entry is at its upper bound
    ends as the zero flux) and is a design decision of the function's author. Recorded as an
    open issue.
  - Re-solve after the clip without holding entries: the same entries may be pushed out
    again; holding them is the existing convergent rule.

## R2. Tolerance for a flux from the regularised problem of cycleFreeFlux

- **Decision**: 10*`feasTol`, named in the test (`regularisedTol`), used for section (c) and
  for any result that may come from the regularised problem (pdco in section (i) when the
  exact-zero LP is not applied).
- **Rationale**: the regularised QP has `S*v = b` as a hard constraint; the solver satisfies it
  to its feasibility tolerance, set by the toolbox to `feasTol`, on its own scaled and
  presolved problem, so the unscaled residual can exceed `feasTol` by a small factor. Locally
  the residual is 0.95 `feasTol` (gurobi) and 0.79 `feasTol` (pdco). 10 is the factor
  `cycleFreeFlux` uses for its default `eta`, the smallest flux change it treats as nonzero.
- **Alternatives considered**: the exact-zero LP's recorded residual (only defined when it is
  applied); a relative tolerance (the fluxes are of order 1, so no difference).

## R3. Emulating CI variation

- **Decision**: seeds 1:20 x gurobi Threads {1, 2, 4, default} for the barrier case;
  Threads {1, 2, 4, default} for the regularised and exact-zero results of the loop model.
- **Rationale**: the CI gurobi version and hardware are not visible; the barrier path and the
  QP depend on thread count and ordering, so varying them shows how close each assertion is
  to its tolerance.
