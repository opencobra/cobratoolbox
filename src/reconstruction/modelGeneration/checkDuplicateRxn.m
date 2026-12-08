function [modelOut, removedRxnInd, keptRxnInd] = checkDuplicateRxn(model, method, removeFlag, printLevel, boundsFlag)
% Checks model for duplicate reactions and removes them.
% By default, it detects the columns of `S` that are identical upto scalar
% multiplication
%
% USAGE:
%
%    [modelOut, removedRxnInd, keptRxnInd] = checkDuplicateRxn(model, method, removeFlag, printLevel, boundsFlag)
%
% INPUTS:
%    model:             Cobra model structure with fields:
%
%                         * .S - `m` x `n` stoichiometric matrix
%                         * .rxns - `n` x 1 cell array of reaction identifiers
%                         * .lb - `n` x 1 lower bounds on fluxes (used if `boundsFlag`)
%                         * .ub - `n` x 1 upper bounds on fluxes (used if `boundsFlag`)
%
% OPTIONAL INPUTS:
%    method:            S --> checks rxn `S` matrix (default),
%                       rxnAbbr --> checks rxn abbreviations,
%                       FR --> checks `F + R` matrix, where :math:`S:=-F + R`, which ignores
%                       reaction direction
%    removeFlag:        {(1), 0} if 1, duplicate reactions are removed from `modelOut`;
%                       if 0, they are only detected and reported (default 1)
%    printLevel:        verbose level (default 0)
%    boundsFlag:        {(0), 1} if 1, include `.lb` and `.ub` when comparing reactions
%                       for duplication (default 0)
%
%
% OUTPUTS:
%     modelOut:         COBRA model structure without (with) duplicate reactions
%     removedRxnInd:    Reaction numbers in model that were (should be) removed
%     keptRxnInd:       Reaction numbers in model that were (should be) kept
%
% NOTE:
%    2026-11-30 (feature 20261130-122828-duplicate-rxn-ids): the duplicates
%    are removed by position. removeRxns now removes every reaction with a
%    given ID, so removing a duplicate by its ID would also remove the kept
%    reaction when both share the ID (as after mergeTwoModels).
%
% .. Authors:
%       - Ronan Fleming rewritten 2017
%       - Thomas Pfau June 2017, added boundsFlag

if ~exist('method', 'var')
    method = 'S';
end

if ~exist('printLevel', 'var')
    printLevel = 0;
end

if ~exist('removeFlag', 'var')
    removeFlag = 1;
end

if ~exist('boundsFlag', 'var')
    boundsFlag = 0;
end

[~, nRxn] = size(model.S);

removedRxnInd = [];
keptRxnInd = [];
oneToN = 1:nRxn;

cnt = 0;

switch method
    case {1,'rxnAbbr'}
        if printLevel > 0
            fprintf('%s\n', 'Checking for reaction duplicates by reaction abbreviation ...');
        end
        [~, ia, ic] = unique(model.rxns,'stable');
        removedRxnInd=oneToN(ia);
        %C = setdiff(A,B) for vectors A and B, returns the values in A that
        %are not in B with no repetitions.
        keptRxnInd=setdiff(oneToN,removedRxnInd);
    case {2,'S'}
        if printLevel > 0
            fprintf('%s\n', 'Checking for reaction duplicates by stoichiometry ...');
        end
        % error('in development')
        % depends on the direction of reaction, i.e., reactions
        % otherwise duplicates but going in the opposite direction are not consisered duplicates

        % detect the rows of A that are identical upto scalar multiplication divide each row by the sum of each row.

        % get unique cols, but do not change the order
        % [C,IA,IC] = unique(A,'rows') also returns index vectors IA and IC such
        % that C = A(IA,:) and A = C(IC,:).
        if boundsFlag
            [~, ia, ic] = unique([model.lb, model.S' model.ub], 'rows', 'stable');
        else
            [~, ia, ic] = unique(model.S', 'rows', 'stable');
        end
        nDuplicates = length(ic) - length(ia);
        if nDuplicates > 0
            if printLevel > 0
                fprintf('%u%s\n', nDuplicates, ' duplicate reaction(s) (up to orientation)')
            end
            % visit only the groups with more than one member, in the order of their first member
            groups = findDuplicateGroups(ic);
            removedTmp = zeros(numel(groups), 1);
            keptTmp = zeros(numel(groups), 1);
            for g = 1:numel(groups)
                ind = groups{g};

                keptOneRxnInd = ind(1);
                removedOneRxnInd = ind(end);

                if length(ind) > 2
                    warning(['Reaction: ' model.rxns{ind(1)} ' has more than one replicate'])
                end


                removedTmp(g) = removedOneRxnInd;
                keptTmp(g) = keptOneRxnInd;

                if printLevel > 0
                    fprintf('%s\t', '     Keep: ');
                    formulas = printRxnFormula(model, model.rxns{keptOneRxnInd});
                    fprintf('%s\t', 'Duplicate: ');
                    formulas = printRxnFormula(model, model.rxns{removedOneRxnInd});
                end
            end
            removedRxnInd = removedTmp;
            keptRxnInd = keptTmp;
        end

    case {'FR'}
        if printLevel > 0
            fprintf('%s\n', 'Checking for reaction duplicates by stoichiometry (up to orientation) ...');
        end

        % vanilla forward and reverse half stoichiometric matrices
        A = abs(model.S);  % invariant to direction of reaction

        % detect the cols of A that are identical upto scalar multiplication
        % divide each col by the sum of each row.
        sumA1 = sum(A, 1);
        sumA1(sumA1 == 0) = 1;
        % scale the columns with a sparse diagonal: a dense nRxn x nRxn matrix does not fit in memory
        normalA1 = A * spdiags((1 ./ sumA1)', 0, nRxn, nRxn);

        % get unique cols, but do not change the order
        % [C,IA,IC] = unique(A,'rows') also returns index vectors IA and IC such
        % that C = A(IA,:) and A = C(IC,:).
        if boundsFlag
            [~, ia, ic] = unique([model.lb, normalA1' model.ub], 'rows', 'stable');
        else
            [~, ia, ic] = unique(normalA1', 'rows', 'stable');
        end


        % visit only the groups with more than one member, in the order of their first member
        groups = findDuplicateGroups(ic);
        removedTmp = zeros(numel(groups), 1);
        keptTmp = zeros(numel(groups), 1);
        nFound = 0;
        for g = 1:numel(groups)
            ind = groups{g};
            if norm(model.S(:, ind(1)) + model.S(:, ind(2))) == 0 || norm(model.S(:, ind(1)) - model.S(:, ind(2))) == 0
                keptOneRxnInd = ind(1);
                removedOneRxnInd = ind(end);

                if length(ind) > 2
                    warning([model.rxns{ind(1)} ' has more than one replicate']);
                end

                nFound = nFound + 1;
                removedTmp(nFound) = removedOneRxnInd;
                keptTmp(nFound) = keptOneRxnInd;

                if printLevel > 0
                    fprintf('%s\t', '     Keep: ');
                    formulas = printRxnFormula(model, model.rxns{keptOneRxnInd});
                    fprintf('%s\t', 'Duplicate: ');
                    formulas = printRxnFormula(model, model.rxns{removedOneRxnInd});
                end
            %else: these reactions involve the same metabolites but they are not duplicates.
            end
        end
        if nFound > 0
            removedRxnInd = removedTmp(1:nFound);
            keptRxnInd = keptTmp(1:nFound);
        end
end


if length(removedRxnInd) == 0
    if printLevel > 0
        fprintf('%s\n', ' no duplicates found.');
    end
    modelOut=model;
else
    if removeFlag
        %remove the reactions by position: a duplicate can share its ID
        %with the reaction that is kept (for example after two models are
        %merged), and removeRxns removes every reaction with a given ID, so
        %each reaction to remove first gets an ID that occurs nowhere else
        removeIDs = matlab.lang.makeUniqueStrings(strcat('checkDuplicateRxn_remove_', ...
            arrayfun(@num2str, (1:numel(removedRxnInd))', 'UniformOutput', false)), model.rxns);
        model.rxns(removedRxnInd) = removeIDs;
        modelOut = removeRxns(model, removeIDs);
    else
        modelOut=model;
    end
end
end

function groups = findDuplicateGroups(ic)
% Members of every group that has more than one member, as row vectors of increasing indices,
% ordered by group number. ic is the group number of every reaction (third output of unique).
counts = accumarray(ic(:), 1);
[~, order] = sort(ic(:));  % sort is stable: the members of a group stay in increasing order
last = cumsum(counts);
first = last - counts + 1;
duplicateGroups = find(counts > 1);
groups = cell(numel(duplicateGroups), 1);
for k = 1:numel(duplicateGroups)
    groups{k} = order(first(duplicateGroups(k)):last(duplicateGroups(k)))';
end
end
