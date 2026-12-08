function [modelIrrev, matchRev, rev2irrev, irrev2rev] = convertToIrreversible(model, varargin)
% Converts model to irreversible format, either for the entire model or for
% a defined list of reversible reactions.
%
% USAGE:
%    [modelIrrev, matchRev, rev2irrev, irrev2rev] = convertToIrreversible(model, varargin)
%
% INPUT:
%    model:         COBRA model structure with fields:
%
%                     * .rxns - `n x 1` cell array of reaction identifiers
%                     * .lb - `n x 1` lower flux bounds
%                     * .ub - `n x 1` upper flux bounds
%                     * .S - `m x n` stoichiometric matrix
%                     * .c - `n x 1` objective coefficients
%                     * .C - `k x n` coupling constraints `C*v (dsense) d` (optional)
%
%                   Any other field associated with `rxns` (as returned by
%                   `getModelFieldsForType`) is extended and reordered alongside these.
%                   The columns of `C` follow their reactions, for any number `k`
%                   of constraints: the column of a backward (_b) reaction and of a
%                   flipped (_r) reaction is negated, as its column of `S` and its
%                   entry of `c`, so that `C*v` is unchanged for the irreversible
%                   fluxes (forward part max(v, 0), backward part max(-v, 0),
%                   flipped reaction -v); `d`, `dsense` and `ctrs` are unchanged.
%
% OPTIONAL INPUTS:
%    varargin:      Additional Options as ParameterName/Value pairs.
%                   Allowed Parameters are:
%
%                   * sRxns: List of specific reversible reactions to convert to
%                     irreversible (Default = model.rxns)
%                   * flipOrientation:  Alter reactions that can only carry negative
%                     flux by flipping and marking them with '_r'
%                     (Default = true)
%                   * orderReactions: Order Reactions such that reverse
%                     reactions directly follow their forward reaction; the
%                     columns of `C` are reordered with them.
% OUTPUTS:
%    modelIrrev:    Model in irreversible format
%    matchRev:      Matching of forward and backward reactions of a reversible reaction
%    rev2irrev:     Matching from reversible to irreversible reactions
%    irrev2rev:     Matching from irreversible to reversible reactions
%
% EXAMPLE:
%
%    % To convert a whole model to an irreversible model:
%    [modelIrrev, matchRev, rev2irrev, irrev2rev] = convertToIrreversible(model)
%
%    % To Convert only Reactions R1, R2 and R15:
%    reactionsToRevert = {'R1', 'R2', 'R15'};
%    [modelIrrev, matchRev, rev2irrev, irrev2rev] = convertToIrreversible(model, 'sRxns', reactionsToRevert)
%
%    % To order the reactions such that backward follows forward reaction:
%    [modelIrrev, matchRev, rev2irrev, irrev2rev] = convertToIrreversible(model, 'orderReactions', true)
%
% NOTE:
%   Uses the reversible list to construct a new model with reversible
%   reactions separated into forward and backward reactions.  Separated
%   reactions are appended with '_f' and '_b' and the reversible list tracks
%   these changes with a '1' corresponding to separated forward reactions.
%   Reactions entirely in the negative direction will be reversed and
%   appended with '_r'.
%
%   2026-12-08 (feature 20261208-133922-blocker-batch-a): the coupling
%   constraints `C` keep their meaning in the irreversible model. Before:
%    - the column of `C` of a flipped (_r) reaction was not negated, so a
%      constraint v1 + 2*v2 + 3*v3 <= 5 with R2 flipped became
%      v1 - 2*v2 + 3*v3 <= 5 in the original fluxes;
%    - orderReactions stopped with an error for a model with `C` (unless `C`
%      had as many rows as the irreversible model has reactions, in which case
%      its rows were reordered and its columns were not);
%    - a `C` with as many rows as the model has reactions was extended by
%      rows (copies of constraints) instead of by the columns of the backward
%      reactions.
%
% .. Authors:
%       - written by Gregory Hannum 7/9/05
%       - Modified by Markus Herrgard 7/25/05
%       - Modified by Jan Schellenberger 9/9/09 for speed.
%       - Modified by Diana El Assal & Fatima Monteiro 6/2/17 allow to
%         optionally only split a specific list of reversible reactions to
%         irreversible, without appending '_r'.
%       - Modified by Thomas Pfau June 2017 - Also include all fields
%         associated to reactions and add additional options.


parser = inputParser();
parser.addRequired('model',@isstruct);
parser.addParamValue('sRxns',model.rxns,@iscell);
parser.addParamValue('flipOrientation',true,@(x) islogical(x) || isnumeric(x));
parser.addParamValue('orderReactions',false,@(x) islogical(x) || isnumeric(x));

parser.parse(model,varargin{:});
sRxns = parser.Results.sRxns;
flipOrientation = parser.Results.flipOrientation;
orderReactions = parser.Results.orderReactions;

%Flip all pure backward reactions and append a _r
backReacs = ismember(model.rxns,sRxns) & model.lb < 0 & model.ub <= 0;

if flipOrientation
    model.S(:,backReacs) = -model.S(:,backReacs);
    templbs = -model.ub(backReacs);
    model.ub(backReacs) = -model.lb(backReacs);
    model.lb(backReacs) = templbs;
    model.c(backReacs) = - model.c(backReacs); %Also flip the objective coefficient, as otherwise the target changes.
    if isfield(model,'C')
        %And the coupling constraints, as otherwise C*v changes.
        model.C(:,backReacs) = -model.C(:,backReacs);
    end
    model.rxns(backReacs) = strcat(model.rxns(backReacs),'_r');
end

%
% Note: reactions which can only carry negative flux, will have an inactive
% forward reaction.
revReacs = ismember(model.rxns,sRxns) & model.lb < 0 & model.ub > 0;
nRevRxns = sum(revReacs);
nRxns = numel(model.rxns);
rxnIDs = 1:nRxns;
irrevRxnIDs = nRxns + (1:nRevRxns);


%teat special fields: S, lb, ub, rxns
model.S(:,end+1:end+nRevRxns) = -model.S(:,revReacs);

%update the lower and upper bounds (first for the reversed reactions, as
%otherwise the information is lost
model.ub(end+1:end+nRevRxns) = max(0,-model.lb(revReacs));
model.lb(end+1:end+nRevRxns) = max(0,-model.ub(revReacs));
model.lb(revReacs) = max(0,model.lb(revReacs));
model.ub(revReacs) = max(0,model.ub(revReacs));
%Extend the c vector by the negative (otherwise the objective changes)
model.c(end+1:end+nRevRxns) = -model.c(revReacs);

%Alter the reaction ids (as defined)
RelReacNames = model.rxns(revReacs);
model.rxns(revReacs) = strcat(RelReacNames,'_f');
model.rxns(end+1:end+nRevRxns) = strcat(RelReacNames,'_b');

%And update all other relevant fields (which have not yet been altered)
fields = getModelFieldsForType(model,'rxns','fieldSize',nRxns);
for i = 1:length(fields)    
    cfield = fields{i};
    if strcmp(cfield,'C')
        %The columns of C are the reactions, whatever its number of rows.
        model.C(:,end+1:end+nRevRxns) = -model.C(:,revReacs);
    elseif size(model.(cfield),1) == nRxns
        model.(cfield)(end+1:end+nRevRxns,:) = model.(cfield)(revReacs,:);
    elseif size(model.(cfield),2) == nRxns
        model.(cfield)(:,end+1:end+nRevRxns) = model.(cfield)(:,revReacs);
    end
end


%Now, map the reactions
irrev2rev = [rxnIDs';rxnIDs(revReacs)'];
rev2irrev = num2cell(rxnIDs');
rev2irrev(revReacs) = num2cell([rxnIDs(revReacs)',irrevRxnIDs'],2);
matchRev = zeros(size(model.rxns));
matchRev(revReacs) = irrevRxnIDs;
matchRev(irrevRxnIDs) = rxnIDs(revReacs);

reacPosSet = false(numel(model.rxns),1);
reacorder = zeros(length(model.rxns),1);
%If a specific order is required (e.g. OptKnock assumes this ordering).
if orderReactions
    pos = 1;
    newMatchRev = zeros(size(model.rxns));
    for i = 1:size(reacPosSet,1)
        if reacPosSet(i)
            continue;
        end
        reacPosSet(i) = true;
        reacorder(pos) = i;
        irrev2rev(pos) = i;
        rev2irrev{i} = pos;                
        pos = pos + 1;
        if matchRev(i) ~= 0
            %Update the position vector, and the indicator vector.
            newMatchRev(pos-1) = pos;
            newMatchRev(pos) = pos -1;
            irrev2rev(pos) = i;
            rev2irrev{i} = [rev2irrev{i}, pos];
            reacorder(pos) = matchRev(i);
            pos = pos + 1;            
            reacPosSet(matchRev(i)) = true;
        else
            
        end
    end
    %Now, get the relevant fields for this models rxns again and reorder
    %them....
    fields = getModelFieldsForType(model,'rxns');
    nIrrevRxns = length(model.rxns);
    for i = 1:length(fields)
        cfield = fields{i};
        if strcmp(cfield,'C')
            %Reorder the columns only: their signs were set when they were
            %created.
            model.C = model.C(:,reacorder);
        elseif size(model.(cfield),1) == nIrrevRxns
            model.(cfield)(:,:) = model.(cfield)(reacorder,:);
        elseif size(model.(cfield),2) == nIrrevRxns
            model.(cfield)(:,:) = model.(cfield)(:,reacorder);
        end
    end
    matchRev = newMatchRev;
end

%Mark the model type.
modelIrrev = model;
modelIrrev.match = matchRev;
modelIrrev.reversibleModel = false;
end
