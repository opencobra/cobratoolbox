# REQ-047: scripts started with run() see wrong variable values

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo only where RunMat finds no approved spec covers it).
Found in the first full-suite probe (`results/runmat-testAll/probe-4f6e-full-j12`); still failing on `runmat-f043ad69f`. Reproducers (RunMat-observed; MATLAB results recorded on the COBRA side only, in `results/20261115-runmat-testall-optsolver/probe/rc/triage/matlab-results.txt`) under `results/20261115-runmat-testall-optsolver/probe/rc/triage/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

- Caller `clear v`; the run script does `load(file)` then reads `v` in a for loop: gets 0 (`misc-run-load-slot`); without the loop it sometimes gets the caller's `dataFile` string.
- The run script's loop variable takes the caller's loop cell; `evalc` in a run script gives "stack underflow" (`c4-fallback-policy/L7`).
- `s.S = 1` with `s` undefined at script level → Undefined variable (`misc-undef-struct`; wider than REQ-034).
COBRA runs every test as a script with `run()`, so these give silent wrong results, not just errors.
