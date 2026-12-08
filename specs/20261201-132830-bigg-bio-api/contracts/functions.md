# Contracts: listBiGGModels and loadBiGGModel

## listBiGGModels

```matlab
str = listBiGGModels()
```

| | Before (old site) | After (new site) |
|---|---|---|
| signature | `str = listBiGGModels()` | unchanged |
| `str` | char, the v2 JSON text from the old site | char, JSON text in the same v2 layout, built from the v3 list (data-model.md) |
| content | 108 models (2019 data) | 4,881 models (BiGG 2026) |
| errors | network errors from `urlread` | network errors from `webread`; `COBRA:listBiGGModels:unexpectedResponse` |

The text is JSON-equivalent to the old layout. Whitespace between tokens may differ, and callers
are expected to decode it.

## loadBiGGModel

```matlab
varargout = loadBiGGModel(model_ids, format, multichoice)
```

| Input | Before | After |
|---|---|---|
| `model_ids` | char or cell; empty or missing opens the dialog/prompt | unchanged |
| `format` | `'mat'` (default) or `'sbml'` | unchanged. Any other value now raises `COBRA:loadBiGGModel:unknownFormat` before a download; before, it tried an unknown URL. |
| `multichoice` | default `true` | unchanged |

| Output and behaviour | After |
|---|---|
| one model per requested ID, in order | unchanged |
| several dialog selections give one struct; field names start with a letter (`M_` prefix) | unchanged |
| unknown IDs: "Could not find the following model ids in BiGG:" then the IDs; the rest is loaded | unchanged (the list is now BiGG 2026's) |
| nothing to load: warning "No model selected." and no output | unchanged |
| `'mat'` model | the old `.mat` layout (data-model.md), from the SBML file |
| `'sbml'` model | the old SBML layout (data-model.md) |
| collisions | warning `COBRA:loadBiGGModel:renamedIDs`, or error `COBRA:loadBiGGModel:duplicateIDs` |

## readCbModel (unchanged, a caller)

`readCbModel(id, 'fileType', 'BiGG')` and `'BiGGSBML'` call `loadBiGGModel(id, 'mat'|'sbml',
false)`. They return the same models as the direct call.
