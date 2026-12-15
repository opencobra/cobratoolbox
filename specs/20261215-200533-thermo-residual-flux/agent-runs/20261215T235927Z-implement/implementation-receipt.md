# Implementation receipt: residual fluxes and thermodynamic consistency

- **Date**: 2026-12-15
- **Command**: maintainer, 2026-12-15: "I've found this defect lets fix it in a seperate branch with
  its test and push it and make a PR to the COBRA Develop" (tasks T001 to T005)
- **Branch**: `20261215-200533-thermo-residual-flux`, from `upstream/develop` at `25990cea6`
- **Files**: `src/analysis/thermo/findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m`,
  `test/verifiedTests/reconstruction/testCheckModelProperties/testCheckModelProperties.m`,
  `test/known-defects.md` (regenerated), this feature's folder.
- **Verification**: `verification/test-first.txt` (fails before the fix), `verification/test-final.txt`
  (passes; loop model over five seeds; ecoli_core; `checkcode` unchanged), registry up to date.
- **Not verified here**: Recon3D and the ReconXKG networks; line coverage; CI.
