# Research: BiGG Models moved to bigg.bio

All findings were verified on 2026-12-01 (R2025a, the toolbox on `develop`). The scripts and their
RESULT lines are in `verification/research/`.

## R1. Why both tests fail

- **Decision**: the cause is the old site, not the toolbox's code.
- **Evidence**:
  - `http://bigg.ucsd.edu/api/v2/models` answers `301` to https, whose Let's Encrypt certificate
    expired on 2026-11-28.
  - `urlread` (listBiGGModels) does not follow the redirect and returns the redirect's HTML, hence
    "JSON syntax error ... found '<'".
  - `webread` (loadBiGGModel) follows it and fails on the certificate.
  - The old site states that its data is frozen since 2019 and points to `bigg.bio`.
- **Alternatives considered**: waiting for a renewed certificate. Rejected, because the old site
  is frozen and the maintainer chose the new data (2026-12-01).

## R2. The new list

- **Decision**: `GET https://bigg.bio/api/v3/models`, read with `webread`.
- **Evidence**:
  - `webread` returns a struct with `recordsTotal`, `recordsFiltered` and `data` (4881 x 1 struct)
    with `model__bigg_id`, `model__organism`, `modelcollection__bigg_id`,
    `modelcount__metabolite_count`, `modelcount__reaction_count` and `modelcount__gene_count`.
  - 8 entries have a null organism and 7 have null counts; `webread` gives `[]` for them.
  - The old v2 list (archived 2026-09-26) had 108 models. 14 of them are not in the new list:
    Recon3D, iCHOv1, iCHOv1_DG44, iEKO11_1354, iHN637, iIS312 (and three stage models), iLJ478,
    iMM1415, iRC1080, iUMNK88_1353, iYS1720.
- **Old output layout of listBiGGModels**: the v2 JSON text,
  `{"results_count": n, "results": [{"metabolite_count", "organism", "bigg_id", "gene_count",
  "reaction_count"}, ...]}`, in that field order.
- **Decision for listBiGGModels**: build the same structure from the v3 list and `jsonencode` it.
  A null value is encoded as JSON `null`. The text is JSON-equivalent to the old one; only the
  whitespace between tokens differs.

## R3. The new model files

- **Decision**: download `https://bigg.bio/static/models/models/<id>.biggr.sbml.gz`, `gunzip` it to
  `<id>.xml` and read that with `readCbModel`.
- **Evidence**:
  - Only `.biggr.sbml`, `.biggr.json` and `.biggr.yaml` exist, each also as `.gz`. The old `.mat`,
    `.xml` and `.json` file names give 404.
  - The `.gz` file is 24 times smaller for iJO1366 (0.29 MB against 7.1 MB).
  - Naming the read file `<id>.xml` makes `readCbModel` set `description` to `<id>.xml`, which is
    what the old SBML load gave.
- **Alternatives considered**:
  - `.biggr.json`: `readCbModel` has no JSON reader.
  - The uncompressed SBML: 24 times more transfer for the same content.

## R4. How readCbModel reads the new SBML

Against the distributed old downloads (`test/models/.../iJO1366.mat` for `'mat'`, `iIT341.xml` for
`'sbml'`); both the reference layouts and the new reads are in `verification/research/layout.txt`.

- **IDs**: model-specific entities carry `__<model>__`. It is not always at the start: exchange
  reactions read as `EX___iIT341__pime_e`.
- **Metabolites** come back as `x_c[c]` (iJO1366, iJR904) or `__<model>__x[c]` (e_coli_core).
  - The old `.mat` style is `x_c`.
  - The old SBML style is `x[c]`.
- **Fields**:
  - Missing: `grRules` and `rxnGeneMat`; for some models, `subSystems` (iIT341).
  - Extra: `comps`, `compNames`, `geneNames` (with a `G_` prefix), `proteins`, `metChEBIID`,
    `metSBOTerms`, `metisbiggrID`, `rxnSBOTerms`, `rxnisbiggrID`, `rxnECNumbers`, `rxnRheaID`,
    `rxnNotes`, `modelName`, `modelVersion`, `rxnConfidenceScores`.
- **The old `.mat` layout** is what `readCbModel` returned for the old `.mat` file, which is
  old-style (`metCharge`, `rev`) and converted on load. The field order is identical for
  iJO1366.mat and the archived e_coli_core.mat:

  `S mets b csense rxns lb ub c osenseStr genes rules metCharges metFormulas metNames grRules rxnGeneMat rxnNames subSystems description modelID`

  All the cell fields hold `char`, and `rxnGeneMat` is sparse double.
- **The old SBML layout** depended on the annotations in the old file. The new file no longer
  carries KEGG, ChEBI, MetaNetX, SEED, EC and similar annotations, so those fields cannot be
  restored.
- **Order**: the old order is not sorted and cannot be derived from the new file. The new order
  is kept.

## R5. The conversion

- **Decision**: a local function of loadBiGGModel converts the read model per format.
  - **Reactions**: remove every `__<model>__`.
  - **Metabolites**: split `id[comp]`, remove `__<model>__`, and append `_comp` where missing.
    Then write `id_comp` (`'mat'`) or `id[comp]` without the `_comp` suffix (`'sbml'`).
  - **`'sbml'`**: remove the `G_` prefix of `geneNames`; keep the other fields as read.
  - **`'mat'`**:
    - add `grRules` (`creategrRulesField`) and `rxnGeneMat` (`buildRxnGeneMat`; sparse double, as
      before);
    - create any missing field of the old layout with its default (`''` cells, `NaN` charges);
    - remove every other field, and order the fields as in R4;
    - set `description` to `<id>.mat`.
- **Evidence (prototype)**:
  - e_coli_core and iJR904 give exactly the old field set and classes, with no prefix left.
    `grRules` and `rxnGeneMat` are filled (e_coli_core 95 x 137, 158 entries).
  - iIT341 lacked `subSystems`, which needs the default.
  - The FBA optimum is unchanged by the conversion.

## R6. IDs that collide when the prefix is removed

- **Finding**: iJO1366 has `M_1tdecg3p_p` (universal; C20H40O9P,
  "1-tetradecanoyl-sn-glycero-3-phospho-(1'-sn-glycerol)") and `M___iJO1366__1tdecg3p_p`
  (model-specific; C17H33O7P, "1-tetradecanoyl-sn-glycerol 3-phosphate"). Without the prefix they
  are the same ID. The old iJO1366.mat names the C17H33O7P compound `1tdecg3p_p`, so the
  model-specific entity is the one that carried the ID before. No reaction collides in the four
  models checked, and no metabolite collides in e_coli_core, iJR904 or iIT341.
- **Decision (maintainer, 2026-12-01: "Old meaning keeps the ID")**: when two IDs collide, the
  model-specific entity takes the classic ID. That is the old meaning, so old scripts keep
  addressing the same compound. The universal entity takes its BiGG 2026 charge-qualified ID from
  `metisbiggrID` (here `1tdecg3p_p:-1`), in the format's ID style. A warning
  (`COBRA:loadBiGGModel:renamedIDs`) lists every such case. If IDs still collide after this, the
  load stops with an error (FR-007).
- **Alternatives considered**:
  - Stop with an error: iJO1366 could not be loaded at all.
  - Keep the prefix on the model-specific entity: `1tdecg3p_p` would then silently mean a
    different compound than before.

## R7. FBA: old download against the new data

| Model | max (old / new) | min (old / new) |
|---|---|---|
| iJO1366 | 0.982371812727 / 0.982371812727 | 0 / 0 |
| iIT341 | 0.692812693473 / 0.692812693473 (recorded in the test: 0.692812693473487) | 0 / 0 |
| e_coli_core | 0.873921506968 / 0.873921506968 | |
| iJR904 | 0.92194809505 / 0.92194809505 | |

The content changes of BiGG 2026 (renamed IDs, charges, reaction directions) do not change these
optima.

## R8. Errors

- An HTTP error (404 and others) gives a MATLAB error that names the address
  (`MATLAB:webservices:HTTP404StatusCodeError`). It is kept as is.
- A response that is not the expected data (HTML text, or a struct without `data`) is checked
  explicitly. It raises `COBRA:loadBiGGModel:unexpectedResponse` or
  `COBRA:listBiGGModels:unexpectedResponse`, naming the address.

## R9. Other BiGG addresses in the toolbox (out of scope)

- `getIds2VMH`, `parseBiggID4VMH`, `linkComparison`, `parseMetaNetXWebpage` and
  `assignMetaboliteIDs`, all in `src/dataIntegration/metaboAnnotator`.
- `test/tutorialDerived/.../tutorial_MetaboAnnotator.m`.
- `documentation/source/notes/notes.md` (the BiGG validator).
- `readCbModel` needs no change: its `'BiGG'` and `'BiGGSBML'` types call loadBiGGModel.
