# Data model: BiGG Models moved to bigg.bio

## Model list (listBiGGModels output)

The old v2 layout, which is kept:

```json
{"results_count": <n>,
 "results": [{"metabolite_count": <int|null>, "organism": <text|null>, "bigg_id": <text>,
              "gene_count": <int|null>, "reaction_count": <int|null>}, ...]}
```

| v2 field (output) | v3 field (input) |
|---|---|
| `bigg_id` | `model__bigg_id` |
| `organism` | `model__organism` |
| `metabolite_count` | `modelcount__metabolite_count` |
| `reaction_count` | `modelcount__reaction_count` |
| `gene_count` | `modelcount__gene_count` |
| `results_count` | number of entries of `data` |

Validation: `results_count == numel(results)`. A missing value is JSON `null`.

## Old `.mat` layout (loadBiGGModel, format `'mat'`)

The fields, in this order (research R4):

| Field | Size | Class | Source after conversion |
|---|---|---|---|
| S | m x n | double (sparse as read) | read |
| mets | m x 1 | cell of char, `id_comp` | read, converted |
| b | m x 1 | double | read |
| csense | m x 1 | char | read |
| rxns | n x 1 | cell of char | read, prefix removed |
| lb, ub, c | n x 1 | double | read |
| osenseStr | 1 x 3 | char | read |
| genes | g x 1 | cell of char | read |
| rules | n x 1 | cell of char | read |
| metCharges | m x 1 | double | read, or NaN if missing |
| metFormulas, metNames | m x 1 | cell of char | read, or `''` if missing |
| grRules | n x 1 | cell of char | `creategrRulesField` |
| rxnGeneMat | n x g | sparse double | `buildRxnGeneMat` |
| rxnNames, subSystems | n x 1 | cell of char | read, or `''` if missing |
| description | 1 x k | char | `<id>.mat` |
| modelID | 1 x k | char | read (`<id>`) |

All other fields read from the SBML are removed. The reference is
`getDistributedModel('iJO1366.mat')`.

## Old SBML layout (format `'sbml'`)

The model as `readCbModel` reads `<id>.xml`, with these conversions:
- `rxns`: prefix removed;
- `mets`: `id[comp]` (old SBML style, no `_comp` suffix);
- `geneNames`: `G_` prefix removed;
- `description`: `<id>.xml`.

The annotation fields of the old file that BiGG 2026 no longer provides are not created (research
R4). The reference for ID style and FBA is `getDistributedModel('iIT341.xml')`.

## ID conversion rules

1. `p = ['__' modelID '__']`.
2. Reaction: `strrep(id, p, '')` (the prefix can be inside, as in `EX___iIT341__pime_e`).
3. Metabolite: `id[comp]` is split into `base` and `comp`. Then `base = strrep(base, p, '')`, and
   `_comp` is appended if `base` does not end with it.
   - `'mat'`: `base`.
   - `'sbml'`: `base` without `_comp`, followed by `[comp]`.
4. Collisions (research R6, decided 2026-12-01): if two converted IDs are equal, the entity that
   had the prefix keeps the converted ID. The other takes its BiGG 2026 ID from `metisbiggrID`
   (metabolites) or `rxnisbiggrID` (reactions), with the prefix removed:
   - **Metabolites.** The value has the form `base_comp:charge`, for example `1tdecg3p_p:-1`.
     - `'mat'`: the value as is (`1tdecg3p_p:-1`).
     - `'sbml'`: `_comp` is removed before the `:`, and `[comp]` is appended
       (`1tdecg3p:-1[p]`).
   - **Reactions.** The value has no charge part, so renaming gives the same ID. This leads to the
     duplicate error below.

   A warning, `COBRA:loadBiGGModel:renamedIDs`, lists each `old -> new` pair. If the field is
   missing or empty, or if IDs still collide after renaming, the load stops with
   `COBRA:loadBiGGModel:duplicateIDs`.

## Errors and warnings

| Identifier | When |
|---|---|
| `COBRA:listBiGGModels:unexpectedResponse` | the list response is not a struct with `data` |
| `COBRA:loadBiGGModel:unexpectedResponse` | the same, in loadBiGGModel |
| `COBRA:loadBiGGModel:unknownFormat` | `format` is not `'mat'` or `'sbml'` |
| `COBRA:loadBiGGModel:duplicateIDs` | IDs still collide after rule 4 |
| warning `COBRA:loadBiGGModel:renamedIDs` | rule 4 renamed an ID |
| warning `No model selected.` (unchanged) | nothing left to load |
