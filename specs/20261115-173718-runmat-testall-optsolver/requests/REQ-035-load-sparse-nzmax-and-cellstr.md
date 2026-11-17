# REQ-035: load of MAT-files with sparse nzmax > nnz, and cell arrays of char

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17).
To: RunMat (implementation against `load` 0.2.0 if it covers these; otherwise matlab-interface-spec first).

## Observed with `runmat-f043ad69f` (feature 094)

Reproducer: `results/20261115-runmat-testall-optsolver/probe/rc/load094/main.m` in the COBRA repo (RunMat-observed
only), loading COBRA's own model files from `test/models/mat/`:

- `ecoli_core_model.mat` (COBRA's most-used test model): `RunMat:load:InvalidArgument: load: SparseTensor row
  index length 361 doesn't match value length 360`. The model's sparse `S` (72x95) has 360 nonzeros and was stored
  with a larger allocated capacity (361), so the stored row-index array is longer than the number of values used.
- `iAF1260.mat`, `Recon3DModel_301.mat`: load succeeds, but `model.rxns` (and the other cell arrays of char in
  the model: `mets`, `genes`, ...) arrive as `string` arrays. COBRA requires cell arrays of char vectors
  (`iscellstr`, `{model.rxns{k}}`, `strcmp` on cells, `ismember` with cells throughout).

## Requested behaviour

- A sparse matrix whose stored row-index array is longer than its stored values (allocated capacity above the
  number of nonzeros) loads as the sparse matrix of its nonzeros.
- A cell array of char vectors loads as a cell array of char vectors (class `cell`, same size), not `string`.
