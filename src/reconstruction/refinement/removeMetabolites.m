function [model, rxnRemovedList] = removeMetabolites(model, metRemoveList, removeRxnFlag, rxnRemoveMethod)
% Removes metabolites from a model
%
% USAGE:
%
%    [model, rxnRemovedList] = removeMetabolites(model, metRemoveList, removeRxnFlag, rxnRemoveMethod)
%
% INPUTS:
%    model:             COBRA model structure with fields:
%
%                         * .S - `m x n` stoichiometric matrix
%                         * .mets - `m x 1` metabolite identifiers
%                         * .genes - `g x 1` gene identifiers (read if
%                           present, to determine the number of genes)
%    metRemoveList:     Cell array of metabolite identifiers to be removed,
%                       or one identifier as a character vector
%
% OPTIONAL INPUT:
%    removeRxnFlag:     Remove the reactions that rxnRemoveMethod selects
%                       (Default = true)
%    rxnRemoveMethod:   which reactions are removed with the metabolites:
%                       'inclusive' (default): every reaction involving at
%                           least one removed metabolite, which keeps the
%                           remaining reactions stoichiometrically consistent
%                       'exclusive': every reaction involving only removed
%                           metabolites (danger of stoichiometric
%                           inconsistency of the other reactions)
%                       'legacy': every reaction whose column of S is empty
%                           after the removal, including reactions that had
%                           no metabolite before (danger of stoichiometric
%                           inconsistency of the other reactions)
%                       any other value stops with the error
%                       'rxnRemoveMethod not recognised' (checked only when
%                       reactions are to be removed).
%                       When rxnRemoveMethod is given and an identifier in
%                       metRemoveList contains 'dummy', no reaction is
%                       removed, with a warning.
%
% OUTPUT:
%    model:             COBRA model with removed metabolites, for every
%                       input, including the removal of every metabolite.
%                       The reactions are removed with removeRxns, with its
%                       default 'exclusive' ctrsRemoveMethod: a constraint
%                       in model.C left without any entry is removed, and
%                       the other constraints lose the removed reactions'
%                       coefficients.
%    rxnRemovedList:    Cell array (column) of reaction abbreviations that
%                       were removed as a consequence of the metabolite
%                       removal; empty (0 x 1) when none was removed or
%                       removeRxnFlag is false
%
% NOTE:
%    2026-12-08 (feature 20261208-110251-remove-rxns-mets-fixes): before,
%    removing every metabolite (or any metabolite of a model without
%    reactions) returned the input model unchanged, and stopped with
%    "Output argument "rxnRemovedList" ... not assigned" when two outputs
%    were requested; rxnRemovedList was the number [] when removeRxnFlag was
%    false. Through removeRxns, the constraints of a model with C now follow
%    its corrected 'exclusive' default: a constraint shared by a removed and
%    a kept reaction is kept without the removed reaction (it used to be
%    removed).
%
% .. Authors:
%       - Markus Herrgard 6/5/07
%       - Uri David Akavia 1/18/14
%       - Fatima Liliana Monteiro 17/11/16 add an if condition to remove metabolites just from fields with same length
%       - Thomas Pfau, added automatic Field Update.

if (nargin < 3)
    removeRxnFlag = true;
end
if (nargin < 4)
    rxnRemoveMethod = 'inclusive';
else
    if any(contains(metRemoveList,'dummy'))
        removeRxnFlag = false;
        warning('Detected the removal of dummy metabolites, not removing reactions')
    end
end

[nMets, nRxns] = size(model.S);
if isfield(model, 'genes')
    nGenes = length(model.genes);
else
    nGenes = 0;
end

removeMetBool = ismember(model.mets,metRemoveList);

% Construct new model
modelOut = removeFieldEntriesForType(model, removeMetBool, 'mets', numel(model.mets));


if removeRxnFlag
    if strcmp(rxnRemoveMethod,'legacy')
        %removes any reaction corresponding to an empty column
        %danger of stoichiometric inconsistency of other reactions
        removeRxnBool = ~any(modelOut.S ~= 0);
        rxnRemovedList = modelOut.rxns(removeRxnBool);
    elseif strcmp(rxnRemoveMethod,'exclusive')
        %removes any reaction exclusively involving the removed
        %metabolites, i.e. empty column
        %danger of stoichiometric inconsistency of other reactions
        removeRxnBool = getCorrespondingCols(model.S,removeMetBool,true(nRxns,1),'exclusive');
        rxnRemovedList = model.rxns(removeRxnBool);
    elseif strcmp(rxnRemoveMethod,'inclusive')
        %removes any reaction involving at least one of the removed metabolites 
        removeRxnBool = getCorrespondingCols(model.S,removeMetBool,true(nRxns,1),'inclusive');
        rxnRemovedList = model.rxns(removeRxnBool);
    else
        error('rxnRemoveMethod not recognised')
    end
    
    if (~isempty(rxnRemovedList))
        modelOut = removeRxns(modelOut,rxnRemovedList,false,false);
    end
else
    % no reaction is removed
    rxnRemovedList = cell(0, 1);
end
%return the modified model
model = modelOut;
end
