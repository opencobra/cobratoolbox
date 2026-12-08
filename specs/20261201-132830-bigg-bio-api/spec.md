# Feature Specification: BiGG Models moved to bigg.bio

**Feature Branch**: `20261201-132830-bigg-bio-api`

**Created**: 2026-12-01

**Status**: Draft

**Input**: User description: "BiGG Models moved: make listBiGGModels and loadBiGGModel work with the new BiGG site (bigg.bio) without changing their outputs." Maintainer, 2026-12-01: "Load it with SBML but then convert it to mat inside the loadBiGGModel and make sure you get the same result as before. keep the other behaviour same as it was working before this problem. the output of these functions should not change after this fix". On the content question the maintainer chose **"Old layout, new data"**: the models come from the new site and are converted to the layout the old files gave; their content is BiGG 2026's, and the differences are documented.

## Background (verified 2026-12-01)

- `testListBiGGModels` fails with "JSON syntax error ... found '<'". `testLoadBiGGModel` fails with "Secure connection to https://bigg.ucsd.edu/api/v2/models not established". Both fail on `develop` and on every branch.
- **Cause.** Both functions call `http://bigg.ucsd.edu/api/v2/...`. That address now redirects to https, whose certificate expired on 2026-11-28:
  - `listBiGGModels` does not follow the redirect, so it receives the HTML of the redirect page;
  - `loadBiGGModel` follows it and stops on the certificate.

  The old site states that its data has not been updated since 2019, and it points to `bigg.bio`, described in the BiGG 2026 paper.
- **The new site.** It offers a new model list (4,881 models, with renamed fields) and model files in SBML, JSON and YAML only. It has no `.mat` files and none of the old file names.
- **Content.** The new models differ from the old files in content as well as in format. Checked against archived copies of the old `e_coli_core.mat` and `iJR904.mat`:
  - **The same:** the numbers of reactions, metabolites and genes, and the FBA optimum (0.873922 and 0.921948).
  - **ID form:** reaction and metabolite IDs carry a `__<model>__` prefix (70 of 95 reactions in `e_coli_core`), and metabolites read back with a different compartment notation.
  - **Layout:** the order and the field set differ. For example, `grRules` and `rxnGeneMat` are missing, and about 15 fields are new.
  - **Data:** BiGG 2026 changed some of the data itself:
    - `e_coli_core` has 3 renamed reactions.
    - `iJR904` has 70 reaction and 17 metabolite IDs renamed or merged, 507 changed charges and 3 changed formulas.
    - 4 reactions of `iJR904` are written in the opposite direction, with their bounds flipped. The network is equivalent, with the sign of those fluxes reversed.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Load a BiGG model as before (Priority: P1)

A modeller calls `loadBiGGModel('iJO1366')`, or `readCbModel('iJO1366', 'fileType', 'BiGG')`, and gets a COBRA model in the same layout the old `.mat` download gave: the same fields, field types and identifier style. They can run the same analyses as before, with the same FBA optimum.

**Why this priority**: Loading a model is the purpose of the function, and it fails today for every user.

**Independent Test**: Load a model from the new site with the default format, and compare its layout with the distributed copy of the old download. Run FBA on both.

**Acceptance Scenarios**:

1. **Given** the new site is reachable, **When** a model is loaded with the default format, **Then** the model has the field set, field types and identifier style of the old `.mat` download, and no ID carries the `__<model>__` prefix.
2. **Given** the same model, **When** FBA is run, **Then** the optimum equals that of the old download within the test tolerance.
3. **Given** the `'sbml'` format (or `readCbModel` with `'BiGGSBML'`), **When** a model is loaded, **Then** it has the layout that reading the old BiGG SBML file gave.

---

### User Story 2 - List the BiGG models as before (Priority: P2)

A user calls `listBiGGModels()` and gets the same kind of output as before: the JSON text with `results_count`, and `results` entries holding `bigg_id`, `organism`, `metabolite_count`, `reaction_count` and `gene_count`. It now lists the models of the new site.

**Why this priority**: The function fails today, and its output is parsed by user code.

**Independent Test**: Decode the output and check its structure and that `e_coli_core` is listed.

**Acceptance Scenarios**:

1. **Given** the new site is reachable, **When** `listBiGGModels()` is called, **Then** it returns text that decodes to `results_count` and `results` with the five fields per model, and `results_count` equals the number of entries.
2. **Given** the same call, **Then** `e_coli_core` is among the listed models.

---

### User Story 3 - Choosing models behaves as before (Priority: P3)

All the other behaviour of `loadBiGGModel` stays the same:
- the selection dialog, or the typed prompt when there is no desktop;
- the message for IDs that are not in BiGG, after which the remaining IDs are still loaded;
- the warning when nothing is left to load;
- a struct of models when several are chosen in the dialog, with field names that start with a letter;
- several outputs for several IDs.

**Why this priority**: This behaviour already works and must not regress. It is checked without a network.

**Independent Test**: The existing offline section of `testLoadBiGGModel`, with its stand-ins answering in the new site's list format.

**Acceptance Scenarios**:

1. **Given** a stand-in site with three models, **When** the existing selection scenarios run, **Then** they give the same results as before.

### Edge Cases

- **The site cannot be reached.** The network checks skip the tests, as before. A function called directly stops with the network error, as before.
- **The requested ID is not in the new list.** It is reported by the existing message and skipped. 14 of the old site's 108 models are not in the new list (verified 2026-12-01): `Recon3D`, `iCHOv1`, `iCHOv1_DG44`, `iEKO11_1354`, `iHN637`, `iIS312` and its three stage models, `iLJ478`, `iMM1415`, `iRC1080`, `iUMNK88_1353` and `iYS1720`. These can no longer be loaded from BiGG. The help and the PR say so.
- **The site returns an error page instead of data.** The functions stop with an error that names the address, instead of a parsing error.
- **Models that BiGG 2026 changed** in IDs, charges, formulas or reaction direction. They are returned as BiGG now publishes them, in the old layout. This is documented in the help.
- **The list now holds 4,881 models instead of 108.** The selection dialog and the typed prompt show all of them.
- **A model whose IDs, after removing the prefix, collide with another ID of the same model.** For example, iJO1366 holds two different compounds that would both become `1tdecg3p_p`. Following the maintainer's decision of 2026-12-01 ("Old meaning keeps the ID"):
  - the model-specific entity, the one that carried the prefix and the old meaning, keeps the classic ID;
  - the universal entity takes its BiGG 2026 ID, and a warning lists the rename.

  Only if IDs still collide after that does the load stop with a clear error.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: `listBiGGModels` MUST read the model list from the new BiGG site, and MUST return JSON text with the old layout: `results_count`, and `results` with `bigg_id`, `organism`, `metabolite_count`, `reaction_count` and `gene_count` per model. Its signature does not change.
- **FR-002**: `loadBiGGModel` MUST read the model list and the model files from the new BiGG site. It downloads the SBML file for both formats.
- **FR-003**: For format `'mat'` (the default, and `readCbModel` with `'BiGG'`), `loadBiGGModel` MUST convert the downloaded model to the layout of the old `.mat` download:
  - the same field set and field types;
  - reaction and metabolite IDs in the old style, without the `__<model>__` prefix (metabolites as `id_compartment`);
  - `grRules` and `rxnGeneMat`;
  - `description` set as the old download set it.
- **FR-004**: For format `'sbml'` (and `readCbModel` with `'BiGGSBML'`), `loadBiGGModel` MUST return the model as read from the SBML file, with these converted to what reading the old BiGG SBML file gave:
  - the identifier style: no `__<model>__` prefix, and metabolites as `id[compartment]`;
  - `geneNames` without the `G_` prefix;
  - `description`.

  The old file's annotation fields that BiGG 2026's SBML no longer carries (KEGG, ChEBI, MetaNetX, SEED, EC and similar) cannot be restored. This is documented in the help and the PR.
- **FR-005**: The interface and all other behaviour of `loadBiGGModel` MUST stay as they are:
  - the arguments and their defaults, the dialog and the prompt, the message for unknown IDs;
  - the warning "No model selected.", the struct output and its field names, the order of the outputs.
- **FR-006**: The conversion MUST NOT change the network that the data describe. Stoichiometry, bounds, objective, gene rules and metabolite data are carried over unchanged, apart from IDs and layout.
- **FR-007**: The conversion MUST NOT return duplicate IDs. If removing the prefix makes two IDs equal:
  - the entity that carried the prefix keeps the classic ID;
  - the other takes its BiGG 2026 ID (from the `metisbiggrID` or `rxnisbiggrID` field), with a warning listing the rename.

  If IDs still collide after that, or that field is missing, the load MUST stop with a clear error (decision of 2026-12-01).
- **FR-008**: When the site returns something other than the expected data, both functions MUST stop with an error that names the address.
- **FR-009**: The help of both functions MUST name the new site, and MUST state that the models are BiGG 2026's data in the old layout, so IDs, charges and reaction directions can differ from earlier downloads. Each changed function gets a dated NOTE.
- **FR-010**: The tests MUST:
  - check the network requirement against the new address;
  - answer in the new site's formats in the offline stand-ins;
  - in the network section, compare the layout (field set, field types, sizes, ID style) and the FBA results with the distributed copies of the old downloads, instead of requiring identical models.

  The replaced equality assertion and the reason it was replaced MUST be stated in the test.
- **FR-011**: Every changed line MUST be covered by a test, or recorded as an exemption with its reason.

### Key Entities

- **Model list entry**: one BiGG model, with its ID, organism and counts of metabolites, reactions and genes. The new site uses different field names, so the old names are restored.
- **BiGG model (old layout)**: the COBRA model structure that the old `.mat` (or old SBML) download produced, defined by its field set, field types and identifier style. The distributed copies `iJO1366.mat` and `iIT341.xml` in `test/models` are references for it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: `testListBiGGModels` and `testLoadBiGGModel` pass when the new site is reachable, and are skipped, not failed, when it is not.
- **SC-002**: A model loaded with format `'mat'` has exactly the field set and field types of the distributed old download of the same model, and the same numbers of reactions, metabolites and genes.
- **SC-003**: The FBA maximum and minimum of a loaded model equal those recorded for the old download within 1e-6. Where they do not, the difference is traced to a documented BiGG 2026 data change and reported to the maintainer before commit.
- **SC-004**: No ID in a loaded model carries the `__<model>__` prefix, and no ID occurs twice.
- **SC-005**: The assertions of the existing offline selection scenarios are unchanged and pass. Only their stand-in data follows the new site's formats.

## Assumptions

- The new site's list and file addresses are stable public interfaces. The BiGG 2026 paper describes them as a versioned API.
- The distributed `iJO1366.mat` and `iIT341.xml` are the old BiGG downloads: the test asserted that they were identical to them while the old site worked.
- The old site is not used, even as a fallback. Its data is frozen, and the maintainer chose the new data.
- Mapping renamed IDs back to their old names (BiGG lists old IDs for some entities) is out of scope.
- Other code that uses BiGG addresses is out of scope and is listed for a follow-up:
  - `getIds2VMH`, `parseBiggID4VMH`, `linkComparison`, `parseMetaNetXWebpage` and `assignMetaboliteIDs` (metabolite annotation, `src/dataIntegration/metaboAnnotator`);
  - the BiGG validator link in `documentation/source/notes/notes.md`.
- `readCbModel` needs no change: its `'BiGG'` and `'BiGGSBML'` types call `loadBiGGModel`.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|----------------------|------------------|-----------------------------------|
| US1-1, FR-003, FR-006, FR-007, SC-002, SC-004 | test/verifiedTests/base/testIO/testLoadBiGGModel | src/base/io/BiGG/loadBiGGModel |
| US1-2, SC-003 | test/verifiedTests/base/testIO/testLoadBiGGModel | src/base/io/BiGG/loadBiGGModel |
| US1-3, FR-004 | test/verifiedTests/base/testIO/testLoadBiGGModel (`'sbml'` and `readCbModel` `'BiGGSBML'`) | src/base/io/BiGG/loadBiGGModel |
| US2-1, US2-2, FR-001 | test/verifiedTests/base/testIO/testListBiGGModels | src/base/io/BiGG/listBiGGModels |
| US3-1, FR-005, SC-005 | test/verifiedTests/base/testIO/testLoadBiGGModel (offline section) | src/base/io/BiGG/loadBiGGModel |
| FR-002, FR-008 | testLoadBiGGModel and testListBiGGModels (stand-in returning an error page) | src/base/io/BiGG/loadBiGGModel, listBiGGModels |
| FR-009 | review of the help text — (no test) | src/base/io/BiGG/loadBiGGModel, listBiGGModels |
| FR-010, FR-011, SC-001 | the two tests and the coverage run | — |
