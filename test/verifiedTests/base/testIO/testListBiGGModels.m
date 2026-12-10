% The COBRAToolbox: testListBiGGModels.m
%
% Purpose:
%     - tests listBiGGModels. Without a network, the BiGG service (webread) is replaced by a test
%       double that answers in the format of the BiGG 2026 site (bigg.bio): the output keeps the
%       old layout (results_count, and results with metabolite_count, organism, bigg_id,
%       gene_count and reaction_count), a missing value becomes null, and an unexpected response
%       stops with an error. With a network, the real list is read.
%
% Function under test:
%     src/base/io/BiGG/listBiGGModels.m
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Jacek Wachowiak
%     - Feature 20261201-132830-bigg-bio-api, 2026-12-01: BiGG moved to bigg.bio. Added the
%       sections without a network; the network check uses the new address. The branch for
%       MATLAB releases before 2016b was removed, because 2016b is the oldest supported release.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testListBiGGModels'));
cd(fileDir);

%% Without a network: a fake BiGG service that returns the response saved next to it
doubleFolder = tempname;
mkdir(doubleFolder);
responseFile = [doubleFolder filesep 'response.mat'];
fid = fopen([doubleFolder filesep 'webread.m'], 'w');
fprintf(fid, 'function data = webread(url)\nsaved = load([fileparts(mfilename(''fullpath'')) filesep ''response.mat'']);\ndata = saved.response;\nend\n');
fclose(fid);

% two models in the format of the new list; the second has no organism and no counts
newList = struct('model__bigg_id', {'e_coli_core', 'modelX'}, ...
                 'model__organism', {'Escherichia coli str. K-12 substr. MG1655', []}, ...
                 'modelcollection__bigg_id', {'e_coli_core', 'modelX'}, ...
                 'modelcount__metabolite_count', {72, []}, ...
                 'modelcount__reaction_count', {95, []}, ...
                 'modelcount__gene_count', {137, []});

addpath(doubleFolder);
clear webread
try
    response = struct('recordsTotal', 2, 'recordsFiltered', 2, 'data', newList');
    save(responseFile, 'response');
    str = listBiGGModels();
    assert(ischar(str));
    data = jsondecode(str);
    % the old layout, in the old order
    assert(isequal(fieldnames(data), {'results_count'; 'results'}));
    assert(data.results_count == 2);
    assert(numel(data.results) == data.results_count);
    assert(isequal(fieldnames(data.results), {'metabolite_count'; 'organism'; 'bigg_id'; 'gene_count'; 'reaction_count'}));
    assert(strcmp(data.results(1).bigg_id, 'e_coli_core'));
    assert(strcmp(data.results(1).organism, 'Escherichia coli str. K-12 substr. MG1655'));
    assert(data.results(1).metabolite_count == 72);
    assert(data.results(1).reaction_count == 95);
    assert(data.results(1).gene_count == 137);
    % a missing value is written as null, as in the old list
    assert(strcmp(data.results(2).bigg_id, 'modelX'));
    assert(isempty(data.results(2).organism) && isempty(data.results(2).metabolite_count));
    assert(contains(str, '"organism":null'));

    % a single model still gives a list of results
    response = struct('recordsTotal', 1, 'recordsFiltered', 1, 'data', newList(1));
    save(responseFile, 'response');
    data = jsondecode(listBiGGModels());
    assert(data.results_count == 1 && strcmp(data.results(1).bigg_id, 'e_coli_core'));

    % an HTML page, or a struct without a data field, is not a model list
    for unexpected = {'<html><title>404: Not Found</title></html>', struct('results', 1)}
        response = unexpected{1};
        save(responseFile, 'response');
        try
            listBiGGModels();
            error('testListBiGGModels:noError', 'listBiGGModels did not stop on an unexpected response');
        catch ME
            assert(strcmp(ME.identifier, 'COBRA:listBiGGModels:unexpectedResponse'));
            assert(contains(ME.message, 'https://bigg.bio/api/v3/models'));
        end
    end
catch ME
    rmpath(doubleFolder);
    clear webread
    rmdir(doubleFolder, 's');
    rethrow(ME);
end
rmpath(doubleFolder);
clear webread
rmdir(doubleFolder, 's');

%% With a network: the real list
prepareTest('needsWebAddress', 'https://bigg.bio/api/v3/models', 'needsWebRead', true);

[str] = listBiGGModels();
data = jsondecode(str);
% Structure
assert(isfield(data, 'results'))
assert(isfield(data, 'results_count'));
assert(numel(data.results) == data.results_count);
% At least ecoli core should be there.
assert(any(ismember({data.results.bigg_id}, 'e_coli_core')));

% change to old directory
cd(currentDir);
