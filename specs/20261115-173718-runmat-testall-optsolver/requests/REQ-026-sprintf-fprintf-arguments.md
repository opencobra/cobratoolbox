# REQ-026: sprintf and fprintf raise an error when arguments run out or are empty

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: matlab-interface-spec (new `sprintf` / `fprintf` specifications), then RunMat
- **Written**: 2026-11-16
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through each repository's own process and constitution.

## Observed in RunMat (binary `runmat-4a3528dd1`, branch `feature/consolidated-cobra-repairs`)

```
s = sprintf('a=%d b=%g', 1);   % RunMat: RunMat:sprintf:Error
s = sprintf('a=%d', []);       % RunMat: RunMat:sprintf:Error
fprintf('x=%d\n', []);         % same family (RunMat:fprintf:InvalidFormat seen in COBRA runs)
```

## Requested

1. matlab-interface-spec: specifications for `sprintf` and `fprintf` (format specifiers and flags COBRA uses: `%d %i %f %g %e %s %c %%`, width/precision, `\n \t`), in particular: fewer arguments than specifiers, empty arguments, more arguments than specifiers (format reuse), matrix and cell arguments, char arguments to numeric specifiers, non-integer values with `%d`, and the file identifier forms of `fprintf` (1, 2, a file).
2. RunMat: implement them from the approved specifications.

## Effect on COBRA

Toolbox functions print values that may be empty (for example a solver result field when the solve failed), and
COBRA's own solver validation and reporting paths do this; under RunMat they stop with an error, so even the
pure-MATLAB-language solver `pdco` fails `changeCobraSolver`'s validation and no LP or QP solver is available.

## Acceptance

The specifications are approved and RunMat follows them for the calls above (`'a=1 b='`, `'a='` as observed in
MATLAB, if the specification confirms).
