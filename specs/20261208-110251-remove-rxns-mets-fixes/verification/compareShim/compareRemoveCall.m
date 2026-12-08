function [newOut, nOut] = compareRemoveCall(fn, args, nOut, nRequested)
% Runs <fn>_base and <fn>_new on the same inputs, appends one JSON record comparing their outputs
% to the file named by the environment variable REMOVE_COMPARE_LOG, and returns the new outputs
% (feature 20261208-110251-remove-rxns-mets-fixes, plan Design 6, T017).
%
% For the call sites whose 'ctrsRemoveMethod','inclusive' this feature switched to 'exclusive',
% the base call gets 'inclusive' back, so that the record compares the caller's result before and
% after the whole change. The base call's console output is not hidden (Constitution VII-A/B);
% lastwarn is restored after it, so that a test reading lastwarn sees the new call's warnings.
%
% USAGE:
%
%    [newOut, nOut] = compareRemoveCall(fn, args, nOut, nRequested)
%
% INPUTS:
%    fn:       'removeRxns' or 'removeMetabolites'
%    args:     cell array of the call's inputs
%    nOut:     number of outputs of fn
%    nRequested: number of outputs the caller requested (recorded: a difference in an output
%              the caller does not request cannot change its result)
%
% OUTPUTS:
%    newOut:   cell array of the fixed function's outputs
%    nOut:     number of outputs of fn
switched = {'findFluxConsistentSubset', 'findSignedCyclicFluxConsistentSubset', ...
    'findStoichConsistentSubset', 'findThermoConsistentFluxSubset', 'thermoKernel', ...
    'createTissueSpecificModel', 'tutorial_findThermoConsistentFluxSubset', 'tutorial_thermoKernel'};
if strcmp(fn, 'removeRxns')
    outNames = {'modelOut', 'metRemovedList', 'ctrsRemovedList'};
else
    outNames = {'model', 'rxnRemovedList'};
end

% the calling code: the first frame outside the shim
st = dbstack('-completenames');
caller = '';
callerName = '';
for k = 1:numel(st)
    [~, name] = fileparts(st(k).file);
    if ~ismember(name, {'compareRemoveCall', 'removeRxns', 'removeMetabolites'})
        caller = sprintf('%s:%d', relativePath(st(k).file), st(k).line);
        callerName = name;
        break
    end
end

baseArgs = args;
mapped = false;
if strcmp(fn, 'removeRxns') && ismember(callerName, switched)
    for k = 3:numel(baseArgs) - 1
        if ischar(baseArgs{k}) && strcmp(baseArgs{k}, 'ctrsRemoveMethod') && ...
                ischar(baseArgs{k + 1}) && strcmp(baseArgs{k + 1}, 'exclusive')
            baseArgs{k + 1} = 'inclusive';
            mapped = true;
        end
    end
end

[warnMsg, warnId] = lastwarn();
baseOut = cell(1, nOut);
baseError = '';
try
    [baseOut{:}] = feval([fn '_base'], baseArgs{:});
catch ME
    baseError = sprintf('%s (%s)', ME.message, stackText(ME));
end
lastwarn(warnMsg, warnId);

newOut = cell(1, nOut);
newError = '';
try
    [newOut{:}] = feval([fn '_new'], args{:});
catch ME
    newError = sprintf('%s (%s)', ME.message, stackText(ME));
    writeCallRecord(fn, caller, mapped, args, nRequested, false, {'error'}, false, baseError, newError, [], []);
    rethrow(ME);
end

differs = {};
listOnly = false;
if isempty(baseError)
    mb = baseOut{1};
    mn = newOut{1};
    if isstruct(mb) && isstruct(mn)
        fields = union(fieldnames(mb), fieldnames(mn));
        for f = 1:numel(fields)
            if ~isfield(mb, fields{f}) || ~isfield(mn, fields{f}) || ...
                    ~isequaln(mb.(fields{f}), mn.(fields{f}))
                differs{end + 1} = [outNames{1} '.' fields{f}]; %#ok<AGROW>
            end
        end
    elseif ~isequaln(mb, mn)
        differs{end + 1} = outNames{1};
    end
    listOnly = true;
    for k = 2:nOut
        if ~isequaln(baseOut{k}, newOut{k})
            differs{end + 1} = outNames{k}; %#ok<AGROW>
            % an empty list whose form changed: {''} or [] became cell(0,1)
            formOnly = iscell(newOut{k}) && isempty(newOut{k}) && ...
                (isequal(baseOut{k}, {''}) || (isnumeric(baseOut{k}) && isempty(baseOut{k})));
            listOnly = listOnly && formOnly;
        end
    end
    listOnly = listOnly && ~isempty(differs) && all(~startsWith(differs, [outNames{1} '.']));
end
nCtrs = [NaN NaN];
if isempty(baseError) && isstruct(baseOut{1}) && isfield(baseOut{1}, 'C')
    nCtrs(1) = size(baseOut{1}.C, 1);
end
if isstruct(newOut{1}) && isfield(newOut{1}, 'C')
    nCtrs(2) = size(newOut{1}.C, 1);
end
writeCallRecord(fn, caller, mapped, args, nRequested, isempty(baseError) && isempty(differs), differs, ...
    listOnly, baseError, newError, nCtrs(1), nCtrs(2));
end

function writeCallRecord(fn, caller, mapped, args, nRequested, same, differs, listOnly, baseError, newError, nCtrsBase, nCtrsNew)
logFile = getenv('REMOVE_COMPARE_LOG');
if isempty(logFile)
    return
end
rec = struct();
rec.test = getenv('REMOVE_COMPARE_TEST');
rec.fn = fn;
rec.caller = caller;
rec.mapped = mapped;
rec.nargout = nRequested;
rec.same = same;
rec.differs = differs;
rec.listOnly = listOnly;
rec.baseError = baseError;
rec.newError = newError;
model = args{1};
rec.nRxns = NaN;
rec.hasC = false;
if isstruct(model)
    if isfield(model, 'S')
        rec.nRxns = size(model.S, 2);
    end
    rec.hasC = isfield(model, 'C');
end
rec.ctrsMethod = 'default';
for k = 3:numel(args) - 1
    if ischar(args{k}) && strcmp(args{k}, 'ctrsRemoveMethod')
        rec.ctrsMethod = args{k + 1};
    end
end
rec.nCtrsBase = nCtrsBase;
rec.nCtrsNew = nCtrsNew;
fid = fopen(logFile, 'a');
fprintf(fid, '%s\n', jsonencode(rec));
fclose(fid);
end

function p = relativePath(p)
global CBTDIR
if ~isempty(CBTDIR) && startsWith(p, CBTDIR)
    p = p(numel(CBTDIR) + 2:end);
end
end

function txt = stackText(ME)
txt = '';
for s = 1:min(3, numel(ME.stack))
    [~, name] = fileparts(ME.stack(s).file);
    txt = [txt sprintf('%s:%d ', name, ME.stack(s).line)]; %#ok<AGROW>
end
txt = strtrim(txt);
end
