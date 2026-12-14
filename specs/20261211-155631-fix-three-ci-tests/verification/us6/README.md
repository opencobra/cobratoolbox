# US6 experiments (2026-12-13, R2025a, gurobi 11.0.3)

Run on scratch copies of `greedyExtremeRayBasis.m` at `564c32156` (before the fix); `<repo>` and
`<scratch>` stand for the repository and a scratch folder. The copies add only the globals named
below, right after `initOrthogonalBias` (`biasQ`) or before a ray is stored (`x`):

- `QROT_SEED`: `biasQ = biasQ*R`, R a random orthogonal matrix; `QSIGN`: `biasQ = biasQ .* QSIGN'`;
  `ZEROTINY`: entries of a returned ray below it are set to zero;
- `QDUMP` (in `zdump.m`'s copy): stores `Z`, the perturbed `Z` and `biasQ`.

## Results

CI at `564c32156` (R2024b, gurobi 12): fixture P, 149 entries in the support of only one, 6 rows,
largest difference 0.333, first ray that differs 5, LP 5 objective
`0.13232463223640936|0.07532987557515633|...| n=72 sum=7.3267742503760545`, first LP objective as
here, rerun identical, no LP parameter changed.

| Script | Change | Result against the reference |
|---|---|---|
| `qrot.m` | none | reference (largest difference 4.16e-17) |
| `qrot.m` | `biasQ` rotated, 8 seeds | other rays for 8 of 8 (8 or 9 rows, first ray 3); LP 1 objective unchanged |
| `qrot.m` | ray entries below 1e-15, 1e-12 zeroed | reference: no ray has an entry of rounding size |
| `qsign.m` | no LUSOL (`testHook.lusolUnavailable`) | 8 rows, first ray 3: not what CI shows |
| `qsign.m` | one column of `biasQ` negated, columns 1 to 11 | other rays for 10 of 11 (first ray 3 to 10) |
| `signsearch.m` | LP 5 objective rebuilt offline for the 2048 sign patterns | the replay equals the recorded objectives of LPs 1 to 4 exactly; columns 8 and 11 negated give the CI objective of LP 5 within 2.78e-17 |
| `flip811.m` | columns 8 and 11 negated, full run | 149 entries, 6 rows, largest difference 0.333, first ray 5; ray 5 equal to CI's printed ray; LP 5 sum 7.3267742503760553 |
| `zdump.m` | `Z` of the bias times (1 + 1e-15 u) | inside the function `Z` is the LUSOL basis, not `null(S')'` (they differ by 3.69), and `biasQ` moves by 1.12e-14 |
| `qstab.m` | `null(S')'` times (1 + e u), e = 1e-16 to 1e-14 | `orth` basis moves 0.63 to 0.74 (subspace 8e-16 to 9e-15); QR basis moves 2e-16 to 6e-15 |

Not completed: negating each of the 7 targeted directions of the iDopaNeuroC run (8 searches of
several minutes; stopped by the time limit before any result).
