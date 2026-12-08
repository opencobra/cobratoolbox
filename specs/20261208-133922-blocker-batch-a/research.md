# Research: Blocker batch A

## R1 — How to check calcdGHT's enthalpy

- **Decision**: check against the Gibbs-Helmholtz relation, `dHf0 = -T^2 d(dGf0/T)/dT`. The
  derivative is a central difference of `calcdGHT`'s own `dGf0` at `temp ± h`, with the same
  `dHzero`. This applies if, in the code, `dGf0`'s temperature dependence uses the same
  Debye-Hückel coefficient model as the enthalpy formula. If it does not, the check uses Alberty's
  tabulated standard transformed enthalpies for reactants of 1-3 species, from the `Alberty2006`
  data shipped with the toolbox, which holds `dGzero` and `dHzero` for each species.
- **Rationale**: the enthalpy formulas were generated in Mathematica (`dHfn.nb`, not in the
  repository). An independent check is needed, and the thermodynamic identity is exact.
- **Alternatives**:
  - trusting the closed forms: rejected, they were never run;
  - leaving `dHf0` NaN: rejected by the maintainer.

## R2 — issueConfirmationWarning is resolved by its help

- **Decision**: correct the help to describe the code. The registry entry is closed as resolved
  (help corrected), not as fixed.
- **Rationale**: the maintainer's decision of 2026-12-08. Eight functions call it on models with
  `C` or `E`; a prompt would block scripts and stop batch runs.

## R3 — position matches the whole attribute name

- **Decision**: a regular expression anchored at the start of the line or at white space, followed
  by `="`.
- **Rationale**: CellDesigner XML attributes are separated by white space. `metaid` and
  `celldesigner:id` must not match `id`. A namespaced name such as `celldesigner:id` still matches
  when it is asked for in full.

## R4 — The callers' check

- **Decision**: run the callers' verified tests on the fixed code, and rerun each failure on the
  base commit. A differential shim, as in the previous feature, is not used here.
- **Rationale**:
  - The fixes change results only where a result was the defect: an error, NaN, a missing file, a
    wrong sign, or an ignored `ExclList`.
  - The exception is `convertToIrreversible` on models with `C`, which is checked separately: its
    callers' tests are run, and the flux-mapping check of plan item 12 shows that the new `C` is
    exact.
- **Alternative**: a shim over 13 functions. Rejected as disproportionate for this batch. The
  maintainer can ask for it for any function.
