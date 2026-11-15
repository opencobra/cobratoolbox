# T001: prepared-Harvey baseline (current function, aim off)

- **Run**: `research/harveyBaseline.m(20261115, 28800, 'baseline')`, develop 7c037df16, R2026a, gurobi, default
  params, `internalStoichiometriMatrixLeftNullspace = 1`. Started 2026-11-15T00:07:50Z, ran alone except for short
  prototype runs in the first hour.
- **Matrix**: N = `modelFR.S(:, modelFR.SConsistentRxnBool)`, 57,974 x 78,375 (full prepared S is 57,974 x 83,361).
  Checked 2026-11-15: no single-entry, single-sign or empty columns; no zero rows; every column internal by
  `findSExRxnInd`. The 80 internal reactions outside N are the per-organ `*_LIPID/PROTEOME/TRANSCRIPTOME/MEMBRANE_DEGRx`
  lumps (not mass-balanced; excluded by prepareHarveyConsistentModel).

| Field | Value |
|---|---|
| outcome | `incomplete`, terminationReason `timeBudget`, shortfallKind `sampling` |
| rays | 2,200 / 2,215 (2,197 at the 10,000 s stall; one restart) |
| `nnz(Zpos)` | 112,547 |
| largest row | 47,514; next 47,277, 2,180, 1,089 |
| rows > 1,000 | 4, holding 98,060 non-zeros (87% of the weight) |
| median row | 5; rows with at most 10 non-zeros: 2,064 |
| LP solves | 5,787 |
| wall time | 28,806.5 s (maxTime 28,800 s) |
| residual | `||Zpos*N||_inf` 4.48e-15, target 1.76e-14 |
| non-negative | yes |

**Reading**: the current function does not complete prepared Harvey in 8 h; the 15 missing rays are attainable
(`sampling`, not `structural`). Two rays of about 47,000 non-zeros each carry 84% of the weight.
