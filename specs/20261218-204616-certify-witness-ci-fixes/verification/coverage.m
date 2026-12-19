function coverage()
% Line coverage of certifyFluxSigns by testCertifyFluxSigns, with the MATLAB profiler; prints
% the executable lines that did not run (feature 20261218-204616-certify-witness-ci-fixes).
global CBTDIR
initWorktree();
target = which('certifyFluxSigns');
profile clear
profile on
currentDir = cd(fullfile(CBTDIR, 'test'));
result = runScriptFile('testCertifyFluxSigns.m');
cd(currentDir);
profile off
fprintf('COVERAGE test status: %s\n', result.status);
info = profile('info');
try
    fileLines = callstats('file_lines', target);   % executable lines, as the profiler sees them
    executable = unique(fileLines(:));
    executable = executable(executable > 0);
catch
    % fallback: lines that are not blank, comments, or bare end/else/function lines
    src = splitlines(fileread(target));
    isCode = ~cellfun(@(t) isempty(t) || startsWith(t, '%') || any(strcmp(t, {'end', 'else', 'otherwise'})) || startsWith(t, 'function '), strtrim(src));
    executable = find(isCode);
end
ran = [];
for i = 1:numel(info.FunctionTable)
    if strcmp(info.FunctionTable(i).FileName, target)
        ran = [ran; info.FunctionTable(i).ExecutedLines(:, 1)]; %#ok<AGROW>
    end
end
missed = setdiff(executable, ran);
fprintf('COVERAGE certifyFluxSigns: %d of %d executable lines ran (%.1f%%)\n', numel(intersect(executable, ran)), numel(executable), 100 * numel(intersect(executable, ran)) / numel(executable));
lines = splitlines(fileread(target));
for k = missed(:)'
    fprintf('COVERAGE missed line %d: %s\n', k, strtrim(lines{k}));
end
end
