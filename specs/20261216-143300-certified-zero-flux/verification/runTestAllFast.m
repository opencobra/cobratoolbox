% Full testAll in fast mode (research R10), non-interactive. Run with matlab -batch from any folder;
% the user's startup.m initialises this clone and sets gurobi for all types, mosek for CLP.
% Usage: set environment variable CZF_TAG to 'before' or 'after'.
tag = getenv('CZF_TAG');
outDir = fullfile(fileparts(which('initCobraToolbox')), 'specs', '20261216-143300-certified-zero-flux', 'verification');
global CBT_TEST_MODE
CBT_TEST_MODE = 'fast';
setenv('COBRA_CI', '');
setenv('COBRA_RUNMAT_RESULTS', fullfile(outDir, ['testall-' tag '-lines.tsv']));
global CBT_LP_SOLVER CBT_QP_SOLVER CBT_MILP_SOLVER CBT_CLP_SOLVER
fprintf('MATLAB %s; LP %s, QP %s, MILP %s, CLP %s\n', version, CBT_LP_SOLVER, CBT_QP_SOLVER, CBT_MILP_SOLVER, CBT_CLP_SOLVER);
cd(fullfile(fileparts(which('initCobraToolbox')), 'test'));
t0 = tic;
[results, resultTable] = runTestSuite();
fprintf('total %.1f s\n', toc(t0));
save(fullfile(outDir, ['testall-' tag '.mat']), 'resultTable');
fid = fopen(fullfile(outDir, ['testall-' tag '.txt']), 'w');
fprintf(fid, 'MATLAB %s; LP %s, QP %s, MILP %s, CLP %s; fast mode; total %.1f s\n', version, CBT_LP_SOLVER, CBT_QP_SOLVER, CBT_MILP_SOLVER, CBT_CLP_SOLVER, toc(t0));
for i = 1:numel(results)
    fprintf(fid, '%s\t%s\t%.1f\n', results(i).fileName, results(i).status, results(i).time);
end
fprintf(fid, 'passed %d, failed %d, skipped %d\n', sum([results.passed]), sum([results.failed] & ~[results.skipped]), sum([results.skipped]));
fclose(fid);
