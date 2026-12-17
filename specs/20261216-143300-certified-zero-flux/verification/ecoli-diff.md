# e_coli_core thermodynamic flux consistency, before and after (SC-004, T031)

R2026a Update 3, gurobi (LP, QP, MILP), `checkModelProperties(ecoli_core_model, 0)`.

## Single seed (rng(0), as in T002)

| | before | after |
|---|---|---|
| thermodynamically consistent | 66 | 71 |
| forward | 38 | 40 |
| reverse | 12 | 18 |
| FBA objective | 0.873921507 | 0.873921507 (the FBA vectors are identical) |

Gained: ACKr, ACt2r, ALCD2x, CYTBD, ENO, ETOHt2r, FORti, GLNS, GLUSy, GLUt2r, NADH16, NADTRHD, PFL, PGM, PTAr.
Lost: ACALDt, ATPS4r, Biomass_Ecoli_core_w_GAM, EX_pi(e), FBP, GLUN, ME1, PIt2r, PPCK, THD2.

## Why one seed cannot explain the change reaction by reaction

`findThermoConsistentFluxSubset` is a randomised search (random incentives `g0` per pass), and reports a
reaction only when one of its passes happens to use it. On develop the count already ranges from 61 to 74
over the seeds 0 to 9 (`ecoli-seed-sweep.txt`; the test header of `testCheckModelProperties` records this as a
known defect). A different flux in one pass changes every later random choice, so the single-seed sets differ
by many reactions in both directions. The comparison is therefore made over 10 seeds and against an exact
arbiter.

## Ten seeds (0 to 9) against a loopless FBA arbiter

Arbiter (`looplessArbiter.m`): for every reaction, maximise and minimise its flux with loopless FBA
(`optimizeCbModel(model, 'max'|'min', 0, 0)`, MILP, gurobi). A reaction is thermodynamically feasible when
the loopless maximum exceeds 1e-6 or the minimum is below -1e-6. 87 of 95 reactions are feasible.

| | develop | this feature |
|---|---|---|
| count per seed | 61 to 74 (mean 66.0) | 69 to 78 (mean 72.9) |
| union over 10 seeds | 79 | 84 |
| intersection over 10 seeds | 52 | 59 |
| reported but loopless-infeasible (false positives) | none | none |
| loopless-feasible, never reported | 8: ALCD2x, ATPM, CYTBD, ENO, ETOHt2r, FORt2, FRD7, PGM | 3: ATPM, FBP, FORt2 |

Per-reaction hit counts are in `sweepCmp.m`'s output below.

- **Gained reactions** (e.g. ENO and PGM, core glycolysis, 0 of 10 seeds on develop, 10 of 10 now; ALCD2x,
  ETOHt2r, PTAr, ACKr, ACt2r, NADTRHD, FORti, PFL): all are loopless-feasible. Develop did not report them;
  the feature does, because the exact-zero cycle-free flux and the certified signs no longer let residual
  loop flux decide which reactions a pass uses.
- **Lost reactions in the single seed** (ATPS4r, Biomass, EX_pi(e), PIt2r, GLUN, ME1, PPCK, THD2, ACALDt):
  all except FBP are still reported by the feature in other seeds (hit counts 2 to 8 of 10), so their absence
  at rng(0) is the random path, not a change of what can be reported.
- **FBP** is loopless-feasible (loopless maximum 166.6) but reported by the feature in none of the 10 seeds,
  against 10 of 10 on develop. FBP and PFK form a futile cycle; the exact one-norm minimisation in
  `cycleFreeFlux` now removes that cycle flux exactly, whereas develop's regularised result kept residue in it,
  which counted as nonzero. FBP needs a pass whose flux uses gluconeogenesis; the heuristic did not find one
  within its passes. This is an incompleteness of the randomised search (it under-reports), not a false
  positive; it is listed in the PR description as a known effect.
- **ATPM and FORt2** are reported by neither version.

Conclusion: no reaction the feature reports is thermodynamically infeasible, and over 10 seeds it reports
84 of the 87 feasible reactions against 79 on develop. The single-seed difference is not a regression.

## Per-reaction hit counts (of 10 seeds; develop, feature), reactions that differ

      ACALD                         4 10
      ACALDt                        8  4
      ACKr                          1 10
      ACt2r                         1 10
      ADK1                          1  3
      ALCD2x                        0  9
      ATPS4r                       10  4
      Biomass_Ecoli_core_w_GAM      6  4
      CYTBD                         0  6
      D_LACt2                       9  7
      ENO                           0 10
      ETOHt2r                       0  9
      EX_pi(e)                      6  4
      FBA                           8 10
      FBP                          10  0
      FORti                         1 10
      FRD7                          0  2
      GAPD                          8 10
      GLNS                          8  7
      GLUDy                         7 10
      GLUN                         10  3
      GLUSy                         7  9
      GLUt2r                        3 10
      LDH_D                         9  7
      ME1                          10  5
      ME2                           9  8
      NADH16                        1  7
      NADTRHD                       1 10
      PFL                           7 10
      PGK                           8 10
      PGM                           0 10
      PIt2r                         6  4
      PPCK                         10  6
      PPS                           1  3
      PTAr                          1 10
      PYK                           5 10
      PYRt2r                       10  9
      SUCCt2_2                     10  4
      SUCCt3                       10  8
      SUCDi                         6  5
      THD2                         10  2
      TPI                           8 10
