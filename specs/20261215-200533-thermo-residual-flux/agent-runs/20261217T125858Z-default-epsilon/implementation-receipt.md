# Implementation receipt: default of param.epsilon

- **Date**: 2026-12-17
- **Tasks**: T006 to T008, approved by the maintainer
- **Branch**: `20261215-200533-thermo-residual-flux` (#2742)
- **Files**: `findThermoConsistentFluxSubset.m` (default, help, comments),
  `testCheckModelProperties.m` (a call without `param.epsilon`), this feature's folder.
- **Verification**: `verification/test-default-epsilon.txt` (fails with the former default, passes
  after), `verification/epsilon.txt` (loop model, ecoli_core, Recon3D).
- **Not verified here**: `thermoKernel`, which has no test; CI.
