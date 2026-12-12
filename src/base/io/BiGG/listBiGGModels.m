function [str] = listBiGGModels()
% Lists the models of the BiGG database (https://bigg.bio)
%
% USAGE:
%
%    [str] = listBiGGModels()
%
% OUTPUT:
%    str:    JSON text with the list of models, in the layout of the BiGG
%            web API version 2:
%            {"results_count": n, "results": [{"metabolite_count": ...,
%            "organism": ..., "bigg_id": ..., "gene_count": ...,
%            "reaction_count": ...}, ...]}
%            A value that BiGG does not give is null.
%
% NOTE:
%    Feature 20261201-132830-bigg-bio-api, 2026-12-01: BiGG moved from
%    bigg.ucsd.edu, whose data has not been updated since 2019, to
%    https://bigg.bio (BiGG 2026). The list is read from
%    https://bigg.bio/api/v3/models and returned in the layout above, which
%    is the one of the old site. It lists the models of BiGG 2026: 14 models
%    of the old site are no longer listed (Recon3D, iCHOv1, iCHOv1_DG44,
%    iEKO11_1354, iHN637, iIS312 and its three stage models, iLJ478,
%    iMM1415, iRC1080, iUMNK88_1353 and iYS1720).
%
% .. https://bigg.bio/data_access

listURL = 'https://bigg.bio/api/v3/models';
modelList = webread(listURL);
if ~isstruct(modelList) || ~isfield(modelList, 'data')
    error('COBRA:listBiGGModels:unexpectedResponse', ...
        'listBiGGModels: the response from %s is not a list of models.', listURL);
end
models = modelList.data(:);

% the fields of the old list, in its order; a value BiGG does not give is written as null
results = struct('metabolite_count', {models.modelcount__metabolite_count}, ...
                 'organism', {models.model__organism}, ...
                 'bigg_id', {models.model__bigg_id}, ...
                 'gene_count', {models.modelcount__gene_count}, ...
                 'reaction_count', {models.modelcount__reaction_count});
for field = fieldnames(results)'
    missing = cellfun(@isempty, {results.(field{1})});
    [results(missing).(field{1})] = deal(NaN);
end
% jsonencode writes a scalar struct as an object, not as a list of one model
str = jsonencode(struct('results_count', numel(results), 'results', {num2cell(results(:))}));
end
