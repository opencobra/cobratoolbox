# MetaboRePort tutorial — recorded problems (feature 005, deferred)

**Status**: Investigated, **not implemented**. The user chose to record these problems and
set the feature aside — the tutorial is multiply broken and reviving it end-to-end is an
open-ended repair, far beyond the one-line "write-path" fix this feature was scoped as.

Source: `tutorials/reconstruction/metaboRePort/tutorial_MetaboRePort.m` (in the
`opencobra/COBRA.tutorials` submodule). Reproduced headless via `matlab -batch`.

## Cascading blockers (each surfaces only after the previous is bypassed)

1. **Write-path bug (the original report).** Line 7 sets `root = ''`, so
   `[root filesep 'updatedReconstructions']` etc. resolve to absolute paths at the filesystem
   root (`/updatedReconstructions`, …), and `mkdir` (line 15) fails: **"Permission denied"**.
   Fix: default `root` to a writable dir when empty, e.g. `if isempty(root); root =
   fullfile(tempdir,'MetaboRePort'); end`.

2. **`getModelPaths` does not exist.** Line 41 calls `modelList = getModelPaths(folder)`, but
   there is no `getModelPaths.m` anywhere in the repo. After fix #1 this errors "Undefined
   function 'getModelPaths'". Fix: replace with direct listing/selection of the input model(s),
   e.g. for the requested single model `modelList = {'ecoli_core_model.mat'}; modelPaths =
   string([folder filesep 'ecoli_core_model.mat']);`.

3. **rBioNet metabolite-structure load is broken.** Lines 35–36 do
   `x = load(metstructPath); x = x.(string(fieldnames(x)))`, which assumes the `.mat` holds a
   single variable. `met_strc_rBioNet_new.mat` (18 MB, in the metaboAnnotator tutorial data)
   contains **multiple** variables, so `string(fieldnames(x))` is a non-scalar string array and
   the dynamic field access errors: **"Dynamic field or property name must be a string scalar
   or character vector."** Fix: select the intended variable explicitly (e.g. by known name)
   rather than assuming a single field.

4. **Untested downstream on `ecoli_core_model`.** The per-model chain
   (`populateModelMetStr` → `annotateSBOTerms` → `populateModelwithRxnIDs` →
   `generateMetaboScore` → `writeCbModel` SBML → `generateMetaboReport`) was never reached in
   the feasibility run (it died at #3). `ecoli_core_model.mat` is small and lightly annotated
   (no InChI/metabolite structures matching rBioNet), so additional issues in the annotation/
   scoring/report steps are plausible and unquantified.

## Notes for a future repair feature

- The intended input (per the user) is `test/models/mat/` restricted to `ecoli_core_model.mat`
  (both files exist and are accessible: ecoli_core 8.8 KB; rBioNet met-structure 18 MB). Note
  `test/models/mat/` holds 31 `.mat` files, so any repair must restrict to the one model, not
  iterate the whole folder.
- The per-model src functions all exist: `populateModelMetStr` (src/dataIntegration/
  metaboAnnotator/buildMetStruct), `annotateSBOTerms` (src/reconstruction/refinement),
  `populateModelwithRxnIDs`, `generateMetaboScore`, `generateMetaboReport`
  (src/reconstruction/metaboRePort). None should be changed except to fix a genuine bug.
- All tutorial-side fixes land in the `COBRA.tutorials` submodule (`.m` and its source `.mlx`).
- Verification pattern that worked this session: `timeout`-bounded `matlab -batch` (the MCP
  MATLAB session repeatedly hung on heavy operations).

## Related deferred tutorial repairs (from features 003/004)

- `visualiseConservedMoieties` — missing `tutorial_initConservedMoietyPaths` helper (`.m` not committed).
- `atomicallyResolveReconstruction` — missing `expectedResults` data.
- `metabotoolsI` — runs > 5 min (flux sampling).
- vonBertalanffy ×3 — need commercial ChemAxon (`cxcalc`) + python2 via `src/initVonBertalanffy.m`.
