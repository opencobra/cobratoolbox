# REQ-024: datetime('now', ...) is not supported

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: matlab-interface-spec (new `datetime` specification, at least the forms below), then RunMat
- **Written**: 2026-11-16
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through each repository's own process and constitution.

## Observed in RunMat (consolidated build `feature/consolidated-cobra-repairs`, release, system HDF5)

```
d = datetime('now', 'TimeZone', 'local', 'Format', 'yyyy-MM-dd''T''HH:mm:ssXXX');
% RunMat:datetime:InvalidInput "datetime: year: unsupported input type CharArray(...); expected numeric or logical values"
s = char(d);
```

Related: `datestr(now, 'HH:MM:SS')` prints the letters `SS` instead of the seconds.

## Requested

1. matlab-interface-spec: a `datetime` specification covering at least `datetime('now')`, the `'TimeZone'` and
   `'Format'` name-value arguments (including `'local'`, quoted literals and the `XXX` offset pattern), and `char` /
   `string` of the result; and a check of `datestr` format letters (`SS` seconds).
2. RunMat: implement them from the approved specifications.

## Effect on COBRA

`initCobraToolbox` ends (agent and RunMat modes) by printing a summary line with
`char(datetime('now', 'TimeZone', 'local', 'Format', ...))` (`initCobraToolbox.m:890-891`). This is the last
start-up stop found by probing past REQ-005, REQ-019, REQ-022 and REQ-023.

## Acceptance

The specification is approved and the statement above returns the current local time in that format.
