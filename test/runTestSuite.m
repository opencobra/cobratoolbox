function [results, resultTable] = runTestSuite(testNames)
% This function runs all tests (i.e. files starting with 'test' in the
% CBTDIR/test/ folder and returns the status.
% It can distinguish between skipped and Failed tests. A test is considered
% to be skipped if it throws a COBRA:RequirementsNotMet error.
%
% INPUTS:
%
%    testNames:     only run tests matching the regexp given in testNames.
%
% OUTPUTS:
%
%    results:       A structure array with one entry per test and the following fields:
%
%                    - `.passed`: true if the test passed otherwise false
%                    - `.skipped`: true if the test was skipped otherwise false
%                    - `.failed`: true if the test failed, or was skipped, otherwise false
%                    - `.status`: a string representing the status of the test ('failed','skipped' or'passed')
%                    - `.fileName`: the fileName of the test
%                    - `.time`: the duration of the test (if passed otherwise NaN)
%                    - `.statusMessage`: Informative string about potential problems
%                    - `.Error`: Error message received from a failed or skipped test
%    resultTable:   A Table with details of the results.
%
% NOTE:
%    Optional result-file hooks (off unless the environment variables are set; used by the RunMat harness in
%    test/runtimeCompatibility/RunMat/ and by MATLAB runs that are compared with it):
%
%    - COBRA_RUNMAT_RESULTS=<file>: append one tab-separated line per finished test to <file>
%      (test, status, seconds, reason; reason is empty for a passed test), and write the test that is
%      starting to <file>.current. A test is identified by its path under test/ without the extension
%      (for example verifiedTests/base/testSolvers/testMapSolverStatus), because some test file names occur
%      in more than one folder.
%    - COBRA_RUNMAT_LIST_ONLY=1 (with COBRA_RUNMAT_RESULTS): write the selected tests to <file>.list, one
%      per line, and return without running any test.
%
% Author:
%    - Thomas Pfau Jan 2018.

global CBTDIR

if ~exist('testNames','var')
    testNames = '.*';
end

% go to the test directory.
testDir = [CBTDIR filesep 'test'];
currentDir = cd(testDir);

% get all names of test files
testFiles = rdir(['verifiedTests' filesep '**' filesep 'test*.m']);
testFileNames = {testFiles.name};
testFileNames = testFileNames(~cellfun(@(x) isempty(regexp(x,testNames,'ONCE')),testFileNames));

% optional result-file hooks (see NOTE above)
resultsFile = getenv('COBRA_RUNMAT_RESULTS');
writeResults = ~isempty(resultsFile);
if writeResults && strcmp(getenv('COBRA_RUNMAT_LIST_ONLY'), '1')
    writeTestList([resultsFile '.list'], testFileNames);
    results = struct('passed', cell(0, 1));
    resultTable = table();
    cd(currentDir);
    return
end

% save the current globals (all tests should have the same environment when
% starting) and path 
environment = getEnvironment();

% save the current warning state
warnstate = warning();

% run the tests and show outputs.
for i = 1:numel(testFileNames)
    % shut down any existing parpool.
    try
        % test if there is a parpool that we should shut down before the next test.
        closeParallelPool();
    catch
        % do nothing
    end

    % reset the globals
    restoreEnvironment(environment)

    % reset the warning state
    warning(warnstate);

    [~,file,ext] = fileparts(testFileNames{i});
    testName = file;
    fprintf('****************************************************\n\n');
    fprintf('Running %s\n\n',testName);
    testId = testIdentifier(testFileNames{i});
    if writeResults
        writeCurrentTest([resultsFile '.current'], testId);
    end
    testStart = tic;
    results(i) = runScriptFile([file ext]);
    if writeResults
        appendResultLine(resultsFile, testId, results(i), toc(testStart));
    end
    fprintf('\n\n%s %s!\n',testName,results(i).status);
    if ~results(i).passed
        if results(i).skipped
            fprintf('Reason:\n%s\n',results(i).statusMessage);
        else
            trace = results(i).Error.getReport();
            tracePerLine = strsplit(trace,'\n');
            % Prefer the first true stack frame for runTestSuite
            idx = find(contains(tracePerLine, 'runTestSuite'), 1, 'first');  % scalar or empty
            if isempty(idx)
                cutoff = numel(tracePerLine);              % keep the whole trace
            else
                cutoff = max(idx - 7, 1);                  % trim a few lines above, never below 1
            end
            trace = strjoin(tracePerLine(1:cutoff), '\n');
            fprintf('Reason:\n%s\n', trace);
        end
    end
    fprintf('\n\n****************************************************\n');
end

% create a table from the fields
resultTable= table({results.fileName}',{results.status}',[results.passed]',[results.skipped]',...
                            [results.failed]',[results.time]',{results.statusMessage}',...
                            'VariableNames',{'TestName','Status','Passed','Skipped','Failed','Time','Details'});

% change back to the original directory.
cd(currentDir)
end


function writeTestList(listFile, testFileNames)
% Write the identifiers (path under test/ without extension) of the selected tests, one per line.
%
% USAGE:
%    writeTestList(listFile, testFileNames)
%
% INPUTS:
%    listFile:        file to write
%    testFileNames:   cell array of test file paths

    fid = fopen(listFile, 'w');
    if fid == -1
        error('COBRA:runTestSuite:resultsFile', 'Could not open %s for writing.', listFile);
    end
    for k = 1:numel(testFileNames)
        fprintf(fid, '%s\n', testIdentifier(testFileNames{k}));
    end
    fclose(fid);
end

function testId = testIdentifier(testFileName)
% Identifier of a test in the result files: its path under test/ without the extension, with '/' separators.
%
% USAGE:
%    testId = testIdentifier(testFileName)
%
% INPUT:
%    testFileName:   path of the test file relative to test/, as listed by rdir
%
% OUTPUT:
%    testId:         for example 'verifiedTests/base/testSolvers/testMapSolverStatus'

    [folder, name] = fileparts(testFileName);
    testId = strrep(fullfile(folder, name), '\', '/');
end

function writeCurrentTest(currentFile, testName)
% Record the name of the test that is starting, so that an external driver can tell which test is running.
%
% USAGE:
%    writeCurrentTest(currentFile, testName)
%
% INPUTS:
%    currentFile:   file to overwrite
%    testName:      name of the test

    fid = fopen(currentFile, 'w');
    if fid == -1
        error('COBRA:runTestSuite:resultsFile', 'Could not open %s for writing.', currentFile);
    end
    fprintf(fid, '%s\n', testName);
    fclose(fid);
end

function appendResultLine(resultsFile, testName, result, seconds)
% Append one tab-separated result line: test, status, seconds, reason.
%
% USAGE:
%    appendResultLine(resultsFile, testName, result, seconds)
%
% INPUTS:
%    resultsFile:   file to append to
%    testName:      name of the test
%    result:        result structure from runScriptFile
%    seconds:       wall time of the test

    reason = '';
    if ~result.passed
        reason = result.statusMessage;
        if ~result.skipped && isa(result.Error, 'MException') && ~isempty(result.Error.identifier)
            reason = [result.Error.identifier ': ' result.Error.message];
        end
        % one line per test: tabs and line breaks in messages become spaces
        reason = regexprep(char(reason), '[\t\r\n]+', ' ');
        if isempty(reason)
            reason = result.status;
        end
    end
    fid = fopen(resultsFile, 'a');
    if fid == -1
        error('COBRA:runTestSuite:resultsFile', 'Could not open %s for appending.', resultsFile);
    end
    fprintf(fid, '%s\t%s\t%.3f\t%s\n', testName, result.status, seconds, reason);
    fclose(fid);
end

function globals = getGlobals()
% Get all values of current globals in a struct.
% USAGE:
%    globals = getGlobals()
%
% OUTPUT:
%
%    globals:   a struct of all global variables

    globals = struct();
    globalvars = who('global');
    for i = 1:numel(globalvars)
        globals.(globalvars{i}) = getGlobalValue(globalvars{i});
    end
end

function resetGlobals(globals)
% Reset all global variables to a value stored in the input struct (all
% variables not present will be deleted.
% USAGE:
%    resetGlobals(globals)
%
% INPUT:
%    globals:   A struct with 1 field per global variable.

    globalvars = who('global');
    globalsToDelete = setdiff(globalvars,fieldnames(globals));

    for i = 1:numel(globalsToDelete)
        clearGlobal(globalsToDelete{i});
    end

    % Note: we cannot clean functions as this would remove profiling information

    % for everything else, check, if it changed
    globalNames = fieldnames(globals);
    for i = 1:numel(globalNames)
        % set the global to the old value.
        setGlobal(globalNames{i},globals.(globalNames{i}));
    end
end


function setGlobal(globalName,globalValue)
% Safely set a global Variable to a specific value.
%
% USAGE:
%    setGlobal(globalName,globalValue)
%
% INPUTS:
%    globalName:    A string representing the name of the global variable
%    globalValue:   The value to set the global variable to

    eval([ globalName '_val = globalValue;']);
    eval(['global ' globalName]);
    eval([globalName ' = ' globalName '_val;']);
end

function clearGlobal(globalName)
% Safely clear a global variable.
%
% USAGE:
%    clearGlobal(globalName)
%
% INPUTS:
%    globalName:    The name of the global variable to clear.

    clearvars('-global',globalName);
end

function value = getGlobalValue(globalName)
% Safely get the Value of a global variable.
%
% USAGE:
%    getGlobalValue(globalName)
%
% INPUTS:
%    globalName:    The name of the global variable to get the value for

    eval(['global ' globalName]);
    eval(['value = ' globalName ';']);
end
