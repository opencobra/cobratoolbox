function model = changeRxnBounds(model, rxnNameList, value, boundType)
% Changes upper or lower bounds of a reaction or a set of reactions
%
% USAGE:
%
%    model = changeRxnBounds(model, rxnNameList, value, boundType)
%
% INPUTS:
%    model:          COBRA model structure
%    rxnNameList:    List of reactions (cell array or string)
%    value:          Bound values.
%                    Can either be a vector or a single scalar value if the same
%                    bound value is to be assinged to all reactions
%
% OPTIONAL INPUT:
%    boundType:      'u' - upper, 'l' - lower, 'b' - both (Default = 'b')
%                    Bound type can either be a cell array of strings or a
%                    string with as many letters as there are reactions in  `rxnNameList`
%
% OUTPUT:
%    model:          COBRA model structure with modified reaction bounds
%
% NOTE:
%    2026-11-30 (feature 20261130-122828-duplicate-rxn-ids): when a reaction
%    ID occurs more than once in `model.rxns`, the bound change is applied to
%    every copy (each copy gets the value and bound type given for that
%    name), with a warning (identifier `COBRA:changeRxnBounds:duplicateRxns`)
%    naming the duplicated reactions. Before, only the first copy was
%    changed, silently.
%
% .. Author: -  Markus Herrgard 4/21/06

if (nargin < 4)
    boundType = 'b';
end

if ((length(value) ~= length(rxnNameList) & length(value) > 1) | (length(boundType) ~= length(rxnNameList) & length(boundType) > 1))
   error('Inconsistent lenghts of arguments: rxnNameList, value & boundType');
end

% every copy of a reaction ID that occurs more than once in the model is
% found; listIndex gives the name each position belongs to
[rxnID, listIndex] = findRxnIDs(model,rxnNameList);
if numel(rxnID) > numel(listIndex(rxnID == 0)) + numel(unique(listIndex(rxnID > 0)))
    % name each duplicated reaction once, with its number of copies
    copies = accumarray(reshape(listIndex(rxnID > 0), [], 1), 1);
    rxnNames = cellstr(rxnNameList);
    [dupNames, firstPos] = unique(rxnNames(copies > 1), 'stable');
    dupCopies = copies(copies > 1);
    dupText = strjoin(cellfun(@(id, n) sprintf('%s (%d copies)', id, n), dupNames(:), ...
        num2cell(dupCopies(firstPos)), 'UniformOutput', false), ', ');
    warning('COBRA:changeRxnBounds:duplicateRxns', ['changeRxnBounds: these reactions occur ' ...
        'more than once in the model, and the bounds were changed on all copies: %s'], dupText);
end

% Remove reactions that are not in the model
if (iscell(rxnNameList))
    % one bound and bound type per name: repeat them for every copy of a name
    if (length(boundType) > 1)
        boundType = boundType(listIndex);
    end
    if (length(value) > 1)
        value = value(listIndex);
    end
    missingRxns = rxnNameList(listIndex(rxnID == 0));
    for i = 1:length(missingRxns)
        warning('Reaction %s not in model',missingRxns{i});
    end
    if (length(boundType) > 1)
        boundType = boundType(rxnID ~= 0);
    end
    if (length(value) > 1)
        value = value(rxnID ~= 0);
    end
    rxnID = rxnID(rxnID ~= 0);
else
    if rxnID==0
        warning('Reaction %s not in model',rxnNameList)
    end
end

if (isempty(rxnID))
    %rxnNameList was a cell with a single reaction not found
    %Warning would have already been triggered in line 39 above
    %So do nothing!
elseif (sum(rxnID) == 0)
    warning('Reaction %s not in model',rxnNameList);
else
    nRxns = length(rxnID);
    if (length(boundType) > 1)
        if (length(value) == 1)
            value = repmat(value,nRxns,1);
        end
        for i = 1:nRxns
            switch lower(boundType{i})
                case 'u'
                    model.ub(rxnID(i)) = value(i);
                case 'l'
                    model.lb(rxnID(i)) = value(i);
                case 'b'
                    model.lb(rxnID(i)) = value(i);
                    model.ub(rxnID(i)) = value(i);
            end
        end
    else
        switch lower(boundType)
            case 'u'
                model.ub(rxnID) = value;
            case 'l'
                model.lb(rxnID) = value;
            case 'b'
                model.lb(rxnID) = value;
                model.ub(rxnID) = value;
        end
    end
end
end
