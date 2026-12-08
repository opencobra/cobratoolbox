# REQ-029: struct array built by indexed assignment

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17).
To: matlab-interface-spec (specification, if `subsasgn` 0.3.0 does not cover it), then RunMat.

## Where COBRA stops

`test/runTestSuite.m:98` builds the result array one test at a time:

    results(i) = runScriptFile([file ext]);   % results undefined before i = 1; runScriptFile returns a 1x1 struct

Under RunMat (`runmat-4f6e0cb53`) the first test runs and then this line raises
`RunMat:SliceNonTensor: Slicing assignment only supported on tensors or string arrays`. The error escapes the test
loop, so no test result can be recorded. This is the first stop after start-up and test listing.

## Minimal reproducer (RunMat-observed only)

    function out = req029f()
    for i = 1:2
        results(i) = makeOne(i);
    end
    out = results;
    end
    function s = makeOne(k)
    s = struct('status', 'passed', 'k', k);
    end

RunMat: `RunMat:SliceNonTensor: Slicing assignment only supported on tensors or string arrays`.

    s = struct('a', 1);
    t(2) = s;

RunMat: `RunMat:InvalidSliceAssignmentRhs: slice assign: unsupported RHS type Struct(...)`.

## Behaviour to specify (observe in MATLAB)

- `x(i) = s` with `x` undefined and `s` a 1x1 struct: class, size, field order of the result.
- `x(k) = s` growing an existing struct array beyond its end: the fill elements (fields `[]`?).
- `x(i) = s` where `s` has different fields from `x`, or fields in a different order (error identifier; order).
- `x(i) = s` where `x` is an existing double (empty and non-empty): error or conversion.
- Linear vs. 2-D indices (`x(1,3) = s`), and deletion `x(2) = []` on a struct array.
