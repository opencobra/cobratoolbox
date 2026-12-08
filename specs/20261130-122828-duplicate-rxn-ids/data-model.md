# Data model

- **Reaction ID**: an element of `model.rxns`, a non-empty char vector. Identity is an exact,
  case-sensitive string match.
- **Duplicated reaction ID**: a reaction ID that occurs at more than one position of `model.rxns`.
  Its copies are those positions. They may differ in stoichiometry, bounds and every other
  per-reaction field.
- **Requested ID list** (`rxnList`, `rxnNameList`, `rxnRemoveList`): a char vector or a cell array
  of IDs. It may name an ID more than once.
- **listIndex**: for each position returned by `findRxnIDs`, the index into the requested ID list.
- **results.Errors.duplicateRxns**: a column cell of the duplicated IDs, each once, in order of first
  occurrence in `model.rxns`.
