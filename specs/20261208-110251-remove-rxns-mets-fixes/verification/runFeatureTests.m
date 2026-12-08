function runFeatureTests(tests, baselineFolder)
% Runs each test with runScriptFile and prints one RESULT line per test: its status, and for a
% failure the message and the first stack frames. With baselineFolder, the functions in that
% folder (the base commit's versions, extract_baseline.sh) are first on the path
% (feature 20261208-110251-remove-rxns-mets-fixes, T002).
%
% USAGE:
%
%    runFeatureTests(tests, baselineFolder)
%
% INPUTS:
%    tests:            cell array of test file paths
%
% OPTIONAL INPUT:
%    baselineFolder:   folder put first on the path; omitted or empty for the current code
if exist('baselineFolder', 'var') && ~isempty(baselineFolder)
    addpath(baselineFolder, '-begin');
    fprintf('RESULT baseline first on the path: %s\n', strrep(which('removeRxns'), baselineFolder, '<baseline>'));
end
for k = 1:numel(tests)
    t0 = tic;
    result = runScriptFile(tests{k});
    fprintf('RESULT %s: status %s (%.0f s)\n', tests{k}, result.status, toc(t0));
    if ~result.passed
        e = result.Error;
        fprintf('RESULT   message: %s\n', e.message);
        for s = 1:min(3, numel(e.stack))
            [~, name] = fileparts(e.stack(s).file);
            fprintf('RESULT   at %s line %d\n', name, e.stack(s).line);
        end
    end
end
end
