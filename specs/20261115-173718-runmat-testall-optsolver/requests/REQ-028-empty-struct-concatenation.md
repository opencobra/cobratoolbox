# REQ-028: Concatenating an empty struct array with an empty struct array of another size fails

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: matlab-interface-spec (new `vertcat`, `horzcat` and `cat` specifications), then RunMat
- **Written**: 2026-11-16
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through each repository's own process and constitution.

## Observed in RunMat (binary `runmat-0300a4a94`)

```
D = dir('folder/zz*.txt');   % no match: 0x1 struct with 6 fields
is_dir = [D.isdir]';         % 0x0 double
p = D(is_dir);               % RunMat: 0x0 struct
q = D(~is_dir);              % RunMat: 0x1 struct
r = [p; q];                  % RunMat: "vertcat: structure array concatenation dimensions do not agree"
```

## Requested

1. matlab-interface-spec: specifications for `vertcat`, `horzcat` and `cat` (and the `[a; b]`, `[a, b]` syntax), covering
   empty operands of every size (0x0, 0xN, Nx0) mixed with non-empty and with each other, for double, char, logical,
   cell and struct arrays; struct arrays with the same fields in a different order and with different field sets;
   mixed classes (double with char, logical, integer; struct with `[]`); and the size errors and their identifiers.
   Also the size of indexing an N-by-1 or 0-by-1 array with a 0x0 double or logical index (`D([])`, `D(~[])`).
2. RunMat: implement them from the approved specifications.

## Effect on COBRA

`rdir` (used by `runTestSuite` to list the tests, `rdir('verifiedTests/**/test*.m')`) runs the code above for every
folder with no match, so every `**` search fails and `testAll` lists no tests. Reproduced with `rdir('folder/**/*.txt')`
on a small tree.

## Acceptance

The specifications are approved and `[p; q]` above, and `rdir` with a `**` pattern, work in RunMat.
