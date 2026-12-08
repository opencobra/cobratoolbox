# Downstream comparison (T019-T021, FR-015)

The maintainer asked (2026-12-08): "check to see if any caller result down stream changes".

## How

**The suite run**:
- **What ran**: on 2026-12-08, with R2025a, the whole verified suite (1,178 test files) and the two
  edited `tutorialDerived` scripts were run in two 5G sessions (`run_compare_suite.sh`).
- **The comparison shim** (`compareShim/`, `makeShim.sh`) was first on the path for every test.
  Each call of `removeRxns` or `removeMetabolites` ran:
  - the base commit's code (ffdc57f96);
  - the fixed code, on the same inputs.

  Each call was recorded, and the fixed outputs were returned. So the test statuses are those of
  the fixed code.
- **The switched call sites**: for the 9 sites that now pass `'exclusive'` instead of
  `'inclusive'`, the base code was given `'inclusive'`. Their records therefore compare each
  caller's result before and after the whole change.
- **The self-check** of the shim is in `shim-check.txt`.

**Models with constraints**: the suite rarely uses models with constraints, so the four distributed
models that carry `C` were analysed directly (`model-scan.txt`).

## Tests

| Status | Tests |
|---|---|
| passed | 1,141 |
| skipped (requirements not met) | 30 |
| failed | 6 |
| killed (5G session limit) | 3 |

Each failed or killed test was rerun alone (10G), with the fixed code and with the base code
(`classification.txt`):

| Test | Fixed code | Base code | Class |
|---|---|---|---|
| testConstraintModifciation | failed, line 108; passes after the fix below | passed | **caused by this feature, fixed** |
| testGet_py_path | failed, line 39 (`py.sys.path`) | same | pre-existing (no Python) |
| testExtractBondSubgraphs | failed, line 61 | same | pre-existing |
| testClassifySubgraphIsomorphism | failed, line 129 | same | pre-existing |
| tutorial_findThermoConsistentFluxSubset | failed: `driver_thermoModelLoad` missing, before any removal | same | pre-existing |
| tutorial_thermoKernel | same | same | pre-existing |
| testEcosystemScenarios, testPlotEcosystemGrid, testSetWorkerCount | killed; pass alone | pass alone | session limit (as on 2026-11-30) |

**testConstraintModifciation**: when no constraint is left, `'legacy'` used to remove the fields
`C`, `d`, `dsense`, `ctrs` and `ctrNames`, through `removeCOBRAConstraints`. The first version of
the fix kept an empty `C`. `'legacy'` now removes them again, the help says so, and
`testRemoveRxns` asserts it.

## Calls

50 tests call the two functions: 491 calls, from 24 `src` functions and from the tests.

| Class | Calls | Call sites | Meaning |
|---|---|---|---|
| same | 63 | 14 | every output equal |
| list-unrequested | 395 | 51 | only an empty list changed form (`{''}` or `[]` to an empty cell), in an output the caller does not request |
| list-requested | 12 | 8 | the same, in an output the caller requests |
| model | 13 | 13 | the model differs |
| base-error | 4 | 4 | the base code stopped |
| new-error | 4 | 3 | the fixed code stopped |

Details by call site are in `calls.tsv`, and by test in `suite-results.tsv`.

- **model**: 12 calls are in `testRemoveRxns` and `testRemoveMetabolites`; they are the fixed
  defects. The 13th is `testConstraintModifciation` line 107 (above). **No `src` caller's model
  output changed.**
- **The switched call sites**: all 55 calls give the same result as before. They come from:
  - `findStoichConsistentSubset:836` (30 calls);
  - `findFluxConsistentSubset:296` (8);
  - `findThermoConsistentFluxSubset:232` and `:610` (17).
- **list-requested outside the two tests**:
  - **`fastcore:191`** (testFASTCORE, testRFASTCORMICS): `ctrsRemoveList` is used only in
    `ismember(model_orig.ctrs, ctrsRemoveList)`, which gives the same result for `{''}` and an
    empty list.
  - **`regulariseMitochondrialReactions:87`** (testRegulariseMitochondrialReactions): it requests
    `metRemoveList` and `ctrsRemoveList`, but uses neither and returns neither (its outputs are
    `modelOut`, `options`, `problemRxnList` and `fixedRxnList`).
- **Errors**:
  - 7 calls are error checks in the tests, where the base and the fixed code stop with the same
    message (an invalid parameter, an unknown `rxnRemoveMethod`, and the ambiguous field of
    testGetModelFieldsForType).
  - The 8th is the unknown `ctrsRemoveMethod`: before, it stopped with "Unrecognized function or
    variable 'bool'"; now it stops with `COBRA:removeRxns:ctrsRemoveMethod`.

## Models with constraints (model-scan.txt)

Only 3 calls from `src` in the suite had a model with `C`, so the effect of the new default was
measured on the four distributed models that carry constraints.

| Model | Reactions | Constraints | Two-entry rows | Rows with 3+ entries |
|---|---|---|---|---|
| Harvey_1_03d | 81,094 | 103,600 | 101,144 | 2,429 |
| Harvetta_1_03d | 83,521 | 107,351 | 104,892 | 2,430 |
| mWBM_CSM5MCXD_male | 266,525 | 376,314 | 373,809 | 2,429 |
| mWBM_CSM5MCY2_female | 254,418 | 358,879 | 356,375 | 2,430 |

Almost every constraint is a coupling constraint with two entries, `v_r - c*v_bio (sense) d`. When
a reaction is removed, the new default keeps its rows without it, and the old default dropped them.

- **An ordinary reaction removed** (`v_r` gone): the leftover `-c*v_bio (sense) d` holds for every
  biomass flux within its bounds (checked row by row), so no optimisation result can change. FBA
  confirms it: removing `Colon_10FTHFtm` gives the same status and objective, old and new, in all
  four models.
- **A biomass reaction removed** (27 organ biomass reactions in Harvey, 29 in Harvetta; 123 and 113
  in the microbiome models, including the microbes' `biomassPan`): the leftovers `v_r (sense) d`
  are real limits, about 4,000-10,000 per biomass reaction. The new default keeps them, and the old
  one dropped them, which freed the coupled reactions. In every case tried, the model was
  infeasible after the removal with both defaults:
  - Kidney and Colon biomass, in the four models;
  - `panBacteroides_uniformis_biomassPan` in the male microbiome model, with FBA on three of its
    coupled reactions.

  The models need that biomass, so in practice the difference does not show.
- **Rows with three or more entries**: 2,429-2,430 per model, involving 1,723 reactions. Their
  leftovers were not analysed row by row. A removal of one of these reactions can keep a limit the
  old default dropped.

## Conclusion

In the verified suite, no caller's result changes, except where it was the defect fixed (the two
functions' own tests). The empty lists' new form does not change any caller's result. The 9
switched call sites give the same results as before.

On the whole-body models, the new default changes optimisation results only when the removed
reaction is a biomass reaction or one of the 1,723 reactions in rows with 3+ entries. In the cases
tried, the model was infeasible either way.

Outside this repository's tests, the following calls change behaviour:
- `'inclusive'` calls in the `tutorials` and `papers` submodules (not edited);
- callers that pass `'infeasible'` on models with constraints (`fastcore`, `XomicsToModel`,
  `regulariseMitochondrialReactions`, which now get the corrected `'infeasible'`; none of these
  calls had a model with `C` in the suite).
