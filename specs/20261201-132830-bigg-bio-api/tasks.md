# Tasks: BiGG Models moved to bigg.bio

`F` = `specs/20261201-132830-bigg-bio-api`; `B` = `specs/20261113-142115-test-backfill-tiers`
(its `tools/run_coverage.sh` is the coverage runner).

**Decisions in force** (maintainer, 2026-12-01):
- "Old layout, new data";
- colliding IDs: "Old meaning keeps the ID" (research R6).

**Rules for every task**:
- Run MATLAB through the memory-capped wrapper.
- Keep LF line endings in the four edited files.
- Keep warnings visible.
- Never commit `.specify/feature.json`.

Order: US2 (`listBiGGModels`, small and independent) first, then US1 and US3, which share
`loadBiGGModel.m` and `testLoadBiGGModel.m`, so they run in sequence.

## Phase 1: Setup

- [X] T001 Baseline: extract develop's (6de698345) `listBiGGModels.m` and `loadBiGGModel.m` with `git show`, to put first on the path when the updated tests are run against develop's code (never on the path otherwise). Done by `F/verification/extract_baseline.sh` into a folder outside the repository, so no second copy of the functions is committed under `specs/` (deviation from the first wording, which named `F/verification/baseline/`).
- [X] T002 [P] Record the live service's state on the day of implementation in `F/verification/service-check.txt`: the HTTP status of the old list address (http and https), the new list (`recordsTotal`, the field names, the number of null organisms and null counts), and the HTTP status of `<id>.biggr.sbml.gz` for iJO1366 and iIT341. If any differs from research R1-R3, stop and report.

## Phase 2: Foundational

- [X] T003 Test helper inside `test/verifiedTests/base/testIO/testLoadBiGGModel.m`, at the top of the offline section and not a new file. It writes into the test's `tempname` folder a gzipped SBML file, `<id>.xml.gz`, made with `writeCbModel(model, 'format', 'sbml', ...)` and `gzip` from a `createModel` model whose IDs carry `__<id>__`:
  - reactions `__<id>__R1`, `R2` and `EX___<id>__a_e`;
  - metabolites `__<id>__a[c]`, `b[c]` and `a[e]`;
  - a collision pair: a universal metabolite `x[c]` and a model-specific metabolite `__<id>__x[c]` with different formulas, each in its own reaction;
  - a gene rule on one reaction.

  If `writeCbModel` cannot keep a needed ID, adjust the model, not the conversion, and say so in the test.

  Set `metisbiggrID` on the generated model (the universal `x[c]` gets `x_c:-1`), and check after writing and reading that it survives. If it does not survive, add the annotation to the SBML text before `gzip`, and say so in the test.

  Also write a second file, `<id2>.xml.gz`, with the same collision but without `metisbiggrID`, for the `duplicateIDs` error (data-model.md, rule 4).

## Phase 3: User Story 2 - List the BiGG models as before (P2)

**Independent test**: `testListBiGGModels`:
- offline: a stand-in `webread` gives a v3 list with a null organism and a null count; the result decodes to the v2 layout with `null`; an HTML response raises `COBRA:listBiGGModels:unexpectedResponse`;
- network: structure and `e_coli_core`.

- [X] T004 [US2] Test first: rewrite `test/verifiedTests/base/testIO/testListBiGGModels.m`:
  - an offline section with the stand-in `webread` in a `tempname` folder, added to the path only for that section and removed in all cases. It covers:
    - the decoded fields in the old order (`metabolite_count`, `organism`, `bigg_id`, `gene_count`, `reaction_count`);
    - `results_count == numel(results)`;
    - a null organism and count decoded as `[]`;
    - the unexpected-response error;
  - the network section: `prepareTest('needsWebAddress', 'https://bigg.bio/api/v3/models')`, then the existing assertions. Drop the pre-2016b branch, because 2016b is the minimum, and record the removal.
  - the header: Purpose, Function under test and Authors (add the feature line).

  Run it with T001's baseline first on the path. It must fail (record the failure in `F/verification/test-first.txt`).
- [X] T005 [US2] Implement `src/base/io/BiGG/listBiGGModels.m` (data-model.md, "Model list"):
  - `webread('https://bigg.bio/api/v3/models')`;
  - check that it is a struct with a `data` field, else `error('COBRA:listBiGGModels:unexpectedResponse', ...)` naming the address;
  - build `results` in the old field order, mapping `[]` to `NaN` so that `jsonencode` writes `null`;
  - `str = jsonencode(struct('results_count', n, 'results', results))`.

  Update the help: the new site, the output layout (unchanged), and a dated NOTE (2026-12-01) saying that the list is now BiGG 2026's. Remove the stale inline v2 sample. T004 passes.

## Phase 4: User Story 1 - Load a BiGG model as before (P1)

**Independent test**: offline, T003's file converts to the old `'mat'` layout (field names in order, classes, no prefix, the collision rule, `grRules`, `rxnGeneMat`, `description`) and to the old `'sbml'` layout. Network: iJO1366 and iIT341 against the distributed old downloads.

- [X] T006 [US1] Test first, offline: in `test/verifiedTests/base/testIO/testLoadBiGGModel.m`, change the stand-ins:
  - `webread` returns `data` with `model__bigg_id` and `model__organism`, one organism `[]`;
  - `websave` copies T003's `.xml.gz`.

  Add assertions on the loaded model:
  - **`'mat'`**: `isequal(fieldnames(m), {'S';'mets';'b';'csense';'rxns';'lb';'ub';'c';'osenseStr';'genes';'rules';'metCharges';'metFormulas';'metNames';'grRules';'rxnGeneMat';'rxnNames';'subSystems';'description';'modelID'})`, and the classes of data-model.md;
    - mets `a_c`, `b_c`, `a_e`; rxns `R1`, `R2`, `EX_a_e`;
    - the model-specific `x_c` keeps its formula, and the universal one is renamed to its `metisbiggrID` value, with warning `COBRA:loadBiGGModel:renamedIDs` (checked with `lastwarn`):
      - `'mat'`: `x_c:-1`;
      - `'sbml'`: `x:-1[c]`;
    - `grRules` equals the rule; `rxnGeneMat` is sparse n x g;
    - `description` is `'<id>.mat'`;
  - **`'sbml'`**: mets `a[c]`, `b[c]`, `a[e]`, `x[c]`; `geneNames` without `G_`; `description` `'<id>.xml'`;
  - S, lb, ub and c equal to the generated model's, aligned by ID (FR-006);
  - the errors: an unknown format (`COBRA:loadBiGGModel:unknownFormat`), an HTML list response (`COBRA:loadBiGGModel:unexpectedResponse`), and T003's second file, a collision without `metisbiggrID` (`COBRA:loadBiGGModel:duplicateIDs`).

  Run against the baseline: it must fail (record in `F/verification/test-first.txt`).
- [X] T007 [US1] Test first, network: in the same file, replace the network section:
  - `prepareTest('needsWebAddress', 'https://bigg.bio/api/v3/models')`;
  - for `{'iJO1366.mat', 'iJO1366', 'mat', 'BiGG'}` and `{'iIT341.xml', 'iIT341', 'sbml', 'BiGGSBML'}`:
    - reference = `getDistributedModel(file)`; `model2 = loadBiGGModel(id, format)`; `model3 = readCbModel(id, 'fileType', type)`;
    - `isequal(model2, model3)`;
    - for `'mat'`: `isequal(fieldnames(model2), fieldnames(reference))` and equal classes;
    - for both: equal numbers of reactions, metabolites and genes; no `__<id>__` in rxns or mets; unique IDs;
    - FBA max and min of `model2` equal those of the reference within `tol` for every available LP solver; keep the recorded iIT341 values `0` and `0.692812693473487`;
  - a comment stating why `isSameCobraModel` equality was replaced: BiGG 2026 changed IDs, charges and directions (research R4 and R7), and the maintainer chose "old layout, new data" on 2026-12-01;
  - keep the timeout skip and the final "Could not connect" requirement error.
- [X] T008 [US1] Implement `src/base/io/BiGG/loadBiGGModel.m`:
  - check `format` (`'mat'`, or `'sbml'` mapped to `'xml'` as now; otherwise `COBRA:loadBiGGModel:unknownFormat`), before any download;
  - the list from `https://bigg.bio/api/v3/models`, with the response check (`COBRA:loadBiGGModel:unexpectedResponse`); `modelIDs` from `model__bigg_id`; organisms from `model__organism`, with `[]` as `''`;
  - for each ID:
    - `websave([folder filesep id '.xml.gz'], ['https://bigg.bio/static/models/models/' id '.biggr.sbml.gz'])`;
    - `gunzip` into the folder;
    - `readCbModel([folder filesep id '.xml'])`;
    - `convertBiGGModel(model, id, format)`.

  Leave everything else as it is: the dialog, the prompt, the unknown-ID message, the warning, the struct output and the field-name rule.
- [X] T009 [US1] Implement the local function `convertBiGGModel` at the end of `src/base/io/BiGG/loadBiGGModel.m`, per data-model.md, "ID conversion rules" 1-4 and the two layouts:
  - collision rule R6 with warning `COBRA:loadBiGGModel:renamedIDs`, listing each renamed ID and its new ID;
  - the error `COBRA:loadBiGGModel:duplicateIDs` if IDs still collide;
  - for `'mat'`: `creategrRulesField`, `buildRxnGeneMat`, missing old fields with defaults, the other fields removed, the field order of data-model.md, and `description = [id '.mat']`;
  - for `'sbml'`: the `geneNames` `G_` prefix removed.

  T006 and T007 pass.
- [X] T010 [US1] Help of `src/base/io/BiGG/loadBiGGModel.m`:
  - the new site;
  - the format choices: SBML is always downloaded, and `'mat'` returns the old `.mat` layout;
  - that the models are BiGG 2026's data, so IDs, charges and reaction directions can differ from earlier downloads;
  - the collision rule and its warning;
  - the 14 models of the old site that are no longer listed (research R2);
  - the old SBML annotation fields (KEGG, ChEBI, EC and similar) are no longer available with `'sbml'`;
  - a colliding reaction raises the duplicate error;
  - a dated NOTE (2026-12-01).

## Phase 5: User Story 3 - Choosing models behaves as before (P3)

**Independent test**: the existing offline selection scenarios, unchanged in their assertions, with the stand-ins answering in v3 form.

- [X] T011 [US3] In `test/verifiedTests/base/testIO/testLoadBiGGModel.m`, keep the existing selection assertions unchanged:
  - the default format;
  - the unknown-ID message and continuation;
  - "No model selected.";
  - the dialog and prompt struct, with the `M_3modelC` field name.

  Adjust only the stand-in data: three models in v3 form, and the `.xml.gz` of T003. Confirm that they pass on the new code (SC-005). On develop's code they cannot run, because develop reads the v2 fields. Record that as the expected test-first failure.

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T012 Coverage: `B/tools/run_coverage.sh` for both functions with their tests. Every changed line is covered, or listed in the test header's "Coverage exemptions" with its reason. The existing exemption (the desktop dialog lines) has its line numbers updated. Record the results in `F/verification/coverage.jsonl`.
- [X] T013 [P] Callers' tests run on the new code, with the results in `F/verification/callers.txt`: `testReadSBML`, `testReadWriteCbModel`, `testSbmlTestModelToMat`, `testWriteCbModel` and `testWriteSBML` (readCbModel and SBML), and the two feature tests.
- [X] T014 [P] Content-change evidence for the PR: run `F/verification/research/protoTest.m` against the final `loadBiGGModel` (not the prototype) for e_coli_core, iJR904, iJO1366 and iIT341. Record the field-set check, the prefix check, the renamed IDs and FBA in `F/verification/final-check.txt`.
- [X] T015 Records:
  - `F/review.md`: the impact per function, the verification, the decisions (R6), deviations, and follow-ups (R9: the other BiGG users);
  - `F/pr-note.md`, to the PR standard: the problem (the old site, the expired certificate, the two failing tests), the impact, each function's code before and after, and the BiGG 2026 content changes with numbers (R4, R6, R7, the 14 models), in plain language;
  - the receipt `F/agent-runs/<timestamp>-implement/implementation-receipt.md` (five sections, with Final response verbatim).
- [X] T016 Privacy scan of the staged diff (no machine paths, user names, keys, licences or private project names). Stage the source, tests and `F/` only: not `.specify/feature.json` and not the submodule pointers. Commit as the maintainer without a co-author. Do not push.

## Dependencies

- T001 and T002 come before everything else. T003 comes before T006 and T011.
- US2 (T004 then T005) is independent of US1 and US3.
- US1: T006 and T007 (tests) come before T008, then T009, then T010.
- US3 (T011) follows T008, because it uses the same files.
- T012 to T014 follow all the stories. T015 follows T012 to T014, and T016 comes last.

## Parallel opportunities

- T002 can run with T001.
- US2 (T004-T005) can run alongside T003 and T006-T007, because they touch different files.
- T013 and T014 can run together.

## Implementation strategy

- **MVP**: US1, loading in the old `.mat` layout. This is what `readCbModel(id, 'fileType', 'BiGG')` users need.
- **Then**: US2, the list, and US3, the selection behaviour, which are regression guards.
- **Then**: the records.
- **Stop and report before committing** if:
  - FBA differs from the reference (SC-003);
  - any old field cannot be produced;
  - any caller's test fails.
