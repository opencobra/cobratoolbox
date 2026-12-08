# Implementation Plan: BiGG Models moved to bigg.bio

**Branch**: `20261201-132830-bigg-bio-api` | **Date**: 2026-12-01 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261201-132830-bigg-bio-api/spec.md`

## Summary

`listBiGGModels` and `loadBiGGModel` call the old BiGG site, which now only redirects to an expired
certificate, so both fail for every user and both tests fail on every branch. They move to
`bigg.bio`. The maintainer chose "old layout, new data" (2026-12-01):

- **`listBiGGModels`** builds its old v2 JSON text from the new v3 list.
- **`loadBiGGModel`** downloads the gzipped SBML file of a model and reads it with `readCbModel`.
  A local function then converts it to the layout that the old `'mat'` or `'sbml'` download gave:
  - IDs without the `__<model>__` prefix, in the old style;
  - for `'mat'`: the old field set, field classes and field order, with `grRules`, `rxnGeneMat` and
    `description`.

  IDs that collide after the prefix is removed are resolved as in research R6. The interface and
  all other behaviour stay as they are.
- **The tests** follow the new site. The network section's exact-equality check
  (`isSameCobraModel`) becomes a layout and FBA comparison with the distributed old downloads,
  because BiGG 2026 changed some of the data.

## Technical Context

**Language/Version**: MATLAB R2025a (the toolbox supports R2016b and later; `webread`, `websave`,
`gunzip` and `jsonencode`/`jsondecode` are base MATLAB since R2016b)

**Primary Dependencies**: the toolbox's `readCbModel` (SBML through the libSBML binaries shipped in
`binary/`), `creategrRulesField`, `buildRxnGeneMat`

**Storage**: a temporary folder per call (`tempname`, removed by `onCleanup`), as before

**Testing**: `testListBiGGModels`, `testLoadBiGGModel` (`test/verifiedTests/base/testIO`),
`runScriptFile`, and coverage via `run_coverage.sh`

**Target Platform**: every platform the toolbox supports. CI runs the tests headless.

**Project Type**: MATLAB library (COBRA Toolbox)

**Performance Goals**: none. Reading SBML is slower than loading a `.mat` (iJO1366 reads in about
a minute). That is inherent in the new site, which offers no `.mat`, and is reported in the PR.

**Constraints**:
- outputs as before (Principle II);
- no new dependency (XI);
- LF line endings kept in all four files (checked: ASCII, LF).

**Scale/Scope**: 2 source files, 2 test files. The list has 4,881 models.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality**:
  - Interface boundaries: the two public functions and `readCbModel`'s `'BiGG'`/`'BiGGSBML'`
    types.
  - The conversion does not change the network (FR-006): S, bounds, objective, rules and
    metabolite data are carried over, and only IDs and the layout change.
  - Content changes made by BiGG 2026 are documented, not hidden (FR-009).
  - Principle II: the signatures, defaults, messages, warning text, struct output and output order
    are unchanged.
  - The output content changes because BiGG's data changed. This was approved by the maintainer
    ("old layout, new data"), and it is stated in the help NOTE and the PR.
- **Testing and reproducibility**: Principle III and its network rule.
  - Offline sections use stand-ins for `webread`, `websave`, `input` and `listdlg`, as now, plus a
    generated gzipped SBML file. They cover the conversion, the collision rule and the error
    paths.
  - The network section is skipped when `https://bigg.bio/api/v3/models` is unreachable
    (`prepareTest('needsWebAddress', ...)`).
  - Each test is run on develop first, and must fail there for the reasons recorded.
  - Every changed line is covered or exempted (FR-011).
- **User experience and diagnostics**:
  - An unexpected response raises a `COBRA:<function>:unexpectedResponse` error naming the address.
  - Renamed colliding IDs raise the warning `COBRA:loadBiGGModel:renamedIDs`.
  - The existing messages, the warning "No model selected." and the prompt are unchanged.
  - No output at the default print level beyond what `readCbModel` prints.
- **Performance and numerical integrity**: FBA max/min of the converted models equal the old
  downloads' (research R7). No solver behaviour changes.
- **External-solver configuration audit**: N/A. The feature invokes no solver; the tests use the
  default LP solver as before.
- **Dependency minimisation**: None.
  - The code uses only base MATLAB (`webread`, `websave`, `gunzip`, `jsonencode`) and toolbox
    functions.
  - The tests' requirements stay as they are: an LP solver (`prepareTest('needsLP', ...)`, for
    FBA) and the network address, which is unavoidable for a web service.
- **Spec-driven scope control**:
  - Edited: `src/base/io/BiGG/listBiGGModels.m`, `src/base/io/BiGG/loadBiGGModel.m`,
    `test/verifiedTests/base/testIO/testListBiGGModels.m` and
    `test/verifiedTests/base/testIO/testLoadBiGGModel.m`.
  - Read-only: `readCbModel`, `creategrRulesField`, `buildRxnGeneMat`, `test/models`,
    `external/`, and the other BiGG users (R9).
  - No new dependency, no new abstraction: the conversion is a local function.
- **MATLAB coding standards**:
  - Warnings stay visible; errors propagate.
  - No `evalc` shadowing of built-ins. The existing test already uses `evalc` to capture a
    message, and that is kept.
  - No `nargin` use is added; the existing `nargin == 0` test is kept.
  - Each changed function gets a dated NOTE in its help (VII-E).
- **Parameter-setting fidelity**: N/A (no ported or literate output).
- **Artifact placement**:
  - All new files are Spec Kit artifacts in `specs/20261201-132830-bigg-bio-api/`, with research
    scripts and results in `verification/research/`.
  - The test's generated SBML lives in a `tempname` folder and is deleted.
  - No new fixture: the references are the existing `test/models` files.
  - `.specify/feature.json` is not committed.

**Gate result**: pass. The one content change (BiGG 2026's data) is approved by the maintainer and
disclosed.

## Project Structure

### Documentation (this feature)

```text
specs/20261201-132830-bigg-bio-api/
├── spec.md
├── plan.md                 # this file
├── research.md             # R1-R9
├── data-model.md           # the two old layouts and the conversion rules
├── quickstart.md           # validation scenarios
├── contracts/functions.md  # the interfaces of the two functions
├── checklists/requirements.md
├── verification/research/  # research scripts and RESULT lines
└── tasks.md                # next phase
```

### Source Code (repository root)

```text
src/base/io/BiGG/
├── listBiGGModels.m        # v3 list -> old v2 JSON text
└── loadBiGGModel.m         # v3 list, .biggr.sbml.gz, readCbModel, local conversion to the old layout

test/verifiedTests/base/testIO/
├── testListBiGGModels.m    # offline stand-in sections + network section
└── testLoadBiGGModel.m     # offline sections (stand-ins answer in the new formats) + network section
```

**Structure Decision**: the existing files are changed in place, and the conversion stays local to
`loadBiGGModel.m`. Nothing moves.

## Complexity Tracking

No violation to justify.

## Decisions

- **Colliding IDs (research R6)**: decided by the maintainer on 2026-12-01, "Old meaning keeps the
  ID". The model-specific entity keeps the classic ID, and the universal entity takes its BiGG 2026
  charge-qualified ID, with a warning.
