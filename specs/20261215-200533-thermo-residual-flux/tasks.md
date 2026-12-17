# Tasks: residual fluxes and thermodynamic consistency

- [X] T001 [US1] Add the loop-model section to
  `test/verifiedTests/reconstruction/testCheckModelProperties/testCheckModelProperties.m` and run it
  by name on the base code: expected to fail at the loop assertion (`verification/test-first.txt`).
- [X] T002 [US1] In `src/analysis/thermo/findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m`,
  lines 469 to 476: compare the repaired and the unrepaired flux with `param.epsilon`.
- [X] T003 [US1] Run the test by name; the loop booleans for seeds 1 to 5; ecoli_core with
  `rng(2)` and `rng(5)`; the tutorial test by name; `checkcode` (`verification/test-final.txt`).
- [X] T004 Update the test header; `python3 .github/scripts/known_defects.py` and `--check`;
  `review.md`, `pr-note.md`, receipt.
- [X] T005 Stage only the two files, the registry if it changed and this folder; privacy scan;
  commit as the maintainer; push; prefilled pull request link.
- [X] T006 [US1] Measure the residue and the result for several values of `param.epsilon` on the loop
  model, ecoli_core and Recon3D (`verification/epsilon.txt`).
- [X] T007 [US1] Default `param.epsilon = feasTol*10`, help and comments; test without
  `param.epsilon`, failing with the former default (`verification/test-default-epsilon.txt`).
- [X] T008 Update the records and the pull request text; commit; push.
