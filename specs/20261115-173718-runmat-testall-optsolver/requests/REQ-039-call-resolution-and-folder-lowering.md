# REQ-039: a call from one folder runs a sibling function of the caller instead of the named function; one file that fails to lower breaks its whole folder

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo only where RunMat finds no approved spec covers it).
Found in the first full-suite probe (`results/runmat-testAll/probe-4f6e-full-j12`); still failing on `runmat-f043ad69f`. Reproducers (RunMat-observed; MATLAB results recorded on the COBRA side only, in `results/20261115-runmat-testall-optsolver/probe/rc/triage/matlab-results.txt`) under `results/20261115-runmat-testall-optsolver/probe/rc/triage/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## (a) Wrong callee (≈120 COBRA tests)
Folder A: `entryFn`, `leafFn`. Folder B: `middleFn` and `otherFn`, both calling `leafFn()`. `entryFn` → `middleFn` → `leafFn()` runs `otherFn` (B's sibling) instead, which recurses until the stack overflows. Reproducers `c1-not-enough-inputs/minimal4` (stack overflow), `minimal4c` (writes `trace.txt` showing the misrouting). COBRA: `readCbModel.m:116` → `getDefaultCompartmentSymbols()` (in `src/base/io/utilities`, beside `getDistributedModel.m`) reaches a sibling that needs inputs → `NotEnoughInputs` for every test that loads a model with `getDistributedModel`.
## (b) One failing sibling breaks the folder
Calling any function lowers every `.m` file in its folder; one file with a lowering (MIR) defect makes every function in that folder fail with that file's error (parse errors in a sibling did not). E.g. all 38 toolboxFree tests fail because of `cobraGa.m`; `isValidVmhID` fails because of `getDietEnergy.m`. Expected: a function is affected only by the files it actually calls.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
