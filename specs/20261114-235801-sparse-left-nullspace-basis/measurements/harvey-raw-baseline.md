# T003: raw-Harvey structural baseline (current function, aim off)

- **Run**: `research/harveyRawStructural.m(10800, <frozen develop 7c037df16 code>)`, R2026a, gurobi, default params,
  `internalStoichiometriMatrixLeftNullspace = 1`. Started about 2026-11-15T08:35Z.
- **Concurrency**: shared the machine with the T010 Recon3D variants and the post fast-mode suite. The wall time is
  an upper bound; ray counts, LP counts and weights are exact.
- **Matrix**: the raw Harvey 1.04c internal N, rebuilt along the variationalKinetics 089 path, 58,060 x 78,481,
  281,991 non-zeros. Its fingerprint matches the 089 checkpoint, so the U1 risk did not arise. Cached under
  `results/20261114-sparse-left-nullspace-basis/cache/`.

| Field | Value |
|---|---|
| outcome | `incomplete`, terminationReason `timeBudget`, shortfallKind `structural` |
| rays | 2,206 / 2,212; attainable dimension 2,206 |
| `nnz(Zpos)` | 17,684 |
| largest row | 2,180 |
| LP solves | 2,828 |
| wall time | 10,817.7 s (maxTime 10,800 s) |
| residual | `||Zpos*N||_inf` 4.44e-16, target 1.76e-14 |
| non-negative | yes |

**Reading**: the current function reaches every attainable dimension (2,206) and correctly reports the 6-dimension
shortfall as `structural`, as in 089. This is the reference for US1 scenario 2: with the aim on, raw Harvey must
still give `incomplete` and `structural`.
