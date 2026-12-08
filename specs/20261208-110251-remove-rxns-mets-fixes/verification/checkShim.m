function checkShim(shimDir, logFile, callerDir)
% Self-check of the comparison shim (feature 20261208-110251-remove-rxns-mets-fixes, T018): on the
% examples of the spec, a call through the shim returns the fixed outputs and is recorded with the
% expected classification; a call from a switched call site compares the base with 'inclusive'.
%
% USAGE:
%
%    checkShim(shimDir, logFile, callerDir)
%
% INPUTS:
%    shimDir:     folder written by makeShim.sh
%    logFile:     JSON-lines file for the records (overwritten)
%    callerDir:   empty folder outside the repository, for a temporary caller named like a
%                 switched call site
if exist(logFile, 'file') == 2
    delete(logFile);
end
setenv('REMOVE_COMPARE_LOG', logFile);
setenv('REMOVE_COMPARE_TEST', 'checkShim');
addpath(shimDir, '-begin');
assert(strcmp(which('removeRxns'), fullfile(shimDir, 'removeRxns.m')));

m = struct();
m.S = sparse([-1 0 0 0; 1 -1 0 0; 0 1 -1 0; 0 0 1 -1]);
m.mets = {'A'; 'B'; 'C'; 'D'};
m.rxns = {'R1'; 'R2'; 'R3'; 'R4'};
m.lb = zeros(4, 1);
m.ub = 10 * ones(4, 1);
m.c = [0; 0; 0; 1];
m.b = zeros(4, 1);
m.csense = repmat('E', 4, 1);
m4C = m;
m4C.C = sparse([1 1 0 0; 0 0 1 1; 1 0 0 0; 0 0 0 0]);
m4C.d = [5; 6; 7; 0];
m4C.dsense = ['L'; 'L'; 'L'; 'L'];
m4C.ctrs = {'mixed12'; 'mixed34'; 'only1'; 'empty'};

% 1: the default on the constraint model: fixed outputs returned, recorded as different
[o, ~, cr] = removeRxns(m4C, {'R1'});
assert(isequal(o.ctrs, {'mixed12'; 'mixed34'}) && isequal(cr, {'only1'; 'empty'}));
% 2: a model without C, one output: only the (unrequested) list form differs
o = removeRxns(m, {'R1'}); %#ok<NASGU>
% 3: metFlag false, two outputs: list form only
[~, mr] = removeRxns(m, {'R1'}, 'metFlag', false);
assert(isequal(mr, cell(0, 1)));
% 4: removeMetabolites with removeRxnFlag false
[~, rl] = removeMetabolites(m, {'B'}, false);
assert(isequal(rl, cell(0, 1)));
% 5: a switched call site: base 'inclusive' vs new 'exclusive' must be the same
fid = fopen(fullfile(callerDir, 'tutorial_thermoKernel.m'), 'w');
fprintf(fid, ['function [o, cr] = tutorial_thermoKernel(model)\n' ...
    '[o, ~, cr] = removeRxns(model, {''R1''}, ''ctrsRemoveMethod'', ''exclusive'');\nend\n']);
fclose(fid);
addpath(callerDir, '-begin');
[~, cr] = tutorial_thermoKernel(m4C);
assert(isequal(cr, {'only1'; 'empty'}));
rmpath(callerDir);
% 6: an error of the fixed code is rethrown (and recorded)
try
    removeRxns(m4C, {'R1'}, 'ctrsRemoveMethod', 'noSuchMethod');
    error('no error');
catch ME
    assert(strcmp(ME.identifier, 'COBRA:removeRxns:ctrsRemoveMethod'));
end
% 7: the base's warning does not leak into lastwarn when the new call gives none
lastwarn('');
removeRxns(m, {'R4'});
assert(isempty(lastwarn()));

lines = strsplit(strtrim(fileread(logFile)), newline);
recs = cellfun(@jsondecode, lines);
for k = 1:numel(recs)
    if isempty(recs(k).differs)
        recs(k).differs = {};
    end
end
assert(numel(recs) == 7);
fprintf('CHECK %d records\n', numel(recs));
for k = 1:numel(recs)
    r = recs(k);
    fprintf('CHECK %d: caller=%s mapped=%d nargout=%d same=%d listOnly=%d differs=%s baseError=%s newError=%s\n', ...
        k, r.caller, r.mapped, r.nargout, r.same, r.listOnly, strjoin(cellstr(r.differs), ','), ...
        r.baseError, r.newError);
end
assert(~recs(1).same && ~recs(1).listOnly && any(strcmp(recs(1).differs, 'modelOut.C')));
assert(~recs(2).same && recs(2).listOnly && recs(2).nargout == 1);
assert(~recs(3).same && recs(3).listOnly);
assert(~recs(4).same && recs(4).listOnly);
assert(recs(5).mapped && recs(5).same);
assert(~isempty(recs(6).newError));
fprintf('CHECK passed\n');
end
