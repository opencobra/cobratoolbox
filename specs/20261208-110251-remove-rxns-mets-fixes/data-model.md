# Data model

## Constraint system of a COBRA model

`C v + D w (dsense) d`, with:
- `v`: reaction fluxes, `n x 1`;
- `w`: extra variables (`evars`), `k x 1`.

| Field | Size | Removed with a constraint row |
|---|---|---|
| `C` | ctrs x rxns | row (and the removed reactions' columns) |
| `D` | ctrs x evars | row |
| `d`, `dsense`, `ctrs`, `ctrNames` | ctrs x 1 | entry |

## Row classes for a removal (kept reactions K, removed reactions R)

| Class | Definition | exclusive / legacy | inclusive | infeasible |
|---|---|---|---|---|
| untouched | entries on K or `D` only | kept | kept | kept |
| shared | entries on K (or `D`) and on R | kept, R entries dropped | removed | kept unless it cannot be met without R |
| removed-only | entries on R only | removed | removed | removed |
| empty | no entries | removed | removed | removed |

## Comparison record (one JSON line per call)

| Field | Meaning |
|---|---|
| `test` | test file running |
| `fn` | `removeRxns` or `removeMetabolites` |
| `caller` | `file:line` of the calling code |
| `same` | true when every output is equal (`isequaln`) |
| `differs` | outputs that differ; for the model, its fields that differ |
| `listOnly` | true when the only difference is an empty list's form (`{''}` / `[]` to `cell(0,1)`) |
| `baseError` | the base call's error message, if it failed |
| `nRxns`, `hasC` | size of the input model, and whether it has `C` |
