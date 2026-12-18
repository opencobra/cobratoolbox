function runTestsByName(names)
% Runs each test by name as test/runTestSuite_Actions.m does in CI (from CBTDIR/test, with
% runScriptFile), and prints one RESULT line per test, with the message and the stack of a
% failure (feature 20261218-204616-certify-witness-ci-fixes).
global CBTDIR
initWorktree();
for i = 1:numel(names)
    currentDir = cd(fullfile(CBTDIR, 'test'));
    resolved = which(names{i});
    result = runScriptFile([names{i} '.m']);
    cd(currentDir);
    changeCobraSolver('gurobi', 'all', 0);
    fprintf('RESULT %s: %s (ran %s)\n', names{i}, result.status, strrep(resolved, [CBTDIR filesep], ''));
    if ~result.passed
        fprintf('RESULT   message: %s\n', result.statusMessage);
        if isfield(result, 'Error') && isa(result.Error, 'MException')
            for k = 1:numel(result.Error.stack)
                fprintf('RESULT   at %s:%d\n', strrep(result.Error.stack(k).file, [CBTDIR filesep], ''), result.Error.stack(k).line);
            end
        end
    end
end
end
