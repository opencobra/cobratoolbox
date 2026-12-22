function [model] = adjustWholeBodyRxnCoeff(model, listOrgan, listCoeff)
% Adjust the stoichiometric coefficients of the whole-body maintenance reaction
%
% This function adjusts the coefficients of the whole-body biomass
% maintenance (WBM) reaction. The WBM reaction contains each organ present in
% the whole-body metabolic reconstruction. For each organ, the stoichiometric
% coefficients represent the fractional weight contribution of the respective
% organ to the whole body weight. These coefficients can be updated to reflect
% individual-specific body contributions; e.g. in obese individuals the ratio
% of muscle and adipose tissue differs from that of a normal-BMI individual.
%
% USAGE:
%
%    [model] = adjustWholeBodyRxnCoeff(model, listOrgan, listCoeff)
%
% INPUTS:
%    model:         Whole-body metabolic model with fields:
%
%                     * .rxns - reaction identifiers
%                     * .S - stoichiometric matrix
%                     * .A - (optional) constraint matrix; if present, updated
%                       in the same way as `.S`
%                     * .mets - metabolite identifiers
%    listOrgan:     List of organs whose stoichiometric coefficient should be
%                   updated
%    listCoeff:     List of coefficients that replace the current ones in the
%                   WBM reaction (order must match the order of organs in
%                   `listOrgan`)
%
% OUTPUT:
%    model:         Whole-body metabolic model with adjusted stoichiometric
%                   coefficients in the whole-body maintenance reaction
%
% .. Author: - Ines Thiele, 2012-2020

wholeBodyRxn = 'Whole_body_objective_rxn';
wholeBodyRxnID = find(ismember( model.rxns, wholeBodyRxn));
if isempty(wholeBodyRxnID)
    error('adjustWholeBodyRxnCoeff:noWholeBodyRxn', 'The model has no reaction %s.', wholeBodyRxn);
end
bad = ~(listCoeff >= 0);
if any(bad)
    error('adjustWholeBodyRxnCoeff:negativeCoeff', 'Negative or NaN coefficient for:%s', sprintf(' %s', listOrgan{bad}));
end
notFound = {};
for i = 1 :length(listOrgan)
    % find dummy reaction for organ
    organID = strmatch(strcat(listOrgan{i},'_biomass'),model.mets); 
    organID2= (find(~cellfun(@isempty,strfind(model.mets,'_dummy_objective'))));
    organID = intersect(organID,organID2);
    if ~isempty(organID)
        % set stoichiometric coefficient to new value
        model.S(organID, wholeBodyRxnID) = -listCoeff(i)*100; % as the organ fractions are given in fraction but should be incorporated as percentage in whole body objective
        if isfield(model,'A')
            model.A(organID, wholeBodyRxnID) = -listCoeff(i)*100;
        end
    elseif ~ismember(listOrgan{i}, {'Lungs', 'Thymus', 'Blood'}) % rows of calcOrganFract that are not in the model
        notFound{end+1} = listOrgan{i};
    end
end
if ~isempty(notFound)
    warning('adjustWholeBodyRxnCoeff:organNotFound', 'No organ biomass metabolite in the model for: %s', strjoin(notFound, ', '));
end
end
