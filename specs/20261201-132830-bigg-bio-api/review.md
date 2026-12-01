# Review: BiGG Models moved to bigg.bio

## Impact per function

| Function | Before (develop) | After |
|---|---|---|
| `listBiGGModels` | fails on every call ("JSON syntax error ... found '<'") | the same v2 JSON layout, built from the BiGG 2026 list (4,881 models). A missing value is `null`, and an unexpected response raises an error naming the address |
| `loadBiGGModel` | fails on every call (expired certificate of the old site) | downloads the gzipped SBML from bigg.bio and converts it to the old layout. `'mat'`: the old field set, order and classes. `'sbml'`: the model as read, with the old ID style. The interface and all other behaviour are unchanged |
| `readCbModel` (`'BiGG'`, `'BiGGSBML'`) | fails through loadBiGGModel | works; returns the same model as loadBiGGModel (checked by the test) |

## Verification

- **Test first** (`verification/test-first.txt`): both updated tests fail with develop's functions
  first on the path.
  - testListBiGGModels fails as in CI.
  - testLoadBiGGModel fails at the first offline assertion, because develop asks for the old list
    address.
- **New code**: both tests pass, including the network sections against the live site. Checked on
  the network:
  - iIT341 (`'sbml'`): ID style and FBA;
  - iJO1366 (`'mat'`): field set, order, classes, sizes, unique IDs without the prefix, FBA max and
    min equal to the distributed old download, and `readCbModel` equal to the direct load.
- **Coverage** (`verification/coverage.jsonl`):
  - listBiGGModels: 15/15 lines;
  - loadBiGGModel: 131/133 lines. Lines 113-114 are the desktop selection dialog, unreachable
    headless and exempted in the test header, as before.
- **Callers** (`verification/callers.txt`): testReadSBML, testReadWriteCbModel,
  testSbmlTestModelToMat, testWriteCbModel and testWriteSBML pass.
- **Final check** (`verification/final-check.txt`): the final loadBiGGModel against the old
  downloads of four models.

  | Model | Layout | Reactions / metabolites whose IDs are in the old model | FBA max, old vs new |
  |---|---|---|---|
  | e_coli_core (`'mat'`) | identical | 92/95, 71/72 | 0.873921506968 both |
  | iJR904 (`'mat'`) | identical | 1005/1075, 744/761 | difference 1.05e-10 |
  | iJO1366 (`'mat'`) | identical; 1 rename, `1tdecg3p_p -> 1tdecg3p_p:-1` | 2501/2583, 1773/1805 | difference 1.89e-13 |
  | iIT341 (`'sbml'`) | old ID style; the old annotation fields are absent (documented) | 514/554, 472/485 | difference 1.05e-11 |

  The minima are 0 in every case. The counts are equal for every model.

## Decisions and deviations

- **Content (maintainer, 2026-12-01)**: "Old layout, new data". The models are BiGG 2026's data.
- **Colliding IDs (maintainer, 2026-12-01)**: "Old meaning keeps the ID" (research R6). Among the
  four models it applies to one metabolite of iJO1366.
- **The network section of testLoadBiGGModel** no longer requires identical models
  (`isSameCobraModel`). It compares layout and FBA instead, with the reason stated in the test
  (FR-010).
- **testListBiGGModels**: the branch for MATLAB releases before 2016b was removed, because 2016b
  is the oldest supported release. This is recorded in its header.
- **Both tests** declare `needsWebRead`, because both functions now call `webread` on an https
  address.
- **T001**: develop's functions are extracted by `verification/extract_baseline.sh` into a folder
  outside the repository, instead of being committed under `specs/`.
- **Equality checks**: three checks use `isequaln`, because charges that a file lacks are `NaN`.
- **Unchanged code**: the old lines with lint notes (`modelfiles`, `[s,v]`, `str2num`) were left
  as they were, to keep the selection behaviour identical.

## Follow-ups (not in this feature)

- Other code that uses bigg.ucsd.edu addresses (research R9):
  - getIds2VMH, parseBiggID4VMH, linkComparison, parseMetaNetXWebpage and assignMetaboliteIDs
    (metabolite annotation);
  - tutorial_MetaboAnnotator;
  - the BiGG validator link in the documentation notes.
- `prepareTest('needsWebAddress', ...)` checks with `curl -k`, which ignores certificate errors.
  That is why the two tests failed instead of being skipped when the old certificate expired. A
  check without `-k`, or with `webread`, would skip such tests.
- `test/verifiedTests/base/testIO/refData_listBiGGModels.txt` is used by no test.
