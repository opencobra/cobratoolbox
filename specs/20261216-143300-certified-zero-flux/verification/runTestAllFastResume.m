% Resume a fast-mode testAll after an interrupted run: runs only the tests listed in
% testall-<tag>-remaining.txt (test paths under test/ without .m), appending to testall-<tag>-lines.tsv.
% Usage: set environment variable CZF_TAG; run with matlab -batch as runTestAllFast.m.
tag = getenv('CZF_TAG');
outDir = fullfile(fileparts(which('initCobraToolbox')), 'specs', '20261216-143300-certified-zero-flux', 'verification');
remaining = strtrim(strsplit(strtrim(fileread(fullfile(outDir, ['testall-' tag '-remaining.txt']))), newline));
testNames = ['^(' strjoin(regexptranslate('escape', remaining), '|') ')\.m$'];
global CBT_TEST_MODE
CBT_TEST_MODE = 'fast';
setenv('COBRA_CI', '');
setenv('COBRA_RUNMAT_RESULTS', fullfile(outDir, ['testall-' tag '-lines.tsv']));
global CBT_LP_SOLVER CBT_QP_SOLVER CBT_MILP_SOLVER CBT_CLP_SOLVER
fprintf('MATLAB %s; LP %s, QP %s, MILP %s, CLP %s; resuming %d tests\n', version, CBT_LP_SOLVER, ...
    CBT_QP_SOLVER, CBT_MILP_SOLVER, CBT_CLP_SOLVER, numel(remaining));
cd(fullfile(fileparts(which('initCobraToolbox')), 'test'));
t0 = tic;
runTestSuite(testNames);
fprintf('total %.1f s\n', toc(t0));
