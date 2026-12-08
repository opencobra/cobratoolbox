function varargout = loadBiGGModel(model_ids, format, multichoice)
% Downloads and loads one or more models from the BiGG database
% (https://bigg.bio)
%
% USAGE:
%
%    varargout = loadBiGGModel(model_ids, format, multichoice)
%
% OPTIONAL INPUTS:
%    model_ids:      The BiGG ID(s) of the model(s). If no ID is provided (either empty or no arguments) a gui
%                    will ask for the model to load.
%    format:         The layout of the returned model. Either 'sbml' or ('mat').
%                    Default('mat')
%    multichoice:    Whether multiple models can be loaded if no ids are
%                    given. (Default: true)
% OUTPUT:
%    varargout:     The models in the order of the selected ids. If
%                   multiple models are selected in the dialog, a struct
%                   is provided with the models being fields of that
%                   struct.
%
% EXAMPLES:
%
%    1) Load a specific model in the layout of the BiGG Database mat file
%           model = loadBiGGModel('e_coli_core');
%
%    2) Load several models from the BiGG database at once
%           [model1, model2, ... = loadBiGGModel({'bigg_id1','bigg_id2',...});
%
%    3) Load model as read from the BiGG database sbml files
%           model = loadBiGGModel('iJR904','sbml');
%
% NOTE:
%    Feature 20261201-132830-bigg-bio-api, 2026-12-01: BiGG moved from
%    bigg.ucsd.edu, whose data has not been updated since 2019, to
%    https://bigg.bio (BiGG 2026), which offers its models as SBML but no
%    longer as mat files. Both formats now download the SBML file:
%
%      * 'mat' converts the model to the layout of the old mat download: the
%        same fields, in the same order, with the same classes (grRules and
%        rxnGeneMat are built from the rules, and a field the file lacks gets
%        its default), and description '<id>.mat'.
%      * 'sbml' returns the model as read from the SBML file, with geneNames
%        without the 'G_' prefix of BiGG 2026. The old SBML files carried
%        annotation fields (KEGG, ChEBI, MetaNetX, SEED, EC numbers, ...)
%        that BiGG 2026's files do not, so these fields are not returned.
%
%    In both formats the IDs are written as before: BiGG 2026 marks the
%    reactions and metabolites that are specific to a model with the prefix
%    '__<id>__', which is removed, and metabolites are 'name_c' ('mat') or
%    'name[c]' ('sbml'). If two IDs become equal once the prefix is removed,
%    the model's own entity keeps the ID (its meaning in the old download)
%    and the other takes its BiGG 2026 ID from metisbiggrID or rxnisbiggrID,
%    with the warning COBRA:loadBiGGModel:renamedIDs (for example
%    1tdecg3p_p -> 1tdecg3p_p:-1 in iJO1366). If the IDs are still equal,
%    which happens for colliding reactions, the call stops with the error
%    COBRA:loadBiGGModel:duplicateIDs.
%
%    The models are BiGG 2026's data, so they can differ from earlier
%    downloads: some reaction and metabolite IDs were renamed or merged,
%    metabolite charges follow new charge states, and some reactions are
%    written in the opposite direction with their bounds flipped. 14 models
%    of the old site are no longer in BiGG: Recon3D, iCHOv1, iCHOv1_DG44,
%    iEKO11_1354, iHN637, iIS312 and its three stage models, iLJ478,
%    iMM1415, iRC1080, iUMNK88_1353 and iYS1720.
%
% .. Authors:
%       - Thomas Pfau Sep 2017

BIGG_FolderName = tempname;
mkdir(BIGG_FolderName);
finishup = onCleanup(@() rmdir(BIGG_FolderName,'s'));
if ~exist('format','var')
    format = 'mat';
end

if ~exist('multichoice','var')
    multichoice = true;
end

if multichoice
    selectionMode = 'multichoice';
else
    selectionMode = 'single';
end

if strcmp(format,'sbml')
    format = 'xml';
end
if ~any(strcmp(format, {'mat', 'xml'}))
    error('COBRA:loadBiGGModel:unknownFormat', ...
        'loadBiGGModel: the format must be ''mat'' or ''sbml''.');
end

%Do not create a struct for multiple ids
structout = false;
modelfiles = {};
listURL = 'https://bigg.bio/api/v3/models';
modelOptions = webread(listURL);
if ~isstruct(modelOptions) || ~isfield(modelOptions, 'data')
    error('COBRA:loadBiGGModel:unexpectedResponse', ...
        'loadBiGGModel: the response from %s is not a list of models.', listURL);
end
modelOptions = modelOptions.data;
modelIDs = {modelOptions.model__bigg_id}';
organisms = {modelOptions.model__organism};
organisms(cellfun(@isempty, organisms)) = {''};
if nargin == 0 || isempty(model_ids)
    orgNames = cellfun(@(x,y) strcat(x,' [',y,']'), organisms, modelIDs', 'UniformOutput',0)' ;
    [sortedNames, order] = sort(orgNames);
    maxNameSize = max(cellfun(@numel,orgNames));
    if usejava('desktop')
        [s,v] = listdlg('Name','Model Selection','PromptString','Select Model(s) to download','SelectionMode',selectionMode, ...
                    'OKString','Load', 'ListString', sortedNames, 'ListSize', [maxNameSize*7,160] );
    else
        for i = 1:numel(sortedNames)
            fprintf('%i: %s\n',i,sortedNames{i});
        end
        s = input(['Please select a model (e.g. type 3 for ' sortedNames{3} '):'],'s');
        s = str2num(s);
    end
    model_ids = modelIDs(order(s));
    if numel(model_ids) > 1
        structout = true;
    end
else
    if ~iscell(model_ids)
        model_ids = {model_ids};
    end
    present = ismember(model_ids,modelIDs);
    if any(~present)
        nonpresent = model_ids(~present);
        model_ids = model_ids(present);
        fprintf('Could not find the following model ids in BiGG:\n');
        for i = 1:numel(nonpresent)
            fprintf('%s\n',nonpresent{i});
        end
    end
end

%If nothing is selected return nothing.
if numel(model_ids) == 0
       warning('No model selected.')
       varargout = {};
       return
end
varargout = cell(numel(model_ids),1);
for i = 1:numel(model_ids)
    % BiGG 2026 offers SBML only: download it, read it, and convert it to the requested layout
    filename = [BIGG_FolderName filesep model_ids{i} '.xml.gz'];
    url = ['https://bigg.bio/static/models/models/' model_ids{i} '.biggr.sbml.gz'];
    websave(filename,url);
    gunzip(filename, BIGG_FolderName);
    model = readCbModel([BIGG_FolderName filesep model_ids{i} '.xml']);
    varargout{i} = convertBiGGModel(model, model_ids{i}, format);
end

if structout
    outstruct = struct();
    for i = 1:numel(model_ids)
        fieldID = regexprep(model_ids{i},'[^a-zA-Z0-9_]','');
        if isempty(regexp(fieldID,'^[a-zA-Z]'))
            fieldID = ['M_' fieldID];
        end
        outstruct.(fieldID) = varargout{i};
    end
    varargout = {outstruct};
end
end


function model = convertBiGGModel(model, modelID, format)
% Converts a model read from a BiGG 2026 SBML file to the layout of the old BiGG download: 'mat'
% for the mat file, 'xml' for the SBML file.
prefix = ['__' modelID '__'];

% reactions: remove the prefix, which can also be inside an ID (EX___<id>__a_e)
hadPrefix = contains(model.rxns, prefix);
model.rxns = strrep(model.rxns, prefix, '');
biggIDs = {};
if isfield(model, 'rxnisbiggrID')
    biggIDs = strrep(model.rxnisbiggrID, prefix, '');
end
[model.rxns, renamedRxns] = resolveCollisions(model.rxns, hadPrefix, biggIDs, @(id, k) id, modelID);

% metabolites: 'name[c]' or 'name_c[c]' (with or without the prefix) -> 'name_c'
hadPrefix = contains(model.mets, prefix);
parts = regexp(strrep(model.mets, prefix, ''), '^(.*)\[([^\]]+)\]$', 'tokens', 'once');
names = cellfun(@(p) p{1}, parts, 'UniformOutput', false);
comps = cellfun(@(p) p{2}, parts, 'UniformOutput', false);
noSuffix = ~cellfun(@(n, c) endsWith(n, ['_' c]), names, comps);
names(noSuffix) = strcat(names(noSuffix), '_', comps(noSuffix));
if strcmp(format, 'mat')
    % 'name_c', and a BiGG ID 'name_c:-1' as it is
    metStyle = @(id, k) id;
else
    % 'name[c]', and a BiGG ID 'name_c:-1' as 'name:-1[c]'
    metStyle = @(id, k) [regexprep(id, ['_' regexptranslate('escape', comps{k}) '(?=:|$)'], '', 'once') '[' comps{k} ']'];
end
names = cellfun(metStyle, names, num2cell(1:numel(names))', 'UniformOutput', false);
biggIDs = {};
if isfield(model, 'metisbiggrID')
    biggIDs = strrep(model.metisbiggrID, prefix, '');
end
[model.mets, renamedMets] = resolveCollisions(names, hadPrefix, biggIDs, metStyle, modelID);

renamed = [renamedRxns; renamedMets];
if ~isempty(renamed)
    warning('COBRA:loadBiGGModel:renamedIDs', ...
        ['loadBiGGModel: these IDs of %s would be equal once the BiGG prefix ''%s'' is removed. ', ...
        'The model''s own entity keeps the ID, and the other takes its BiGG ID: %s'], ...
        modelID, prefix, strjoin(renamed', ', '));
end

if strcmp(format, 'xml')
    if isfield(model, 'geneNames')
        model.geneNames = regexprep(model.geneNames, '^G_', '');
    end
    return
end

% the old mat layout: grRules and rxnGeneMat from the rules, and defaults for a missing field
model = creategrRulesField(model);
model = buildRxnGeneMat(model);
nRxns = numel(model.rxns);
nMets = numel(model.mets);
defaults = {'c', zeros(nRxns, 1); 'metCharges', NaN(nMets, 1); ...
    'metFormulas', repmat({''}, nMets, 1); 'metNames', repmat({''}, nMets, 1); ...
    'rxnNames', repmat({''}, nRxns, 1); 'subSystems', repmat({''}, nRxns, 1)};
for k = 1:size(defaults, 1)
    if ~isfield(model, defaults{k, 1})
        model.(defaults{k, 1}) = defaults{k, 2};
    end
end
% one subsystem per reaction, as a character array (several are joined with ';')
isList = cellfun(@iscell, model.subSystems);
model.subSystems(isList) = cellfun(@(s) strjoin(s, ';'), model.subSystems(isList), 'UniformOutput', false);
model.description = [modelID '.mat'];
model.modelID = modelID;
oldFields = {'S'; 'mets'; 'b'; 'csense'; 'rxns'; 'lb'; 'ub'; 'c'; 'osenseStr'; 'genes'; 'rules'; ...
    'metCharges'; 'metFormulas'; 'metNames'; 'grRules'; 'rxnGeneMat'; 'rxnNames'; 'subSystems'; ...
    'description'; 'modelID'};
model = rmfield(model, setdiff(fieldnames(model), oldFields));
model = orderfields(model, oldFields);
end


function [ids, renamed] = resolveCollisions(ids, hadPrefix, biggIDs, style, modelID)
% IDs that are equal once the prefix is removed: the entity that had the prefix keeps the ID, the
% others take their BiGG ID (in the format's style). Stops if an ID is still not unique.
renamed = cell(0, 1);
[~, ~, group] = unique(ids);
counts = accumarray(group(:), 1);
toRename = find(counts(group) > 1 & ~hadPrefix(:));
if ~isempty(toRename) && ~isempty(biggIDs) && all(~cellfun(@isempty, biggIDs(toRename)))
    newIDs = cellfun(style, biggIDs(toRename), num2cell(toRename), 'UniformOutput', false);
    renamed = strcat(ids(toRename), {' -> '}, newIDs);
    ids(toRename) = newIDs;
end
[uniqueIDs, ~, group] = unique(ids);
counts = accumarray(group(:), 1);
if any(counts > 1)
    error('COBRA:loadBiGGModel:duplicateIDs', ...
        'loadBiGGModel: these IDs of %s are not unique once the BiGG prefix is removed: %s', ...
        modelID, strjoin(uniqueIDs(counts > 1)', ', '));
end
end
