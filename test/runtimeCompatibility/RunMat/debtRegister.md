# RunMat compatibility debt register

The rules for this register, the markers and the re-check are in the constitution, Principle VIII-Runtime
(`.specify/memory/constitution.md`). This file lists the debt; it does not restate those rules.

- **Runtime**: RunMat (https://github.com/runmat-org/runmat), first measured with v0.6.2 (`feature/clean-room-matlab-builtins` @ `ebc6509f3`); re-checked 2026-11-15 at `dabf48a44` built against the system HDF5.
- **Marker**: `% RUNTIME-DEBT(RunMat:<id>)`, one row below per marker occurrence.
- **Reproducers**: `repro/<id>/`. Each `expected.txt` is the MATLAB R2026a output.
- **Re-check**: `recheckRunMat.sh <runmat binary> [repository root]`.
- **Defect IDs**: from `specs/20261102-153951-runmat-compat/reports/runmat-compat-report.md` (D1–D22) and
  `specs/20261104-001324-runmat-init-mode/research.md` (D23–D29).
- **Origin**: feature `specs/20261104-001324-runmat-init-mode`. Re-check and removals: feature
  `specs/20261115-173718-runmat-testall-optsolver` (T036).

## Workarounds

| Defect | File | Construct | MATLAB behaviour replaced | Removal condition | Reproducer |
|---|---|---|---|---|---|

None at present.

## Removed workarounds

Removed on 2026-11-15 (feature `20261115-173718-runmat-testall-optsolver`, T036), when `recheckRunMat.sh` at RunMat
`dabf48a44` reported them removable:

| Defect | Was in | Replaced by the MATLAB code |
|---|---|---|
| D6 | `initCobraToolbox.m`, `test/testAll.m` (root from `mfilename('fullpath')`) | `which('initCobraToolbox')` root detection in every mode (`which` returns the right `char` path) |
| D24 | the same lines (`char(...)` around `mfilename`) | removed with the D6 lines. `mfilename` still returns a string in RunMat and reports the wrong file inside a function; both are tracked as request REQ-002 of that feature, not as debt here |
| D10 | `initCobraToolbox.m` (`defaultSavePathLocation = ''`), `test/testAll.m` (CI `exit()` skipped) | `fullfile(prefdir(), 'pathdef.m')`; `exit()` |
| D5 | `test/testAll.m` (`eval('PERFORMANCE_REPORT')`) | the direct read inside the `exist` guard |

## Blocking defects without a workaround

None open. Resolved at RunMat `dabf48a44` (reproducers matched the MATLAB output on 2026-11-15, so they were
removed): D26 (`{}` literal), D27 (`nargin` in path functions), D28 (globals read but not assigned), D29 (calls with
fewer arguments than declared), D30 (`obj.method(c{:})`). New RunMat defects found by the harness are routed as
requests (`specs/20261115-173718-runmat-testall-optsolver/requests/README.md`), not listed here, unless a COBRA
workaround is added for them.
