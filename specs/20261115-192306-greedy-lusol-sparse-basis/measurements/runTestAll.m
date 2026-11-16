function runTestAll(tree)
% runTestAll  Run the fast-mode test suite of the COBRA Toolbox clone at TREE in a fresh matlab -batch process.
% startup.m initialises the main clone; take it off the path and clear the init guard first (quickstart of
% feature 20261107-133937). Usage: matlab -batch "addpath('<this folder>'); runTestAll('<tree>')"
main = '/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox';
p = strsplit(path, pathsep);
drop = p(startsWith(p, [main filesep]) | strcmp(p, main));
if ~isempty(drop), rmpath(drop{:}); end
clearvars -global CBT_INITIALIZED
cd(tree);
initCobraToolbox(false, 'agent');
fprintf('runTestAll: tree %s, initCobraToolbox at %s\n', tree, which('initCobraToolbox'));
cd(fullfile(tree, 'test'));
% testAll asks for confirmation through input(), which matlab -batch cannot answer, and COBRA_CI=1 would force
% full mode and reset the path (dropping gurobi); so call what testAll calls for a local run.
fprintf(' > Test execution mode: %s\n', getCobraTestMode());
[~, resultTable] = runTestSuite();
fprintf('\n > %d tests failed. %d tests were skipped due to missing requirements. %d passed.\n', ...
    sum(resultTable.Failed), sum(resultTable.Skipped), sum(resultTable.Passed));
[~, name] = fileparts(tree);
writetable(resultTable(:, {'TestName', 'Passed', 'Failed', 'Skipped', 'Time'}), ...
    fullfile(fileparts(mfilename('fullpath')), ['testAll-' name '.csv']));
end
