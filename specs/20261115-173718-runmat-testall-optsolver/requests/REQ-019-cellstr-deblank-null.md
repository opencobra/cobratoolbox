# REQ-019: cellstr and deblank keep trailing null characters

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: matlab-interface-spec (new `cellstr` and `deblank` specifications), then RunMat
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through each repository's own process and constitution.

## Observed in RunMat (consolidated build `feature/consolidated-cobra-repairs`, release, system HDF5)

```
x = '';
x(1, 1:5) = 'zeros';
x(2, 1:2) = 'ab';              % row 2 is padded with char code 0 (as the subsasgn specification says)
c = cellstr(x);
double(c{2})                   % RunMat: [97 98 0 0 0], length 5
numel(deblank(['ab' char(0) char(0)]))   % RunMat: 4
```

## Requested

1. matlab-interface-spec: specifications for `cellstr` (char matrix rows to a cell of char rows, what is removed
   from the end of each row, cell and string inputs) and `deblank` (which trailing characters are removed, for char,
   cell and string inputs), through the repository's observation and provenance process. `strtrim` may belong in the
   same batch.
2. RunMat: implement them from the approved specifications.

## Effect on COBRA

`initCobraToolbox` reads its field-definition table with `descFileRead`, which grows a char matrix row by row (rows
padded with char code 0) and then converts each column with `cellstr`. The kept null characters reach
`eval(eval(...))` in `getDefinedFieldProperties.m:181`, which fails with `RunMat:DynamicWorkspaceParse` ("Invalid
token"). With the `strsplit` repair (REQ-005) this is the next stop of the start-up.

## Acceptance

The specifications are approved and RunMat follows them for the calls above.
