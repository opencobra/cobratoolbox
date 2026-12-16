function results = runByName(names, logFile)
% Runs each test script by name from its folder, as CI does (one script, its own workspace), and
% records pass/fail and wall time. Output of the tests is NOT captured or suppressed (VII-A/B).
% Errors are recorded with ME.message and the top stack frame (VII-C).
%
% USAGE: results = runByName({'testA', 'testB'}, 'path/to/log.txt')
testDir = fullfile(fileparts(which('initCobraToolbox')), 'test', 'verifiedTests', 'analysis', 'testTopology');
results = struct('name', names(:), 'passed', false, 'seconds', NaN, 'message', '');
for k = 1:numel(names)
    results(k) = runOne(testDir, names{k});
end
lines = arrayfun(@(r) sprintf('%s: %s, %.1f s%s', r.name, passText(r.passed), r.seconds, r.message), ...
    results, 'UniformOutput', false);
header = sprintf('MATLAB %s, LP solver %s, %s', version('-release'), ...
    CobraSolverState.getSolver('LP'), char(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyy-MM-dd HH:mm:ss ''UTC''')));
text = strjoin([{header}; lines(:)], newline);
fprintf('%s\n', text);
if exist('logFile', 'var') && ~isempty(logFile)
    fid = fopen(logFile, 'w');
    fprintf(fid, '%s\n', text);
    fclose(fid);
end
end

function r = runOne(testDir, name)
r = struct('name', name, 'passed', false, 'seconds', NaN, 'message', '');
oldDir = cd(testDir);
cleanup = onCleanup(@() cd(oldDir));
t = tic;
try
    run([name '.m']);
    r.passed = true;
catch ME
    r.message = sprintf(' -- %s (%s:%d)', ME.message, ME.stack(1).name, ME.stack(1).line);
end
r.seconds = toc(t);
end

function s = passText(passed)
if passed
    s = 'passed';
else
    s = 'FAILED';
end
end
