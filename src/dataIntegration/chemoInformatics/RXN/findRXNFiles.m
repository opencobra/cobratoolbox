function [metRXNBool, rxnRXNBool, internalRxnBool] = findRXNFiles(model, rxnfileDir)
% Identify the model metabolites and reactions that have a corresponding atom mapped RXN file
%
% USAGE:
%
%    [metRXNBool, rxnRXNBool, internalRxnBool] = findRXNFiles(model, rxnfileDir)
%
% INPUTS:
%    model:         COBRA model structure with the fields:
%
%                     * .rxns - `n` x 1 array of reaction identifiers
%                     * .S - `m` x `n` stoichiometric matrix
%                     * .SConsistentRxnBool - `n` x 1 boolean vector, true for stoichiometrically consistent reactions (used if present)
%                     * .SIntRxnBool - `n` x 1 boolean vector, true for internal reactions (used when .SConsistentRxnBool is absent)
%                     * .mets - `m` x 1 metabolite identifiers (needed when both fields above are absent:
%                       the internal reactions are then found with findSExRxnInd)
%
%    rxnfileDir:    path to directory containing atom mapped reactions. One .RXN file per reaction with each filename matching to model.rxns{i}
%
% OUTPUTS:
%    metRXNBool:         `m x 1` boolean vector true for metabolites in atom mapped reactions
%    rxnRXNBool:         `n x 1` boolean vector true for atom mapped reactions
%    internalRxnBool:    `n x 1` boolean vector true for reactions considered internal
%                        (a logical column, whatever the shape of the field it is taken from)
%
% NOTE:
%    2026-12-08 (feature 20261208-133922-blocker-batch-a): internalRxnBool is
%    assigned on every call, as a logical column. Before, it was assigned only
%    when some reaction had no RXN file, so a call with three outputs stopped
%    with 'Output argument "internalRxnBool" ... not assigned' when every
%    reaction had one; and a row vector in the model field was returned as a
%    row.
%
% .. Author: - Ronan M.T. Fleming, 2022

rxnfileDir = [regexprep(rxnfileDir,'(/|\\)$',''), filesep]; % Make sure input path ends with directory separator

% Get list of atom mapped reactions
d = dir(rxnfileDir);
d = d(~[d.isdir]);
aRxns = {d.name}';
if length(aRxns)~= length(unique(aRxns))
    warning('duplicate RXN files')
end
aRxns = aRxns(~cellfun('isempty',regexp(aRxns,'(\.rxn)$')));
aRxns = regexprep(aRxns,'(\.rxn)$',''); % Identifiers for atom mapped reactions
assert(~isempty(aRxns), 'Rxnfile directory is empty or nonexistent.');

fprintf('RXN files available for %d reactions.\n', length(aRxns));

% Extract atom mapped reactions
rxnRXNBool = (ismember(model.rxns,aRxns)); % True for atom mapped reactions

assert(any(rxnRXNBool), 'No RXN files found for model reactions.\nCheck that rxnfile names match reaction identifiers in rxns.');

% Internal reactions
if isfield(model,'SConsistentRxnBool')
    internalRxnBool = model.SConsistentRxnBool;
else
    if ~isfield(model,'SIntRxnBool')
        %attempts to finds the reactions in the model which export/import from the model
        %boundary i.e. mass unbalanced reactions
        %e.g. Exchange reactions
        %     Demand reactions
        %     Sink reactions
        model = findSExRxnInd(model,[],0);
    end
    internalRxnBool = model.SIntRxnBool;
end
internalRxnBool = logical(internalRxnBool(:));

if any(~rxnRXNBool)
    if any(~rxnRXNBool & internalRxnBool)
        
        fprintf('RXN files found for %d internal reactions.\n', sum(rxnRXNBool & internalRxnBool));
        fprintf('RXN files not found for %d internal reactions:\n', sum(~rxnRXNBool & internalRxnBool));
        if nnz(~rxnRXNBool & internalRxnBool)<100
            disp(model.rxns(~rxnRXNBool & internalRxnBool))
        end
    else
        fprintf('RXN files found for all %d internal reactions.\n', sum(rxnRXNBool & internalRxnBool));
    end

end

metRXNBool = any(model.S(:,rxnRXNBool),2); % True for metabolites in atom mapped reactions

end

