# Full verified suite with the change (T017-T018)

The run was made on 2026-11-30 with R2025a, on the reference machine, in two sessions of 5G each
(`run_suite.sh`). It covered 1,176 test files (`test/verifiedTests/**/test*.m`, including the new
`testRemoveRxns`). The results per test are in `suite-results.tsv`.

| Status | Tests |
|---|---|
| passed | 1,137 |
| skipped (requirements not met) | 30 |
| failed | 6 |
| killed (session limit) | 3 |

## Classification

Every failed or killed test was rerun alone (10G) with develop's five functions first on the
path (`extract_baseline.sh`).

| Test | With the change | With develop's functions | Class |
|---|---|---|---|
| testMergeTwoModels | failed, line 87 | passed | **caused by this feature** |
| testTest4HumanFctExt | failed, line 267 | passed | **caused by this feature** |
| testClassifySubgraphIsomorphism | failed, line 129 | failed, line 129 | pre-existing |
| testExtractBondSubgraphs | failed, line 61 | failed, line 61 | pre-existing |
| testListBiGGModels | failed, line 25 | failed, line 25 | pre-existing (network) |
| testLoadBiGGModel | failed in webread | failed in webread | pre-existing (network) |
| testEcosystemScenarios | killed | passed | session limit: passes alone with the change too |
| testPlotEcosystemGrid | killed | passed | session limit: passes alone with the change too |
| testSetWorkerCount | killed | passed | session limit: passes alone with the change too |

## Tests in which a duplicate reaction ID was met

| Test | Warnings | Status |
|---|---|---|
| testFindRxnIDs, testChangeRxnBounds, testRemoveRxns, testBatchAddition | the tests of this feature | passed |
| testMergeTwoModels | removeRxns: 1 | failed |
| testTest4HumanFctExt | findRxnIDs: 44, changeRxnBounds: 43, addMultipleReactions: 2 | failed |

No other test met a duplicate ID. That includes testSubspaces and testQuadLP, which load
`ME_matrix_GlcAer_WT` (six duplicated IDs) but never look a reaction up by ID.

## Causes of the two failures

- **testMergeTwoModels**: `mergeTwoModels` merges two models that both contain `Rcommon`, then calls
  `checkDuplicateRxn`. That function finds the two identical columns and removes the second with
  `removeRxns(model, model.rxns(removedRxnInd))`, that is, by its ID. The ID is shared with the
  copy to keep, so `removeRxns` now removes both, and the merged model has 6 reactions instead of
  7. It used to work only because `removeRxns` removed the first copy alone, which in
  `checkDuplicateRxn`'s case is the kept one (the merged model then held the other copy).
- **testTest4HumanFctExt**: on its crafted model, three of the 460 results of
  `test4HumanFctExt` change (`compareTest4HumanFctExt.m`):

  | Result | develop | changed | Reason |
  |---|---|---|---|
  | synthesis of glutamate from ornithine | 2000 | 1000 | `addDemandReaction` added `DM_glu-L(c)` a second time on develop, and `model.c(ismember(...)) = 1` set the objective on both copies |
  | synthesis of proline from ornithine | 2000 | 1000 | the same for `DM_pro-L(m)` |
  | secretion of arginine | 1000 | 2000 | `test4HumanFctExt` renames `EX_arg_L(e)` to `EX_arg-L(e)`. The crafted model holds both spellings, so two `EX_arg-L(e)` result, and `changeObjective` now sets the objective on both |

  The test's reference counts (1000: 130, 2000: 2) were recorded from develop's results. They
  are now 131 and 1.

## After the two approved fixes (T024-T027)

The maintainer approved both fixes on 2026-11-30.

- **`checkDuplicateRxn`** removes the duplicates by position (FR-013).
- **`testTest4HumanFctExt`**'s reference counts are updated, with their reasons (FR-014).

Rerun alone (8G):

| Test | Result |
|---|---|
| testCheckDuplicateRxn (new section; fails with develop's checkDuplicateRxn) | passed |
| testMergeTwoModels | passed |
| testTest4HumanFctExt | passed |
| testGenerateFullRowRankFR (calls checkDuplicateRxn) | passed |
| testCreatePanModels (calls checkDuplicateRxn) | skipped: requirements not met, as in the full run |

The other callers of checkDuplicateRxn (buildModelStorage, performSanityChecksonRecon,
curateGrowthRequirements, refinementPipeline) have no test.

With the fixes, no test fails because of this feature. The remaining failures are the four
pre-existing ones above.
