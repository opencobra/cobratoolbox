function runFeatureTests(baselineDir)
% Runs the five tests of feature 20261130-122828-duplicate-rxn-ids and prints one line per test.
% With baselineDir (the develop versions of the five functions, from extract_baseline.sh) first
% on the path, the same tests show which assertions fail on develop (test first).
%
% USAGE:
%
%    runFeatureTests(baselineDir)
%
% OPTIONAL INPUT:
%    baselineDir:    folder with the develop versions; omitted or empty for the changed code
%
tests = {'testFindRxnIDs', 'testChangeRxnBounds', 'testRemoveRxns', 'testVerifyModel', 'testBatchAddition'};
label = 'changed';
if exist('baselineDir', 'var') && ~isempty(baselineDir)
    addpath(baselineDir);
    label = 'develop';
end
for k = 1:numel(tests)
    result = runScriptFile(which(tests{k}));
    where = '';
    if ~result.passed && ~isempty(result.Error.stack)
        st = result.Error.stack(1);
        where = sprintf(' (%s:%d)', st.name, st.line);
    end
    fprintf('FEATURETEST %s %s %s: %s%s\n', label, tests{k}, result.status, ...
        strrep(result.statusMessage, newline, ' '), where);
end
if exist('baselineDir', 'var') && ~isempty(baselineDir)
    rmpath(baselineDir);
end
end
