# COBRA testAll under RunMat: progress

Full-suite runs of `test/testAll.m` under RunMat with the probe harness (`--jobs` shards; per-test limit 600 s).
The probe overlay replaces only the test runner (`rdir`, `runTestSuite`) to step past RunMat defects REQ-018,
REQ-028, REQ-029 and REQ-036; the COBRA functions under test run unmodified. Solvers: none selectable yet
(REQ-032 and the rest of the solver-selection set), so solver-dependent tests fail or skip.

| Run (results/runmat-testAll/) | RunMat binary | RunMat features | Passed | Skipped | Failed | Not runnable | Wall time |
|---|---|---|---|---|---|---|---|
| probe-4f6e-full-j12 | runmat-4f6e0cb53 | … 091 | 82 | 22 | 511 | 15 | 5 h 20 (12 shards; 514 restarts from REQ-036) |
| probe-933f-full-j12 | runmat-933f65ef7 | + 094, 099 | 82 | 22 | 514 | 13 | 2 h 39 (12 shards) |
| probe-4795-full-j3 | runmat-4795e3602 | + 103 | 82 | 22 | 514 | 13 | 3 h 02 (3 shards) |
| probe-9a03-full-j3 | runmat-9a03b0ed8 | + 105 (REQ-039(b) folder isolation) | **111** | 22 | 485 | 13 | 2 h 49 (3 shards) |
| probe-3afb-full-j3 | runmat-3afb52c71 | + 112 (REQ-039(a)), 114 (REQ-055) | **115** | 22 | 488 | 6 | ≈5 h (3 shards; one slow shard ran alone — fixed in a7e62aee9) |

2026-11-18 (`runmat-9a03b0ed8`): 29 tests newly passing, none regressed — mostly whole folders that one
unlowerable sibling file had broken (testModelBorgifier ×9, testReactingMoieties ×3, testModelManipulation ×3,
testMetaboAnnotator ×2, testSampling ×2, testRefinement ×2, and single tests elsewhere).
Largest remaining clusters: NotEnoughInputs ×120 (REQ-039(a)), `model.S(:,j)` ×36 (REQ-041), SliceNonTensor ×28
(REQ-050), assertions ×24, multi-output targets ×22 (REQ-040), load-then-call ×19 (REQ-042), REQ-032 ×11.

2026-11-18 23:57 (`runmat-384e14aee`, + 112 REQ-039(a) cross-folder callee), subset of the 121 tests that failed
with NotEnoughInputs on `runmat-9a03b0ed8` (`probe-384e-req039a-j3`): 0 passed; 120 get past NotEnoughInputs. Next
stops: 112 × readCbModel "no valid models" (REQ-044, REQ-051, REQ-069, REQ-055 in getDefinedFieldProperties /
verifyModel), 5 × load zero-byte miMATRIX (REQ-065), 2 × libSBML MEX (REQ-077), 2 others.
