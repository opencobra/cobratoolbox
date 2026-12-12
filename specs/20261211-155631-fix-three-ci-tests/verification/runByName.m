function runByName(names)
% Runs each test by file name, as test/runTestSuite_Actions.m does in CI: from CBTDIR/test,
% runScriptFile([name '.m']), so the first file of that name on the MATLAB path runs. Prints one
% RESULT line per test, and the first line of the message on failure or skip
% (feature 20261211-155631-fix-three-ci-tests).
global CBTDIR
for i = 1:numel(names)
    currentDir = cd(fullfile(CBTDIR, 'test'));
    resolved = which(names{i});
    result = runScriptFile([names{i} '.m']);
    cd(currentDir);
    fprintf('RESULT %s: %s (ran %s)\n', names{i}, result.status, strrep(resolved, [CBTDIR filesep], ''));
    if ~result.passed
        message = '';
        if isfield(result, 'Error') && ~isempty(result.Error)
            message = result.Error.message;
        elseif isfield(result, 'statusMessage')
            message = result.statusMessage;
        end
        message = strsplit(message, newline);
        fprintf('RESULT   message: %s\n', message{1});
    end
end
end
