# Implementation receipt — 20261201-132830-bigg-bio-api

## Prompt

Maintainer, 2026-12-01:

- On the failing tests: "OK Two tests are failing in the duplicate reaction ids. Both tests are
  related to the BiGG. I also noticed that BiGG group just published a new paper so maybe they've
  changed the API".
- On the fix: "LOad it with SBML but then convert it to mat inside the loadBiGGModel and make sure
  you get the same result as before. keep the other behaiviour same as it was working before this
  problem. the output of these functions should not change after this fix".
- Decisions asked during planning: "Old layout, new data" (content) and "Old meaning keeps the ID
  (Recommended)" (colliding IDs).
- After the analysis: "yes apply the fixes then run /speckit-implement".

## Final response

Committed on `20261201-132830-bigg-bio-api` (not pushed). `listBiGGModels` and `loadBiGGModel` work again with the new BiGG site, and both tests pass, including their network sections against bigg.bio.

**What changed**
- `listBiGGModels` returns the same JSON layout as before, built from BiGG 2026's list of 4,881 models.
- `loadBiGGModel` downloads BiGG's SBML file and converts it:
  - **`'mat'` (the default):** exactly the old `.mat` layout. That's the same 20 fields in the same order and with the same types, IDs without BiGG's new `__model__` prefix, and `grRules` and `rxnGeneMat` rebuilt.
  - **`'sbml'`:** the model as read, with IDs in the old style.
- Everything else is unchanged: the selection dialog, the messages, the struct output for several models.
- The one ID clash, in `iJO1366`, is resolved as you chose. Its own compound keeps `1tdecg3p_p`, and BiGG's universal compound becomes `1tdecg3p_p:-1`, with a warning.

**Same results as before.** I checked four models against the old downloads (the two that ship with the tests, and archived copies of two others):

| Model | Layout | FBA max, old = new |
|---|---|---|
| e_coli_core (`'mat'`) | identical | 0.873922 |
| iJR904 (`'mat'`) | identical | 0.921948 |
| iJO1366 (`'mat'`) | identical, 1 renamed ID | 0.982372 |
| iIT341 (`'sbml'`) | old ID style | 0.692813 |

The minima are 0 for all four, and old and new agree to within 1e-10. The numbers of reactions, metabolites and genes are the same.

**What differs is BiGG 2026's data**, and the help and the PR say so:
- some IDs were renamed (for example 82 of iJO1366's 2,583 reactions);
- charges follow new charge states;
- 4 reactions of iJR904 are written the other way round, with their bounds flipped;
- 14 old models are no longer in BiGG, `Recon3D` among them;
- `'sbml'` no longer comes with the old KEGG and ChEBI annotations.

**Tests**
- Both tests fail on develop's code and pass now.
- Coverage: 15 of 15 lines and 131 of 133. The 2 missed lines are the desktop selection dialog, exempted as before.
- The tests of `readCbModel` and the SBML reader and writer pass.
- One test change you should know about: the network section of `testLoadBiGGModel` no longer requires the download to be identical to the old file, which can't hold with BiGG 2026's data. It compares the layout and FBA instead, and the reason is written in the test.

**PR description:** `specs/20261201-132830-bigg-bio-api/pr-note.md`. Tell me when you want the branch pushed; you can then open the PR against `develop` here: [compare link to the fork, redacted: personal data]

**Follow-ups, not in this PR**
- Other code still points at bigg.ucsd.edu: five metabolite-annotation functions, a tutorial and a documentation link.
- `prepareTest` checks web addresses with `curl -k`, which ignores certificate errors. That's why these two tests failed instead of being skipped when the old certificate expired.

## Diff summary

- **src**, each with a dated NOTE:
  - `src/base/io/BiGG/listBiGGModels.m`: reads https://bigg.bio/api/v3/models with `webread`, checks the response, and returns the old v2 JSON layout (`null` for missing values).
  - `src/base/io/BiGG/loadBiGGModel.m`: reads the v3 list, downloads `<id>.biggr.sbml.gz`, `gunzip`, `readCbModel`. The local functions `convertBiGGModel` (the old `'mat'` or `'sbml'` layout) and `resolveCollisions` (rule R6, warning `renamedIDs`, error `duplicateIDs`) do the conversion. There is a new error for an unknown format.
- **test/verifiedTests/base/testIO:**
  - `testListBiGGModels.m`: offline sections with a `webread` stand-in, and a network section on the new address with `needsWebRead`. The pre-2016b branch was removed.
  - `testLoadBiGGModel.m`: the stand-ins answer in the new formats, with generated gzipped SBML files and a local helper; layout, collision, error and readCbModel checks; the earlier selection assertions unchanged. In the network section, layout and FBA replace `isSameCobraModel`, with the reason stated. The coverage exemption lines are updated (113-114).
- **specs/20261201-132830-bigg-bio-api:**
  - spec, plan, research, data-model, contracts, quickstart, tasks, checklist;
  - `review.md` and `pr-note.md`;
  - `verification/`: research scripts and results, the service check, test-first, coverage, callers, the final check, the baseline extraction script, the test runner and the final-check script;
  - this receipt.
- `.specify/feature.json` is not committed.

## Tests

- **Test first:** testListBiGGModels and testLoadBiGGModel fail with develop's functions first on
  the path (`verification/test-first.txt`).
- **New code:** both pass, including the network sections (iIT341 `'sbml'`, iJO1366 `'mat'`; FBA
  with gurobi).
- **Coverage** (`verification/coverage.jsonl`): listBiGGModels 15/15; loadBiGGModel 131/133. The
  missed lines 113-114 are the desktop dialog, exempted in the test header.
- **Callers** (`verification/callers.txt`): testReadSBML, testReadWriteCbModel,
  testSbmlTestModelToMat, testWriteCbModel and testWriteSBML pass.
- **Final check** (`verification/final-check.txt`): e_coli_core, iJR904 and iJO1366 (`'mat'`) have
  the old field set, order and classes. iIT341 (`'sbml'`) has the old ID style. All four have no
  prefix, unique IDs, and the same counts. FBA max and min equal the old downloads within 1e-10.

## Unresolved issues

- Other bigg.ucsd.edu users (research R9) are a follow-up for the maintainer.
- `prepareTest`'s web-address check ignores certificate errors (`curl -k`). This is a follow-up.
- BiGG 2026 content differences (renamed IDs, charges, directions, 14 removed models, missing
  SBML annotations) are inherent in the new data. They are documented, not resolved.
