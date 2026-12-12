% The COBRAToolbox: testloadBiGGModel.m
%
% Purpose:
%     - tests how the models are selected and converted, without a network: the BiGG service
%       (webread, websave) and the prompt (input, listdlg) are replaced by test doubles in a
%       temporary folder, which is on the path for that section only. The fake service answers
%       in the format of the BiGG 2026 site (bigg.bio) and hands out gzipped SBML files written
%       by this test, whose IDs carry the new '__<model>__' prefix and include two metabolites
%       that collide once the prefix is removed.
%     - reads models from BiGG and compares them with the distributed copies of the old
%       downloads: the layout (fields, their order and classes, sizes, ID style) and the FBA
%       results.
%
% Function under test:
%     src/base/io/BiGG/loadBiGGModel.m
%
% Coverage exemptions:
%     Lines 113-114: GUI, the selection dialog of a desktop session. Headless, as in CI, the
%     function asks through input instead.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Thomas Pfau
%     - Coverage completed by feature 20261104-115314-test-coverage-100, 2026-11-04.
%     - Feature 20261201-132830-bigg-bio-api, 2026-12-01: BiGG moved to bigg.bio. The test
%       doubles answer in the new formats, the conversion to the old layouts is tested, and the
%       network section compares layout and FBA instead of requiring identical models.
%

global CBTDIR
global CBT_MISSING_REQUIREMENTS_ERROR_ID

%Check the requirements (a LP solver is necessary)
solverPkgs = prepareTest('needsLP',true,'requireOneSolverOf',{'gurobi','ibm_cplex','glpk','mosek','quadMinos'});

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testLoadBiGGModel.m'));
cd(fileDir);

%% Selecting and converting models, with a fake BiGG service holding four models
doubleFolder = tempname;
mkdir(doubleFolder);
filesFolder = [doubleFolder filesep 'files'];
mkdir(filesFolder);

% the files the fake service hands out: the same small model for every id, with that id in the
% prefix; modelDup has the colliding pair but no BiGG IDs to resolve it
for servedID = {'modelA', 'modelB', '3modelC'}
    writeServedModel(filesFolder, servedID{1}, true);
end
writeServedModel(filesFolder, 'modelDup', false);
% the IDs of the served model once the prefix is removed (old .mat style)
serverRxns = {'R1'; 'R2'; 'EX_a_e'; 'RX1'; 'RX2'};

% the list, in the format of the new site; 3modelC has no organism
newList = struct('model__bigg_id', {'modelB', 'modelA', '3modelC', 'modelDup'}, ...
                 'model__organism', {'Beta', 'Alpha', [], 'Delta'}, ...
                 'modelcollection__bigg_id', {'modelB', 'modelA', '3modelC', 'modelDup'}, ...
                 'modelcount__metabolite_count', {5, 5, 5, 5}, ...
                 'modelcount__reaction_count', {5, 5, 5, 5}, ...
                 'modelcount__gene_count', {2, 2, 2, 2})';
response = struct('recordsTotal', 4, 'recordsFiltered', 4, 'data', newList);
responseFile = [doubleFolder filesep 'response.mat'];
save(responseFile, 'response');

fid = fopen([doubleFolder filesep 'webread.m'], 'w');
fprintf(fid, 'function data = webread(url)\n');
fprintf(fid, 'assert(strcmp(url, ''https://bigg.bio/api/v3/models''));\n');
fprintf(fid, 'saved = load([fileparts(mfilename(''fullpath'')) filesep ''response.mat'']);\n');
fprintf(fid, 'data = saved.response;\n');
fprintf(fid, 'end\n');
fclose(fid);
fid = fopen([doubleFolder filesep 'websave.m'], 'w');
fprintf(fid, 'function fileName = websave(fileName, url)\n');
fprintf(fid, 'servedID = regexp(url, ''^https://bigg\\.bio/static/models/models/(.+)\\.biggr\\.sbml\\.gz$'', ''tokens'', ''once'');\n');
fprintf(fid, 'copyfile([''%s'' filesep servedID{1} ''.xml.gz''], fileName);\n', filesFolder);
fprintf(fid, 'end\n');
fclose(fid);

% the prompt and the dialog both answer: the first three models. They have their own folder
% because MATLAB warns about the input double whenever the path is searched.
promptFolder = [doubleFolder filesep 'prompt'];
mkdir(promptFolder);
fid = fopen([promptFolder filesep 'input.m'], 'w');
fprintf(fid, 'function answer = input(prompt, varargin)\nanswer = ''[1 2 3]'';\nend\n');
fclose(fid);
fid = fopen([promptFolder filesep 'listdlg.m'], 'w');
fprintf(fid, 'function [selection, ok] = listdlg(varargin)\nselection = [1 2 3];\nok = 1;\nend\n');
fclose(fid);

oldMatFields = {'S'; 'mets'; 'b'; 'csense'; 'rxns'; 'lb'; 'ub'; 'c'; 'osenseStr'; 'genes'; 'rules'; ...
    'metCharges'; 'metFormulas'; 'metNames'; 'grRules'; 'rxnGeneMat'; 'rxnNames'; 'subSystems'; ...
    'description'; 'modelID'};

addpath(doubleFolder);
clear loadBiGGModel webread websave
try
    % the default format is mat
    lastwarn('');
    loadedModel = loadBiGGModel('modelA');
    assert(isequal(loadedModel.rxns, serverRxns));

    % the layout of the old .mat download: its fields, in its order, with its classes
    assert(isequal(fieldnames(loadedModel), oldMatFields));
    assert(isnumeric(loadedModel.S) && isnumeric(loadedModel.b) && isnumeric(loadedModel.c) ...
        && isnumeric(loadedModel.lb) && isnumeric(loadedModel.ub) && isnumeric(loadedModel.metCharges));
    assert(ischar(loadedModel.csense) && ischar(loadedModel.osenseStr) ...
        && ischar(loadedModel.description) && ischar(loadedModel.modelID));
    for field = {'mets', 'rxns', 'genes', 'rules', 'metFormulas', 'metNames', 'grRules', 'rxnNames', 'subSystems'}
        assert(iscell(loadedModel.(field{1})) && all(cellfun(@ischar, loadedModel.(field{1}))));
    end
    % metabolites in the old style, the prefix removed, and the collision resolved: the model's
    % own x keeps the ID, the universal x takes its BiGG ID, with a warning
    assert(isequal(sort(loadedModel.mets), sort({'a_c'; 'x_c'; 'a_e'; 'b_c'; 'x_c:-1'})));
    assert(strcmp(loadedModel.metFormulas{strcmp(loadedModel.mets, 'x_c')}, 'C17H33O7P'));
    assert(strcmp(loadedModel.metFormulas{strcmp(loadedModel.mets, 'x_c:-1')}, 'C20H40O9P'));
    [warnMessage, warnID] = lastwarn();
    assert(strcmp(warnID, 'COBRA:loadBiGGModel:renamedIDs'));
    assert(contains(warnMessage, 'x_c -> x_c:-1'));
    % the fields the old download had and the SBML file lacks
    % (brackets and spacing follow the rules field, as in the old downloads: '( b0351 or b1241 )')
    assert(isequal(regexprep(loadedModel.grRules{1}, '[()\s]', ''), 'g1andg2'));
    assert(all(cellfun(@isempty, loadedModel.grRules(2:end))));
    assert(issparse(loadedModel.rxnGeneMat) && isequal(size(loadedModel.rxnGeneMat), [5 2]));
    assert(isequal(full(loadedModel.rxnGeneMat), [1 1; 0 0; 0 0; 0 0; 0 0]));
    assert(strcmp(loadedModel.description, 'modelA.mat'));
    assert(strcmp(loadedModel.modelID, 'modelA'));
    assert(isequal(loadedModel.c, zeros(5, 1)));
    assert(all(isnan(loadedModel.metCharges)));
    assert(all(cellfun(@isempty, loadedModel.subSystems)));
    % the network is the one in the file: only IDs and layout change
    rawFile = [doubleFolder filesep 'raw' filesep 'modelA.xml'];
    gunzip([filesFolder filesep 'modelA.xml.gz'], fileparts(rawFile));
    rawModel = readCbModel(rawFile);
    assert(isequal(loadedModel.S, rawModel.S));
    assert(isequal(loadedModel.lb, rawModel.lb) && isequal(loadedModel.ub, rawModel.ub));
    assert(isequal(loadedModel.rules, rawModel.rules));

    % readCbModel with the 'BiGG' type gives the same model (isequaln: missing charges are NaN)
    assert(isequaln(readCbModel('modelA', 'fileType', 'BiGG'), loadedModel));

    % the sbml format: the model as read, with the IDs in the old SBML style
    sbmlModel = loadBiGGModel('modelA', 'sbml');
    assert(isequal(sbmlModel.rxns, serverRxns));
    assert(isequal(sort(sbmlModel.mets), sort({'a[c]'; 'x[c]'; 'a[e]'; 'b[c]'; 'x:-1[c]'})));
    assert(strcmp(sbmlModel.metFormulas{strcmp(sbmlModel.mets, 'x[c]')}, 'C17H33O7P'));
    assert(isequal(sbmlModel.geneNames, {'g1'; 'g2'}));
    assert(strcmp(sbmlModel.description, 'modelA.xml'));
    assert(~isfield(sbmlModel, 'grRules') || numel(sbmlModel.grRules) == 5);
    assert(isequaln(readCbModel('modelA', 'fileType', 'BiGGSBML'), sbmlModel));

    % an unknown id is reported and skipped, the known ids are still loaded
    capturedOutput = evalc('loadedModel = loadBiGGModel({''modelB'', ''unknownId''});');
    assert(contains(capturedOutput, 'Could not find the following model ids in BiGG'));
    assert(contains(capturedOutput, 'unknownId'));
    assert(isequal(loadedModel.rxns, serverRxns));

    % nothing is left to load: a warning, and no output
    lastwarn('');
    loadBiGGModel('unknownId');
    assert(strcmp(lastwarn, 'No model selected.'));

    % without an id the user selects: several models come back as one struct, and a field
    % name cannot start with a digit
    addpath(promptFolder);
    selectedModels = loadBiGGModel();
    rmpath(promptFolder);
    assert(isequal(sort(fieldnames(selectedModels)), {'M_3modelC'; 'modelA'; 'modelB'}));
    assert(isequal(selectedModels.M_3modelC.rxns, serverRxns));

    % errors: a format the site does not offer, IDs that still collide, and a list that is not
    % a model list
    errorCases = {@() loadBiGGModel('modelA', 'json'), 'COBRA:loadBiGGModel:unknownFormat'; ...
                  @() loadBiGGModel('modelDup'), 'COBRA:loadBiGGModel:duplicateIDs'};
    for k = 1:size(errorCases, 1)
        try
            errorCases{k, 1}();
            error('testLoadBiGGModel:noError', 'loadBiGGModel did not stop: %s', errorCases{k, 2});
        catch ME
            assert(strcmp(ME.identifier, errorCases{k, 2}));
        end
    end
    response = '<html><title>404: Not Found</title></html>';
    save(responseFile, 'response');
    try
        loadBiGGModel('modelA');
        error('testLoadBiGGModel:noError', 'loadBiGGModel did not stop on an unexpected response');
    catch ME
        assert(strcmp(ME.identifier, 'COBRA:loadBiGGModel:unexpectedResponse'));
        assert(contains(ME.message, 'https://bigg.bio/api/v3/models'));
    end
catch ME
    rmpath(doubleFolder);
    if contains(path, promptFolder)
        rmpath(promptFolder);
    end
    clear input listdlg webread websave
    rmdir(doubleFolder, 's');
    rethrow(ME);
end
rmpath(doubleFolder);
clear input listdlg webread websave
rmdir(doubleFolder, 's');

%% The real BiGG database
prepareTest('needsWebAddress', 'https://bigg.bio/api/v3/models', 'needsWebRead', true);

% initialize the test
cd([CBTDIR, filesep, 'test', filesep, 'models']);

% Until 2026-12-01 this section required the BiGG download to be identical (isSameCobraModel)
% to the distributed copy of the old download. BiGG moved to bigg.bio (BiGG 2026), whose models
% differ in content from the old downloads: some reaction and metabolite IDs, metabolite charges
% and reaction directions (specs/20261201-132830-bigg-bio-api/research.md, R4 and R7). The
% maintainer chose on 2026-12-01 to keep the old layout with the new data, so the section
% compares the layout and the FBA results instead.

% Models: FileName of local file, model ID, format and readCbModel type for BiGG, along with
% the recorded FBA Min and Max value (NaN: compared with the local file only).
modelArr = {'iIT341.xml','iIT341','sbml','BiGGSBML',0,0.692812693473487;...
    'iJO1366.mat','iJO1366','mat','BiGG',NaN,NaN};

% set the tolerance
tol = 1e-6;

tested = false;

%loop through the models
for i = 1:size(modelArr,1)
    % output a line before launching the test for model i
    fprintf('   Testing %s ...\n', modelArr{i,2});

    % the distributed copy of the old download
    model1 = getDistributedModel(modelArr{i,1});
    try
        model2 = loadBiGGModel(modelArr{i,2},modelArr{i,3});
        tested = true;
    catch ME
        if strcmp(ME.identifier,'MATLAB:webservices:Timeout')
            %Could not load the model, skip.
            continue;
        end
        rethrow(ME);
    end

    % the model loaded through readCbModel is the same
    model3 = readCbModel(modelArr{i,2},'fileType',modelArr{i,4});
    assert(isequaln(model2, model3));

    % the layout of the old download
    if strcmp(modelArr{i,3}, 'mat')
        assert(isequal(fieldnames(model2), fieldnames(model1)));
        for field = fieldnames(model1)'
            assert(strcmp(class(model2.(field{1})), class(model1.(field{1}))));
            assert(issparse(model2.(field{1})) == issparse(model1.(field{1})));
        end
    end
    assert(numel(model2.rxns) == numel(model1.rxns));
    assert(numel(model2.mets) == numel(model1.mets));
    assert(numel(model2.genes) == numel(model1.genes));
    assert(~any(contains([model2.rxns; model2.mets], ['__' modelArr{i,2} '__'])));
    assert(numel(unique(model2.rxns)) == numel(model2.rxns));
    assert(numel(unique(model2.mets)) == numel(model2.mets));
    if strcmp(modelArr{i,3}, 'sbml')
        % the old SBML style: metabolites as id[compartment]
        assert(all(~cellfun(@isempty, regexp(model2.mets, '^[^\[]+\[[^\]]+\]$', 'once'))));
    end

    for k = 1:length(solverPkgs.LP)
        fprintf(' -- Running testLoadBiGGModel using the solver interface: %s ... ', solverPkgs.LP{k});
        changeCobraSolver(solverPkgs.LP{k}, 'LP', 0);

        for sense = {'max', 'min'}
            % the old download gives the reference value
            FBA1 = optimizeCbModel(model1, sense{1});
            FBA = optimizeCbModel(model2, sense{1});

            assert(FBA.stat == 1);
            assert(abs(FBA.f - FBA1.f) < tol);
            assert(norm(model2.S * FBA.x) < tol);
        end
        if ~isnan(modelArr{i,5})
            % and the values recorded for the old download
            FBA = optimizeCbModel(model2, 'max');
            assert(abs(FBA.f - modelArr{i,6}) < tol);
            FBA = optimizeCbModel(model2, 'min');
            assert(abs(FBA.f - modelArr{i,5}) < tol);
        end

        % print a line for success of loop i
        fprintf(' Done.\n');
    end
end
%This should only ever happen, if the BiGG db could not be contacted.
if ~tested
    error(CBT_MISSING_REQUIREMENTS_ERROR_ID,'Could not connect to BiGG Database');
end
% change the directory
cd(currentDir)

function writeServedModel(folder, servedID, withBiggIDs)
% Writes [folder filesep servedID '.xml.gz']: a small model as the BiGG 2026 site serves it.
% The model's own reactions and metabolites carry the prefix '__<servedID>__', also inside an
% exchange reaction's ID; x[c] (universal) and the model's own x[c] collide once the prefix is
% removed. With withBiggIDs, the metabolites carry their BiGG IDs (metisbiggrID), which resolve
% the collision.
prefix = ['__' servedID '__'];
model = createModel({[prefix 'R1']; 'R2'; ['EX_' prefix 'a_e']; 'RX1'; [prefix 'RX2']}, ...
    {'r1'; 'r2'; 'ex'; 'rx1'; 'rx2'}, ...
    {[prefix 'a[c] -> b[c]']; 'b[c] -> a[e]'; 'a[e] <=> '; 'b[c] -> x[c]'; ['b[c] -> ' prefix 'x[c]']}, ...
    'printLevel', 0);
model = changeGeneAssociation(model, [prefix 'R1'], 'g1 and g2');
model.geneNames = strcat('G_', model.genes);
model.metFormulas = repmat({'C1'}, numel(model.mets), 1);
model.metFormulas{strcmp(model.mets, 'x[c]')} = 'C20H40O9P';
model.metFormulas{strcmp(model.mets, [prefix 'x[c]'])} = 'C17H33O7P';
if withBiggIDs
    model.metisbiggrID = strcat(regexprep(model.mets, '\[(\w+)\]$', '_$1'), ':0');
    model.metisbiggrID{strcmp(model.mets, 'x[c]')} = 'x_c:-1';
end
xmlFile = [folder filesep servedID '.xml'];
writeCbModel(model, 'format', 'sbml', 'fileName', xmlFile);
gzip(xmlFile);
delete(xmlFile);
end
