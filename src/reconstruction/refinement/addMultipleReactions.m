function newmodel = addMultipleReactions(model, rxnIDs, metList, Stoichiometries, varargin)
% Add multiple Reactions to the model. In contrast to addReaction, this
% function allows the addition of multiple reactions at once but requires
% all used metabolites to be already present in the model.
%
% USAGE:
%
%    newmodel = addMultipleReactions(model, rxnIDs, metList, Stoichiometries, varargin)
%
% INPUTS:
%    model:             The model to add the Metabolite batch to, with fields:
%
%                         * .mets - `m x 1` metabolite identifiers, used to
%                           locate the positions of `metList` in the model
%                         * .rxns - `n x 1` reaction identifiers, checked
%                           for duplicates against `rxnIDs` and extended
%                           with the newly added reaction IDs
%    rxnIDs:            The IDs of the reactions that shall be added (cell Array).
%                       IDs that are already IDs of reactions or extra
%                       variables (`evars`) in the model, and repeats of an
%                       ID within `rxnIDs`, are not added (see NOTE).
%    metList:           A list of metabolites for which stoichiometric coefficients are given
%    Stoichiometries:    A Stoichiometric matrix of dimension
%                       numel(metList) x numel(rxnID).
%
% OPTIONAL INPUTS:
%    varargin:          fieldName, Value pairs. The given fields will be set
%                       according to the values. Only defined COBRA fields may be
%                       used. The following fields will be ignored (as they
%                       are dependent on the existing model structure)
%                       
%                        - `S`:  this is being resolved by the metList/Stoichiometries combination
%                        - `rxnGeneMat`: This depends on the original model structure, and is thus nor considered.
%                       
%                       You can provide GPR rules in different ways to
%                       this function:
%
%                        - By providing a grRules array in the varargin
%                        - By providing a genes field in the varargin and a
%                          corresponding rules field
%                        - By providing a rules field, that directly refers
%                          to the genes in the model.
%
%                       Examples of parameters are:
%
%                        - 'rxnNames',{'RuBisCo','Transketloase'}
%                        - 'rxnKEGGID,{'R00024','R01641'}
%                        - 'lb',[0,-1000]
%                        - or any field name associated with reactions (except
%                          for S and rxnGeneMat) as defined in the COBRA
%                          Model field definitions.
%                       It is also possible to add a printout to the
%                       function by using the 'printLevel', 1 argument.
%                       
%
% OUTPUTS:
%
%    newmodel:     The model structure with the additional reactions.
%
% NOTE:
%    2026-11-30 (feature 20261130-122828-duplicate-rxn-ids): a reaction ID
%    that already exists in `model.rxns` or `model.evars`, or that is
%    repeated within `rxnIDs` (after its first occurrence), is skipped with a
%    warning (identifier `COBRA:addMultipleReactions:existingRxnIDs`). The
%    other reactions are added in their given order, each with its own column
%    of `Stoichiometries` and its own entries of the per-reaction options;
%    option values are still given for every element of `rxnIDs`. When every
%    ID is skipped, the model is returned unchanged. Before, such IDs were
%    added a second time after a warning, which left the model with two
%    reactions of the same ID.
%
%    2026-12-06 (feature 20261206-225119-add-rxns-rules-input): with a
%    `rules` input (with or without `genes`), the `grRules` and `rxnGeneMat`
%    entries of the new reactions are set from their rules, so that the
%    three agree and a gene knock-out (`deleteModelGenes`) reaches the new
%    reactions; a model without a `rules` field is accepted. Before, these
%    entries stayed empty, and a model without `rules` stopped with an error.
%    `grRules` and `rxnGeneMat` are updated when the model has them; they are
%    not created. An option given as a matrix now stops with its own message
%    (before: "Formatted arguments must be scalar.").
%
% EXAMPLE:
%
%    % To add the following reactions, with lower and upper bounds:
%    % ExA: A <-> ; ATob: A <-> B ; BToC: B <-> C
%    model = addMultipleReactions(model, {'ExA','ATob','BToC'}, {'A','b','c'}, [1 -1 0; 0,1,-1;0,0,1], 'lb', [-50,30,1], 'ub', [0,60,15])
%    % To add them with GPRs in text form:
%    % ExA: A <-> ; ATob: A <-> B ; BToC: B <-> C
%    model = addMultipleReactions(model, {'ExA','ATob','BToC'}, {'A','b','c'}, [1 -1 0; 0,1,-1;0,0,1], 'grRules', {'G1 or G2', 'G3 and G4',''})
%
%
%    % To add them with the same GPRs in logical format assuming that model.genes is {'G1';'G2';'G3';'G4'}:
%    % ExA: A <-> ; ATob: A <-> B ; BToC: B <-> C
%    model = addMultipleReactions(model, {'ExA','ATob','BToC'}, {'A','b','c'}, [1 -1 0; 0,1,-1;0,0,1], 'rules', {'x(1) | x(2)', 'x(3) and x(4)',''})
%    % To add them with the same GPRs in logical format without assuming anything for the model:
%    % ExA: A <-> ; ATob: A <-> B ; BToC: B <-> C
%    model = addMultipleReactions(model, {'ExA','ATob','BToC'}, {'A','b','c'}, [1 -1 0; 0,1,-1;0,0,1], 'rules', {'x(3) | x(2)', 'x(4) & x(1)',''}, 'genes', {'G4';'G2';'G1';'G3'})
%
%    % Print the above:
%    model = addMultipleReactions(model, {'ExA','ATob','BToC'}, {'A','b','c'}, [1 -1 0; 0,1,-1;0,0,1], 'printLevel', 1, 'rules', {'x(3) | x(2)', 'x(4) & x(1)',''}, 'genes', {'G4';'G2';'G1';'G3'})

[metPres,metPos] = ismember(metList,model.mets);
if any(metPos == 0)
    error('The following Metabolites are not part of the model:\n%s',strjoin(metList(metPos==0)));
end

% check rxnIDs
if ~iscell(rxnIDs)
    error('rxnIDs has to be a cell array of strings!')
end

if numel(unique(metList)) < numel(metList)
    error('Duplicate Metabolite ID detected.');
end

% Reaction IDs that are already IDs of reactions or extra variables in the
% model (checkIDsForTypeExist treats rxns and evars as one namespace), and
% later repeats of an ID within rxnIDs, are not added. The other reactions
% are added in their given order, with their own Stoichiometries columns and
% option values (keep is applied to both below).
nGivenRxns = numel(rxnIDs);
[~, existing] = checkIDsForTypeExist(model, rxnIDs, 'rxns');
[~, firstPos] = unique(rxnIDs, 'stable');
isFirst = false(size(rxnIDs));
isFirst(firstPos) = true;
isExisting = ismember(rxnIDs, existing);
keep = isFirst & ~isExisting;
if ~all(keep)
    if any(isExisting)
        warning('COBRA:addMultipleReactions:existingRxnIDs', ['The following reaction IDs are ' ...
            'already IDs of variables in the model and are not added:\n%s'], strjoin(existing, '\n'));
    end
    repeated = setdiff(unique(rxnIDs(~isFirst), 'stable'), existing, 'stable');
    if ~isempty(repeated)
        warning('COBRA:addMultipleReactions:existingRxnIDs', ['The following reaction IDs are ' ...
            'repeated in rxnIDs; only their first occurrence is added:\n%s'], strjoin(repeated, '\n'));
    end
    if ~any(keep)
        newmodel = model;
        return
    end
    rxnIDs = rxnIDs(keep);
    % a Stoichiometries matrix of the wrong width is left to the error below
    if size(Stoichiometries, 2) == nGivenRxns
        Stoichiometries = Stoichiometries(:, keep);
    end
end

printLevel = 0;

nRxns = numel(model.rxns);

%We extract those fields which are either associated with the rxns field
%(2nd or 3rd column contains 'rxns' in the definitions), and we also look up which fields are in the model and
%associated with the rxns field (from the sizes and definitions)
fieldDefs = getDefinedFieldProperties();
fieldDefs = fieldDefs(cellfun(@(x) strcmp(x,'rxns'), fieldDefs(:,2)) | cellfun(@(x) strcmp(x,'rxns'), fieldDefs(:,3)));
modelRxnFields = getModelFieldsForType(model,'rxns');
model.rxns= [model.rxns;columnVector(rxnIDs)];

for field = 1:2:numel(varargin)
    cfield = varargin{field};
    values = varargin{field+1};
    %Anything thats not a model field or not a specialised field is
    %ignored.
    if strcmp(cfield,'printLevel')
        printLevel = varargin{field+1};
        continue;
    end
    if any(ismember({'rules','genes'},cfield))
        continue; %Don't throw a warning here.
    end
    if any(ismember({'S','rxnGeneMat'},cfield)) || (~any(ismember(fieldDefs(:,1),cfield)) && ~any(ismember(modelRxnFields,cfield)))        
        warning('Field %s is excluded.',cfield);
        continue;
    end
    % if we reach this point we can transpose it savely
    values = columnVector(values);
    if any(size(values) ~= [nGivenRxns, 1])
        if size(values,2) ~=1
            error('The supplied field %s has dimension %ix%i. But should be a %ix1 vector',cfield,size(values,1),size(values,2),nGivenRxns);
        else
            error('The supplied field %s has %i elements but it should have %i elements, one for each element in rxnIDs.',cfield,numel(values),nGivenRxns);
        end
    end
    % only the values of the reactions that are added
    values = values(keep);
    if ~isfield(model,cfield)        
        model = createEmptyFields(model,cfield);
        model.(cfield)((end-numel(values)+1):end) = values;  
    else
        model.(cfield) = [model.(cfield);columnVector(values)];
    end       
end
newmodel = extendModelFieldsForType(model,'rxns','originalSize',nRxns);
%Now, we have extended the S matrix. So lets fill it.
newmodel.S(metPos,(nRxns+1):end) = Stoichiometries;


if isfield(model,'grRules') && ~any(ismember(varargin(1:2:end),'rules')) %There is a grRules field, and no Rules are provided.
    rulesToUpdate = ~cellfun(@isempty, model.grRules(nRxns+1:end));
    if any(rulesToUpdate)
        %We have non Empty grRules in the input. Parse them.
        newgrRules = nRxns + find(rulesToUpdate);
        for i = 1:numel(newgrRules)
            newmodel = changeGeneAssociation(newmodel,newmodel.rxns{newgrRules(i)},newmodel.grRules{newgrRules(i)});
        end
    end
end

if any(ismember(varargin(1:2:end),'rules'))
    %We have a rules field. First, reset any grRules
    if isfield(model,'grRules')
        newmodel.grRules(nRxns+1:end) = {''};
    end
    %Now, we have to check, if there is a gene list provided:
    if any(ismember(varargin(1:2:end),'genes'))
        %If genes are provided, we have to A: find the overlap, be
        %merge the genes and C adjust the rules.
        nGenes = length(newmodel.genes);
        genePos = 2 * find(ismember(varargin(1:2:end),'genes'));
        rulesPos = 2 * find(ismember(varargin(1:2:end),'rules'));
        genes = varargin{genePos};
        rules = varargin{rulesPos};
        if ~any(size(rules) == nGivenRxns) %something must fit
            error('Size of field rules does not fit to the rxnList size');
        end
        rules = rules(keep);
        %Find all genes (and their positions) which are already in the model.
        [genePres,genePos] = ismember(genes,newmodel.genes);
        additionalGenes = sum(~genePres);
        newmodel = addGenes(newmodel,genes(~genePres));
        genePos(~genePres) = nGenes+(1:additionalGenes);
        %now, replace the ids.
        genePos = cellfun(@(x) strcat('x(', num2str(x),')'), num2cell(genePos),'Uniformoutput',false);
        rules = regexprep(rules,'x\(([0-9]+)\)','${genePos{str2num($1)}}');
        newmodel.rules(nRxns+1:length(newmodel.rxns)) = rules;
    else
        rulesPos = 2 * find(ismember(varargin(1:2:end),'rules'));
        if ~isfield(newmodel,'rules') %If rules does not exist, create it.
            newmodel = generateRules(newmodel);
        end
        if ~any(size(varargin{rulesPos}) == nGivenRxns) %something must fit
            error('Size of field rules does not fit to the rxnList size');
        end
        rules = varargin{rulesPos};
        newmodel.rules((nRxns+1):end) = columnVector(rules(keep));
    end
    
    %Update the corresponding grRules fields and rxnGeneMat fields.
    %create the grRules
    rulesToUpdate = nRxns + find(~cellfun(@isempty, newmodel.rules(nRxns+1:end)));
    if ~isempty(rulesToUpdate)
        if isfield(newmodel,'grRules')
            cGrRules = newmodel.rules(nRxns+1:end);
            cGrRules = strrep(cGrRules,'|','or');
            cGrRules = strrep(cGrRules,'&','and');
            cGrRules = regexprep(cGrRules,'x\(([0-9]+)\)','${newmodel.genes{str2num($1)}}');
            newmodel.grRules(nRxns+1:end) = cGrRules;
        end
        %Also update the rxnGeneMat, if present
        if isfield(model,'rxnGeneMat')
            nGenes = length(newmodel.genes);
            for i = 1:numel(rulesToUpdate)
                assoc = false(1,nGenes);
                %get all gene positions
                pos = regexp(newmodel.rules{rulesToUpdate(i)},'x\((?<pos>[0-9]+)\)','names');
                genePos = cellfun(@str2num, {pos.pos});
                assoc(genePos) = true;
                if ~issparse(newmodel.rxnGeneMat)
                    newmodel.rxnGeneMat=sparse(newmodel.rxnGeneMat);
                end
                newmodel.rxnGeneMat(rulesToUpdate(i),:) = sparse(assoc);
            end
        end
    end

end
if printLevel > 0
    fprintf('addMultipleReactions: Adding the following reactions to the model:\n');
    printRxnFormula(newmodel,rxnIDs);
end
end
