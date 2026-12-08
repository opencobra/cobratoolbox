function [modelOut, metRemovedList, ctrsRemovedList] = removeRxns(model, rxnRemoveList, varargin)
% Removes reactions from a model
%
% USAGE:
%
%    [modelOut, metRemovedList, ctrsRemovedList] = removeRxns(model, rxnRemoveList, varargin)
%
% INPUTS:
%    model:             COBRA model structure with fields:
%
%                         * .S - `m x n` stoichiometric matrix
%                         * .rxns - `n x 1` reaction identifiers
%                         * .mets - `m x 1` metabolite identifiers
%                         * .genes - `g x 1` gene identifiers (read if
%                           present, to determine the number of genes)
%                         * .lb - `n x 1` lower flux bounds
%                         * .ub - `n x 1` upper flux bounds
%                         * .match - `n x 1` forward-backward reaction
%                           mapping vector (read/reassigned if `irrevFlag`)
%                         * .C - `ctrs x n` additional constraints matrix,
%                           `C*v + D*w (dsense) d` (read if present)
%                         * .d - `ctrs x 1` right-hand side of the
%                           additional constraints (read if present)
%                         * .dsense - `ctrs x 1` constraint senses (read if
%                           present)
%                         * .ctrs - `ctrs x 1` constraint identifiers (read
%                           if present)
%                         * .ctrNames - `ctrs x 1` constraint names (read
%                           if present)
%                         * .D - `ctrs x evars` coefficients of the extra
%                           variables `w` in the additional constraints, with
%                           .evarlb and .evarub their bounds (read if present)
%    rxnRemoveList:     Cell array of reaction abbreviations to be removed,
%                       or one abbreviation as a character vector
%
% OPTIONAL INPUTS:
%    varargin:          Parameters in ParameterName, Value pair representation.
%                       Available parameters are:
%                       *  metRemoveMethod
%                          'exclusive' =  remove metabolites exclusively involved in removed reactions (default)
%                          'inclusive' =  remove any metabolite involved in one or more removed reactions (can cause stoichiometric inconsistency)
%                       *  ctrsRemoveMethod: which additional constraints
%                          (rows of C) are removed with the reactions. A
%                          constraint that is kept loses the removed
%                          reactions' coefficients, which is the same as
%                          fixing their flux at 0. In every method, a
%                          constraint left without any entry (it involved
%                          only removed reactions, or nothing, and has no
%                          entry in D) is removed. Then:
%                          'exclusive' =  remove only those constraints (default)
%                          'inclusive' =  also remove every constraint involved in a removed reaction
%                          'infeasible' = also remove a constraint involved in a removed reaction
%                                         that the kept reactions (and extra variables) cannot
%                                         satisfy within their bounds. Each such constraint is
%                                         tested alone with an LP (solveCobraLP), not together
%                                         with S*v = b or the other constraints, so the reduced
%                                         model can still be infeasible.
%                          'legacy' =     the same constraints as 'exclusive'; in addition, as
%                                         before, when C is empty afterwards the fields C, D,
%                                         d, dsense, ctrs and ctrNames are removed from the model
%                          Any other value stops with the error
%                          'COBRA:removeRxns:ctrsRemoveMethod'.
%                          The rows of C, D, d, dsense, ctrs and ctrNames
%                          are removed together.
%
%                       * irrevFlag:   Irreverseble (true) or reversible (false) reaction
%                         format (Default = false)
%                       * metFlag:   Remove unused metabolites (Default = true)
%
% OUTPUT:
%    modelOut:          COBRA model w/o selected reactions
%    metRemovedList:    Cell array (column) of metabolite abbreviations that
%                       were removed; empty (0 x 1) when none was removed or
%                       metFlag is false
%    ctrsRemovedList:   Cell array (column) of model.ctrs that were removed;
%                       empty (0 x 1) when none was removed. If model.ctrs
%                       does not exist, a logical vector, true for each row
%                       of C that was removed. If model.C does not exist, an
%                       empty (0 x 1) cell array.
%
% Optional inputs are used as parameter value pairs
%
% NOTE:
%    2026-11-30 (feature 20261130-122828-duplicate-rxn-ids): when a reaction
%    ID occurs more than once in `model.rxns`, every copy is removed, with a
%    warning (identifier `COBRA:removeRxns:duplicateRxns`) naming the
%    duplicated reactions. Before, only the first copy was removed, silently,
%    and the other copies stayed in the model.
%
%    2026-12-08 (feature 20261208-110251-remove-rxns-mets-fixes): the
%    ctrsRemoveMethod options now do what this help says. Before:
%     - 'exclusive' (default) removed every constraint involved in a removed
%       reaction, and 'inclusive' only those left without any entry: the two
%       were swapped (the kept reactions were passed where the removed ones
%       were meant). Callers in the toolbox that passed 'inclusive' now pass
%       'exclusive', so their results are unchanged.
%     - 'infeasible' tested the constraints that involved no kept reaction,
%       with the removed reactions' coefficients, so a constraint that the
%       kept reactions cannot satisfy was kept, and empty constraints were kept.
%     - 'legacy' stopped on a model with C but without ctrs, and returned
%       {''} although it removed constraints.
%     - D kept all its rows when constraints were removed.
%     - metRemovedList was {''} when metFlag was false, and ctrsRemovedList
%       was {''} when no constraint was removed or the model had no C.
%     - An unknown ctrsRemoveMethod was not reported.
%
% EXAMPLES:
%    1) Remove the reactions 'ATPM' and 'TKT1' from the given model
%    model = removeRxns(model,{'ATPM','TKT1'});
%    2) Remove the same reactions but keep any metabolites which would now
%    be not present in any reaction:
%    model = removeRxns(model,{'ATPM','TKT1'}, 'metFlag', false);
%
% .. Authors:
%       - Markus Herrgard 7/22/05
%       - Fatima Liliana Monteiro and Hulda Haraldsdóttir, November 2016
%       - Thomas Pfau - changed to Parameter Value pairs

optionalParameters = {'irrevFlag','metFlag','metRemoveMethod','ctrsRemoveMethod'};
if (numel(varargin) > 0 && (~ischar(varargin{1}) || ~any(ismember(varargin{1},optionalParameters))))
    if ischar(varargin{1})
        error('Invalid parameter provided. %s is not an accepted parameter',varargin{1});
    end
    %We have an old style thing....
    %Now, we need to check, whether this is a formula, or a complex setup
        tempargin = cell(1,2*(numel(varargin)));
        for i = 1:numel(varargin)
                tempargin{2*(i-1)+1} = optionalParameters{i};
                tempargin{2*(i-1)+2} = varargin{i};
        end
        varargin = tempargin;
end

parser = inputParser();
parser.addRequired('model',@isstruct) % we only check, whether its a struct, no details for speed
parser.addRequired('rxnRemoveList',@(x) iscell(x) || ischar(x))
parser.addParameter('irrevFlag',false,@(x) isnumeric(x) || islogical(x))
parser.addParameter('metFlag',true,@(x) isnumeric(x) || islogical(x));
parser.addParameter('metRemoveMethod', 'exclusive', @(x) ischar(x))
parser.addParameter('ctrsRemoveMethod', 'exclusive', @(x) ischar(x))

parser.parse(model,rxnRemoveList,varargin{:})

model = parser.Results.model;
rxnRemoveList = parser.Results.rxnRemoveList;
irrevFlag = parser.Results.irrevFlag;
metFlag = parser.Results.metFlag;
metRemoveMethod = parser.Results.metRemoveMethod;
ctrsRemoveMethod = parser.Results.ctrsRemoveMethod;
if ~ismember(ctrsRemoveMethod, {'exclusive', 'inclusive', 'infeasible', 'legacy'})
    error('COBRA:removeRxns:ctrsRemoveMethod', ['ctrsRemoveMethod ''%s'' is not recognised; use ' ...
        '''exclusive'', ''inclusive'', ''infeasible'' or ''legacy''.'], ctrsRemoveMethod);
end

[nMets, nRxns] = size(model.S);
if isfield(model, 'genes')
    nGenes = length(model.genes);
else
    nGenes = 0;
end

% Find indices to rxns in the model
[isValidRxn, removeInd] = ismember(rxnRemoveList, model.rxns);
removeInd = removeInd(isValidRxn);
% a reaction ID that occurs more than once in the model: ismember finds only
% its first position, so add the other copies
allCopies = find(ismember(model.rxns, rxnRemoveList));
if numel(allCopies) > numel(unique(removeInd))
    removeInd = [removeInd(:); setdiff(allCopies, removeInd(:))];
    [dupNames, ~, j] = unique(model.rxns(allCopies), 'stable');
    copies = accumarray(j(:), 1);
    dupText = strjoin(cellfun(@(id, n) sprintf('%s (%d copies)', id, n), dupNames(copies > 1), ...
        num2cell(copies(copies > 1)), 'UniformOutput', false), ', ');
    warning('COBRA:removeRxns:duplicateRxns', ['removeRxns: these reactions occur more than ' ...
        'once in the model, and all copies were removed: %s'], dupText);
end

% Remove reversible tag from the reverse reaction if the reaction to be
% deleted is reversible
if irrevFlag
    for i = 1:length(removeInd)
        remRxnID = removeInd(i);
        if model.match(remRxnID) > 0
            revRxnID = model.match(remRxnID);
            model.rxns{revRxnID} = model.rxns{revRxnID}(1:end-2);
        end
    end
end

% Construct vector to select rxns to be included in the model rapidly
selectRxns = true(nRxns, 1);
selectRxns(removeInd) = false;

% Construct new model
modelOut = removeFieldEntriesForType(model,~selectRxns,'rxns',numel(model.rxns));

% Reconstruct the match list
if irrevFlag
    modelOut.match = reassignFwBwMatch(model.match,selectRxns);
end

% Remove metabolites that are not used anymore
if metFlag
    switch metRemoveMethod
        case 'exclusive'
            %metabolites exclusively involved in removed reactions
            removeMets = getCorrespondingRows(model.S,true(size(model.S,1),1),~selectRxns,'exclusive');
        case 'inclusive'
            %any metabolite involved in one or more removed reactions
            removeMets = getCorrespondingRows(model.S,true(size(model.S,1),1),~selectRxns,'inclusive');
    end

    metRemovedList = model.mets(removeMets);
    
    if ~isempty(metRemovedList)
        modelOut = removeMetabolites(modelOut, metRemovedList, false);
    end
else
    % no metabolite is removed
    metRemovedList = cell(0, 1);
end

% Remove the additional constraints C*v + D*w (dsense) d that ctrsRemoveMethod selects. A kept
% constraint loses the removed reactions' coefficients, which is the same as fixing their flux at 0.
if isfield(model, 'C')
    nCtrs = size(model.C, 1);
    hasD = isfield(model, 'D') && size(model.D, 1) == nCtrs && size(model.D, 2) > 0;
    % rows with a coefficient on a kept reaction, or on an extra variable (D)
    involvesKept = any(model.C(:, selectRxns) ~= 0, 2);
    if hasD
        involvesKept = involvesKept | any(model.D ~= 0, 2);
    end
    % rows with a coefficient on a removed reaction
    involvesRemoved = any(model.C(:, ~selectRxns) ~= 0, 2);
    switch ctrsRemoveMethod
        case {'exclusive', 'legacy'}
            % remove only the constraints left without any entry: those exclusively involved in
            % removed reactions, and empty ones
            selectConstraints = involvesKept;
        case 'inclusive'
            % also remove every constraint involved in a removed reaction
            selectConstraints = involvesKept & ~involvesRemoved;
        case 'infeasible'
            % also remove a constraint involved in a removed reaction that cannot be met by the
            % kept reactions (and extra variables) within their bounds; each row is tested alone
            selectConstraints = involvesKept;
            testInd = find(involvesKept & involvesRemoved);
            for i = 1:numel(testInd)
                LPproblem = struct();
                LPproblem.A = model.C(testInd(i), selectRxns);
                LPproblem.lb = model.lb(selectRxns);
                LPproblem.ub = model.ub(selectRxns);
                if hasD
                    LPproblem.A = [LPproblem.A, model.D(testInd(i), :)];
                    LPproblem.lb = [LPproblem.lb; model.evarlb];
                    LPproblem.ub = [LPproblem.ub; model.evarub];
                end
                LPproblem.b = model.d(testInd(i));
                LPproblem.csense = model.dsense(testInd(i));
                LPproblem.osense = 1;
                LPproblem.c = zeros(size(LPproblem.A, 2), 1);
                solution = solveCobraLP(LPproblem);
                if solution.stat ~= 1
                    % the constraint cannot be met without the removed reactions
                    selectConstraints(testInd(i)) = false;
                end
            end
    end
    if any(~selectConstraints)
        % removes the rows of C, D, d, dsense, ctrs, ctrNames and any other constraint field;
        % removeFieldEntriesForType requires a ctrs field, so a model without one gets a
        % temporary one
        tempCtrs = ~isfield(modelOut, 'ctrs');
        if tempCtrs
            modelOut.ctrs = strcat({'ctr'}, cellfun(@num2str, num2cell((1:nCtrs)'), 'UniformOutput', false));
        end
        modelOut = removeFieldEntriesForType(modelOut, ~selectConstraints, 'ctrs', nCtrs);
        if tempCtrs
            modelOut = rmfield(modelOut, 'ctrs');
        end
        fprintf('%s\n', [num2str(nnz(~selectConstraints)) ' model.C constraints removed'])
    end
    if strcmp(ctrsRemoveMethod, 'legacy') && isempty(modelOut.C)
        % as 'legacy' always did (through removeCOBRAConstraints): when C is empty, the
        % constraint fields are removed from the model
        modelOut = rmfield(modelOut, intersect(fieldnames(modelOut), ...
            {'C', 'D', 'd', 'dsense', 'ctrs', 'ctrNames'}));
    end
    if isfield(model, 'ctrs')
        ctrsRemovedList = model.ctrs(~selectConstraints);
        ctrsRemovedList = ctrsRemovedList(:);
    else
        ctrsRemovedList = ~selectConstraints;
    end
else
    ctrsRemovedList = cell(0, 1);
end
end

