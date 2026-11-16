function runTestAllOverlay(tree)
% runTestAllOverlay  Fast-mode test suite of the clone at TREE, OVERLAID on the main clone that startup.m initialises:
% TREE's src/ and test/ are put first on the path, so its code and tests run, while the git submodules (external/,
% binary/, papers/) come from the main clone, where they are initialised. A worktree's own submodules are not
% initialised, so runTestAll(tree) there fails ~170 tests for missing externals (LUSOL among them).
addpath(genpath(fullfile(tree, 'src')), '-begin');
addpath(genpath(fullfile(tree, 'test')), '-begin');
fprintf('runTestAllOverlay: tree %s; runTestSuite %s; greedyExtremeRayBasis %s; lusol_obj %s\n', tree, ...
    which('runTestSuite'), which('greedyExtremeRayBasis'), which('lusol_obj'));
cd(fullfile(tree, 'test'));
fprintf(' > Test execution mode: %s\n', getCobraTestMode());
[~, resultTable] = runTestSuite();
fprintf('\n > %d tests failed. %d tests were skipped due to missing requirements. %d passed.\n', ...
    sum(resultTable.Failed), sum(resultTable.Skipped), sum(resultTable.Passed));
[~, name] = fileparts(tree);
writetable(resultTable(:, {'TestName', 'Passed', 'Failed', 'Skipped', 'Time'}), ...
    fullfile(fileparts(mfilename('fullpath')), ['testAllOverlay-' name '.csv']));
end
