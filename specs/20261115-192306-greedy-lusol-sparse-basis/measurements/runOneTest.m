function runOneTest(tree, testName)
% runOneTest  Run one test file of the clone at TREE in a fresh matlab -batch process, with that clone's src
% first on the path (startup.m initialises the main clone). Prints PASSED or the full error report.
addpath(genpath(fullfile(tree, 'src')), '-begin');
addpath(genpath(fullfile(tree, 'test', 'verifiedTests')), '-begin');
changeCobraSolver('gurobi', 'LP', 0);
fprintf('runOneTest: %s from %s\n', testName, which(testName));
fprintf('greedyExtremeRayBasis from %s\n', which('greedyExtremeRayBasis'));
try
    t = tic;
    run(which(testName));
    fprintf('TEST %s PASSED in %.1f s\n', testName, toc(t));
catch ME
    fprintf('TEST %s FAILED\n%s\n', testName, getReport(ME, 'extended', 'hyperlinks', 'off'));
    exit(1);
end
end
