function runCompareSuite(listFile, outFile, callsFile, shimDir)
% Runs a list of test files as runTestSuite does (restoreEnvironment, runScriptFile), with the
% comparison shim of makeShim.sh first on the path, and appends one JSON record per test to
% outFile: a "start" record before the test and an "end" record with the status after it. Every
% call of removeRxns/removeMetabolites made by a test is recorded by the shim in callsFile
% (feature 20261208-110251-remove-rxns-mets-fixes, plan Design 7, T019; adapted from runSuite.m
% of feature 20261130-122828-duplicate-rxn-ids). The end record says whether the shim was still
% first on the path after the test (shimOnPath). The console
% shows "SUITE-START <test>" and "SUITE-END <test>" around each test, so that the session log can
% be split per test to find the warnings each test produced. A test with a start record but no
% end record (its session was killed: time-out or memory) is recorded as "killed" and not rerun.
%
% USAGE:
%
%    runCompareSuite(listFile, outFile, callsFile, shimDir)
%
% INPUTS:
%    listFile:       text file, one test path (relative to the toolbox root) per line
%    outFile:        JSON-lines file of records (appended)
%
%    callsFile:      JSON-lines file of call records (appended by the shim)
%    shimDir:        folder written by makeShim.sh, put first on the path for every test
%
global CBTDIR
tests = strtrim(strsplit(fileread(listFile), newline));
tests = tests(~cellfun(@isempty, tests));
started = {};
ended = {};
if exist(outFile, 'file') == 2
    lines = strsplit(fileread(outFile), newline);
    for k = 1:numel(lines)
        if isempty(strtrim(lines{k}))
            continue
        end
        rec = jsondecode(lines{k});
        if strcmp(rec.event, 'start')
            started{end + 1} = rec.test; %#ok<AGROW>
        else
            ended{end + 1} = rec.test; %#ok<AGROW>
        end
    end
end
% a test that started in an earlier session and never ended killed that session
for k = 1:numel(started)
    if ~ismember(started{k}, ended)
        writeRecord(outFile, struct('event', 'end', 'test', started{k}, 'status', 'killed', ...
            'seconds', NaN, 'message', 'session ended during the test (time-out or memory)', 'where', ''));
        ended{end + 1} = started{k}; %#ok<AGROW>
    end
end
setenv('REMOVE_COMPARE_LOG', callsFile);
addpath(shimDir, '-begin');
environment = getEnvironment();
warnstate = warning();
for k = 1:numel(tests)
    if ismember(tests{k}, ended)
        continue
    end
    try
        closeParallelPool();
    catch ME
        fprintf('closeParallelPool: %s (%s:%d)\n', ME.message, ME.stack(1).name, ME.stack(1).line);
    end
    restoreEnvironment(environment);
    warning(warnstate);
    addpath(shimDir, '-begin');
    setenv('REMOVE_COMPARE_TEST', tests{k});
    cd(CBTDIR);
    writeRecord(outFile, struct('event', 'start', 'test', tests{k}));
    fprintf('SUITE-START %s\n', tests{k});
    result = runScriptFile(fullfile(CBTDIR, tests{k}));
    fprintf('\nSUITE-END %s\n', tests{k});
    where = '';
    if ~result.passed && ~isempty(result.Error.stack)
        where = sprintf('%s:%d', result.Error.stack(1).name, result.Error.stack(1).line);
    end
    shimOnPath = strcmp(which('removeRxns'), fullfile(shimDir, 'removeRxns.m'));
    writeRecord(outFile, struct('event', 'end', 'test', tests{k}, 'status', result.status, ...
        'seconds', result.time, 'message', result.statusMessage, 'where', where, ...
        'shimOnPath', shimOnPath));
    close all force
    cd(CBTDIR);
end
end

function writeRecord(outFile, rec)
fid = fopen(outFile, 'a');
fprintf(fid, '%s\n', jsonencode(rec));
fclose(fid);
end
