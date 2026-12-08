BiGG moved to bigg.bio: listBiGGModels and loadBiGGModel work again, with the same outputs

## Summary

`listBiGGModels` and `loadBiGGModel` (and `readCbModel` with `'BiGG'` or `'BiGGSBML'`) fail on every call, so `testListBiGGModels` and `testLoadBiGGModel` fail on `develop` and on every pull request. The cause is outside the toolbox: the BiGG database has moved to a new site.

This PR moves both functions to the new site, **https://bigg.bio** (BiGG 2026), and keeps what they return as it was:
- the model list keeps its old JSON layout;
- a loaded model keeps the layout of the old download: the same fields, in the same order, with the same types and the same ID style.

The models are BiGG 2026's data, so a few IDs, charges and reaction directions differ from the old downloads. This is explained below with numbers, and it does not change FBA results on the models checked.

## The problem

Both functions call `http://bigg.ucsd.edu/api/v2/...`. That address now redirects to https, and the https certificate expired on 28 November 2026. The two functions fail differently:

- **`listBiGGModels`** uses `urlread`, which does not follow the redirect. It receives the HTML of the redirect page and returns it, and decoding it fails with "JSON syntax error ... expected value but found '<'".
- **`loadBiGGModel`** uses `webread`, which follows the redirect and then stops on the certificate: "Secure connection to https://bigg.ucsd.edu/api/v2/models not established".

The old site states that its data has not been updated since 2019, and it points to bigg.bio (BiGG 2026, PubMed 43107691). The new site changed three things:

| | Old site | New site |
|---|---|---|
| model list | `/api/v2/models`: `bigg_id`, `organism`, counts; 108 models | `/api/v3/models`: `model__bigg_id`, `model__organism`, `modelcount__...`; 4,881 models |
| model files | `<id>.mat`, `<id>.xml`, `<id>.json` | SBML, JSON or YAML only (`<id>.biggr.sbml`, ...); no `.mat` |
| IDs | `ACALD`, `glc__D_e` | model-specific entities carry the model's name: `__e_coli_core__ACALD`, also inside IDs (`EX___iIT341__pime_e`) |

## What changes in the code

### listBiGGModels

Before:
```matlab
str = urlread('http://bigg.ucsd.edu/api/v2/models');
```
After:
```matlab
listURL = 'https://bigg.bio/api/v3/models';
modelList = webread(listURL);
if ~isstruct(modelList) || ~isfield(modelList, 'data')
    error('COBRA:listBiGGModels:unexpectedResponse', ...);
end
% the old fields, in the old order; a value BiGG does not give is written as null
results = struct('metabolite_count', {models.modelcount__metabolite_count}, ...
                 'organism', {models.model__organism}, 'bigg_id', {models.model__bigg_id}, ...);
str = jsonencode(struct('results_count', numel(results), 'results', {num2cell(results(:))}));
```
The returned text has the same structure as before. Only the whitespace between tokens differs, which does not matter to a JSON decoder.

### loadBiGGModel

Before:
```matlab
modelOptions = webread('http://bigg.ucsd.edu/api/v2/models');
...
url = ['http://bigg.ucsd.edu/static/models/' model_ids{i} '.' format];   % .mat or .xml
websave(filename,url);
varargout{i} = readCbModel(filename);
```
After:
```matlab
modelOptions = webread('https://bigg.bio/api/v3/models');   % checked, as above
...
url = ['https://bigg.bio/static/models/models/' model_ids{i} '.biggr.sbml.gz'];
websave(filename,url);
gunzip(filename, BIGG_FolderName);
model = readCbModel([BIGG_FolderName filesep model_ids{i} '.xml']);
varargout{i} = convertBiGGModel(model, model_ids{i}, format);
```

The new local function `convertBiGGModel` restores the old layout:

1. **IDs.** It removes the `__<id>__` prefix wherever it occurs. Metabolites become `name_c` for `'mat'`, as in the old `.mat` files, and `name[c]` for `'sbml'`, as when the old SBML files were read.
2. **`'mat'`.** The result has exactly the fields of the old download, in the same order and with the same types: `S mets b csense rxns lb ub c osenseStr genes rules metCharges metFormulas metNames grRules rxnGeneMat rxnNames subSystems description modelID`.
   - `grRules` and `rxnGeneMat`, which the SBML file lacks, are built from `rules`.
   - A field the file lacks gets its default. For example, iIT341 has no `subSystems`.
   - The roughly 15 extra fields of the new file are dropped.
   - `description` is `<id>.mat`, as before.
3. **`'sbml'`.** The model as read from the SBML file, with the old ID style, and `geneNames` without the new `G_` prefix.
4. **Colliding IDs.** If two IDs become equal once the prefix is removed, the model's own entity keeps the ID, because that is its meaning in the old download. The other entity takes its BiGG 2026 ID, and a warning (`COBRA:loadBiGGModel:renamedIDs`) says so. If two IDs are still equal, the call stops with `COBRA:loadBiGGModel:duplicateIDs` instead of returning duplicate IDs.

   Among the models checked this happens once. iJO1366 has two different compounds that would both be `1tdecg3p_p`:
   - **its own compound** (C17H33O7P, 1-tetradecanoyl-sn-glycerol 3-phosphate, which is what `1tdecg3p_p` meant in the old download) keeps the ID;
   - **BiGG 2026's universal compound** (C20H40O9P) becomes `1tdecg3p_p:-1`.

The conversion changes only IDs and the layout. The stoichiometric matrix, bounds, objective, gene rules and metabolite data are passed through unchanged; the test checks this against the file.

Nothing else changes in `loadBiGGModel`:
- the arguments and defaults;
- the selection dialog and the typed prompt;
- the message for unknown IDs;
- the warning "No model selected.";
- the struct output for several models.

A format other than `'mat'` or `'sbml'` now stops at once with `COBRA:loadBiGGModel:unknownFormat`. Before, it tried an address that did not exist.

## What users will notice: BiGG 2026's data

The layout is the old one, but the content is what BiGG publishes now. I compared the new models with the old downloads: the distributed `iJO1366.mat` and `iIT341.xml`, and archived copies of the old `e_coli_core.mat` and `iJR904.mat`.

| Model | Reactions, metabolites, genes | IDs that exist in the old model | FBA maximum (old = new) |
|---|---|---|---|
| e_coli_core | 95, 72, 137 (same) | 92 of 95 reactions, 71 of 72 metabolites | 0.873922 |
| iJR904 | 1075, 761, 904 (same) | 1005 of 1075, 744 of 761 | 0.921948 |
| iJO1366 | 2583, 1805, 1367 (same) | 2501 of 2583, 1773 of 1805 | 0.982372 |
| iIT341 | 554, 485, 339 (same) | 514 of 554, 472 of 485 | 0.692813 |

The FBA minimum is 0 for all four. The FBA results agree to within 1e-10. What BiGG 2026 changed:

- **Some IDs were renamed or merged.** For example, in e_coli_core, `FORt`, `PYRt2` and `SUCDi` are now `FORti`, `PYRt2r` and `FRD7:2`; in iJR904, `ADNt2_copy1`/`ADNt2_copy2` are now `ADNt2`/`ADNt2:2`. Scripts that look up an old ID that was renamed will not find it.
- **Metabolite charges follow new charge states.** In iJR904, 507 of the 744 metabolites whose ID is unchanged have a different charge, and 3 have a different formula.
- **Some reactions are written in the opposite direction.** In iJR904, `GLYAT`, `KARA1`, `SUCCt2r` and `SULR` have their stoichiometry and bounds flipped. The network is the same, with the sign of those fluxes reversed.
- **Names changed capitalisation**, for example "Phosphofructokinase" became "phosphofructokinase".
- **14 of the old site's 108 models are no longer in BiGG** and cannot be loaded from it: Recon3D, iCHOv1, iCHOv1_DG44, iEKO11_1354, iHN637, iIS312 and its three stage models, iLJ478, iMM1415, iRC1080, iUMNK88_1353 and iYS1720. `loadBiGGModel` reports them as missing, with its existing message.
- **With `'sbml'`, the annotation fields of the old SBML files** (KEGG, ChEBI, MetaNetX, SEED, EC numbers and others) are not returned, because BiGG 2026's SBML files no longer contain them.
- **Loading is slower than before**, because the site offers SBML only and reading SBML takes longer than loading a `.mat` file. The network section of the test loads iIT341 and iJO1366 twice each in about 20 seconds on the reference machine.

All of this is stated in the help of `loadBiGGModel`, in a dated NOTE.

## Tests

- **`testListBiGGModels`.** It has new sections that run without a network, with a stand-in for `webread` that answers in the new format. They check:
  - the old layout and field order;
  - `results_count`;
  - a missing organism written as `null`;
  - a list of one model;
  - the error for an HTML page or a wrong structure.

  The network section reads the live list.
- **`testLoadBiGGModel`.** The stand-ins answer in the new formats and serve gzipped SBML files that the test writes. These files have prefixed IDs, an exchange reaction with the prefix inside, and a colliding pair. The sections without a network check:
  - the `'mat'` layout (fields, order, types, defaults, `grRules`, `rxnGeneMat`, `description`) and the `'sbml'` layout;
  - the collision rule and its warning;
  - that S and the bounds are unchanged;
  - that `readCbModel` gives the same model;
  - the three errors;
  - unchanged, all the earlier selection assertions.

  **The network section has changed.** It used to require the BiGG download to be identical to the distributed old download (`isSameCobraModel`), which cannot hold with BiGG 2026's data. It now checks iIT341 (`'sbml'`) and iJO1366 (`'mat'`) for:
  - the layout;
  - the counts;
  - unique IDs without the prefix;
  - FBA maximum and minimum equal to the old download's.

  The reason is written in the test.
- **Both tests declare `needsWebRead`.** The network sections are skipped, not failed, when bigg.bio cannot be reached.
- **Test first.** Both tests fail with develop's functions.
- **Coverage.**
  - `listBiGGModels`: 15 of 15 lines.
  - `loadBiGGModel`: 131 of 133 lines. The other two are the desktop selection dialog, exempted as before.
- **Callers.** The tests of `readCbModel` and the SBML reader and writer pass: testReadSBML, testReadWriteCbModel, testSbmlTestModelToMat, testWriteCbModel and testWriteSBML.

## Not in this PR

- Other code still uses bigg.ucsd.edu addresses: the metabolite-annotation functions `getIds2VMH`, `parseBiggID4VMH`, `linkComparison`, `parseMetaNetXWebpage` and `assignMetaboliteIDs`, the MetaboAnnotator tutorial, and a link in the documentation notes.
- `prepareTest('needsWebAddress', ...)` checks addresses with `curl -k`, which ignores certificate errors. That is why these two tests failed instead of being skipped when the old certificate expired.

## Records

`specs/20261201-132830-bigg-bio-api/` holds:
- the spec, plan and research, with the comparisons behind every number above (`verification/research/`);
- `review.md`;
- the verification records;
- the implementation receipt.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
