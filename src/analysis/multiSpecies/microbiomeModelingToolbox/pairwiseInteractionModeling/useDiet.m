function [modelOut] = useDiet(modelIn, dietConstraints, printLevel)
% Implements diet constraints in a COBRA model structure.
%
% USAGE:
%
%    [modelOut] = useDiet(modelIn, dietConstraints)
%
% INPUTS:
%    modelIn:                original model
%    dietConstraints:        cell array with one row per exchange and two or
%                            three columns: the exchange, its lower bound and
%                            (optional) its upper bound. A bound is a number
%                            or its text (e.g. -10 or '-10')
%    printLevel:             Verbose level (default: printLevel = 1)
%
% OUTPUT:
%    modelOut:    model with applied constraints
%
% The lower bounds of every exchange reaction (Diet_EX_ reactions when the
% diet lists one, as in microbiota models; EX_ reactions otherwise) are first
% set to 0; then the bounds of each listed exchange are set.
%
% NOTE:
%    2026-12-08 (feature 20261208-133922-blocker-batch-a): the diet is read
%    row by row, and a bound may be a number. Before, the loop ran to the
%    larger dimension of the cell array, so a diet with fewer rows than
%    columns stopped with an index error; and a numeric bound became NaN
%    (str2double of a number).

% .. Authors:
%       - Almut Heinken 16.03.2017
%       - Laurent Heirendt March 2017
%       - Almut Heinken 02/2018: Generalized script for any dietary constraints as input.
%       - Federico Baldini 08/2018: adding printLevel option.

if ~exist('printLevel', 'var')
    printLevel = 1;
end

if isempty(dietConstraints) || size(dietConstraints, 2) < 2
    error('No dietary constraints entered.')
end
model = modelIn;

% Adapt constraints in dietary and fecal compartments- only for microbiota models
if any(strncmp(dietConstraints(:,1),'Diet_EX_',8))
    if  printLevel > 0
        model = changeRxnBounds(model, model.rxns(strmatch('Diet_EX_', model.rxns)), 0, 'l');
    else
        warning('off','all')
        model = changeRxnBounds(model, model.rxns(strmatch('Diet_EX_', model.rxns)), 0, 'l');
        warning('on','all')
    end        
else
    % for AGORA or pairwise model
    if  printLevel > 0
        model = changeRxnBounds(model, model.rxns(strmatch('EX_', model.rxns)), 0, 'l');
    else
        warning('off','all')
        model = changeRxnBounds(model, model.rxns(strmatch('EX_', model.rxns)), 0, 'l');
        warning('on','all')
    end      
end

for i = 1:size(dietConstraints, 1)
        if  printLevel > 0
            model = changeRxnBounds(model, char(dietConstraints{i, 1}), toBound(dietConstraints{i, 2}), 'l');
        else
            warning('off','all')
            model = changeRxnBounds(model, char(dietConstraints{i, 1}), toBound(dietConstraints{i, 2}), 'l');
            warning('on','all')
        end    
    if size(dietConstraints, 2) > 2
        if  printLevel > 0
            model = changeRxnBounds(model, char(dietConstraints{i, 1}), toBound(dietConstraints{i, 3}), 'u');
        else
            warning('off','all')
            model = changeRxnBounds(model, char(dietConstraints{i, 1}), toBound(dietConstraints{i, 3}), 'u');
            warning('on','all')
        end        
    end
end

modelOut = model;

end

function bound = toBound(value)
% a bound given as text is converted; a number is used as it is
if ischar(value) || isstring(value)
    bound = str2double(value);
else
    bound = double(value);
end
end
