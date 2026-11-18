# REQ-076: smaller builtin gaps from layer 3

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (MATLAB R2026a results kept on the COBRA side in each probe's `repro/matlab-results.txt`).

## Observed

(a) `strfind(text, {pat})` with a 1x1 cell pattern returns a cell (MATLAB double): initFBAFields.m:61, readCbModel (`results/20261115-runmat-testall-optsolver/probe/rc/layer3/io-solvers/repro/L3B-strfind/c1`); (b) `graph(EdgeTable, NodeTable)` / `graph(EdgeTable)` rejected (`results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-graph-table`; testCreateBIGraph, 21 src lines); (c) `writetable(...,'FileType','text')` rejected (49 of 134 writetable calls; `results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-writetable-filetype`); (d) `load` of MAT files holding table/digraph objects: "unsupported MATLAB class" (6 tests); (e) `which('Name')` has no case-insensitive fallback, and `fileparts` rejects the 0x0 char `which` returns for a missing name (`results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-which-case`, `results/20261115-runmat-testall-optsolver/probe/rc/layer3/io-solvers/repro/L3B-fileparts/c4`); (f) `cat(dim, A)` with one input, incl. `cat(2, s.f)` over a 0/1-element struct (`results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-cat-one-arg`); (g) `isinteger` missing (testInspectMosekProb); (h) `ver('MATLAB')` returns a cell (MATLAB struct; testListBiGGModels); (i) `sum([])`/`prod([])` on 0x0 return [] (MATLAB 0 and 1; splitRow.m:44, silent; `results/20261115-runmat-testall-optsolver/probe/rc/layer3/io-solvers/repro/L3B-sumempty/c1`); (j) `regexprep` with a dangling `*` rejected (MATLAB treats it literally; editChemicalFormula.m:29).

## COBRA trigger

see each item

Impact: about 20 tests.
