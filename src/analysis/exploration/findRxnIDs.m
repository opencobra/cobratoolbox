function [rxnID, listIndex] = findRxnIDs(model, rxnList)
% Finds reaction indices in a model
%
% USAGE:
%
%    [rxnID, listIndex] = findRxnIDs(model, rxnList)
%
% INPUTS:
%    model:      COBRA model structure with field:
%
%                  * .rxns - `n x 1` reaction identifiers
%
%    rxnList:    cell array of reaction abbreviations
%
% OUTPUTS:
%    rxnID:      indices for reactions corresponding to rxnList, 0 for an
%                abbreviation that is not in the model. When an abbreviation
%                occurs more than once in `model.rxns`, all its positions are
%                returned (in ascending order, in the place of that
%                abbreviation), so `rxnID` then has more elements than
%                `rxnList`, and a warning names the duplicated abbreviations.
%    listIndex:  same size as `rxnID`: the position in `rxnList` of the
%                abbreviation that each element of `rxnID` belongs to.
%
% NOTE:
%    2026-11-30 (feature 20261130-122828-duplicate-rxn-ids): a reaction ID
%    that occurs more than once in `model.rxns` used to give only its first
%    position, silently. All its positions are now returned, with a warning
%    (identifier `COBRA:findRxnIDs:duplicateRxnIDs`), and the second output
%    `listIndex` was added. The result is a row when `rxnList` is a row with
%    more than one element, otherwise a column. Without duplicated IDs the
%    result is unchanged.
%
% .. Author: -  Ronan Fleming

if ~iscell(rxnList)
    rxnList = cellstr(rxnList);
end

% one ID: a direct comparison finds every copy of it, and is faster than ismember
if numel(rxnList) == 1 && iscellstr(model.rxns)
    rxnID = find(strcmp(model.rxns, rxnList{1}));
    if isempty(rxnID)
        rxnID = 0;
    elseif numel(rxnID) > 1
        warnDuplicates(rxnList, numel(rxnID));
    end
    listIndex = ones(size(rxnID));
    return
end

try
    [~,rxnID] = ismember(rxnList,model.rxns);
catch
    model.rxns = cellfun(@num2str,model.rxns,'UniformOutput',false);
    [~,rxnID] = ismember(rxnList,model.rxns);
    warning('Some model.rxns are double rather than char. Had to convert model.rxns to a cell array of character vectors.')
end

% a requested ID is duplicated when model.rxns holds more entries of the
% requested IDs than there are distinct positions found
if nnz(ismember(model.rxns, rxnList)) == numel(unique(rxnID(rxnID > 0)))
    listIndex = reshape(1:numel(rxnList), size(rxnID));
    return
end

% expand: every position of each requested ID, in the order of the list
positions = cell(numel(rxnList), 1);
for i = 1:numel(rxnList)
    if rxnID(i) > 0
        positions{i} = find(strcmp(model.rxns, rxnList{i}));
    else
        positions{i} = 0;
    end
end
counts = cellfun(@numel, positions);
listIndex = repelem((1:numel(rxnList))', counts);
rxnID = vertcat(positions{:});
if isrow(rxnList) && numel(rxnList) > 1
    rxnID = rxnID';
    listIndex = listIndex';
end

% name each duplicated ID once, in the order of the list
[dupIDs, firstPos] = unique(rxnList(counts > 1), 'stable');
dupCounts = counts(counts > 1);
warnDuplicates(dupIDs, dupCounts(firstPos));
end

function warnDuplicates(dupIDs, dupCounts)
% one warning naming every duplicated ID with its number of occurrences
dupText = strjoin(cellfun(@(id, n) sprintf('%s (%d times)', id, n), dupIDs(:), ...
    num2cell(dupCounts(:)), 'UniformOutput', false), ', ');
warning('COBRA:findRxnIDs:duplicateRxnIDs', ['findRxnIDs: these reaction IDs occur more than ' ...
    'once in model.rxns, and all their positions are returned: %s'], dupText);
end
