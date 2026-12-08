function scanModels(outFile)
% Lists the duplicated reaction IDs of every model shipped in test/models (feature
% 20261130-122828-duplicate-rxn-ids, SC-005). One line per model: file, number of reactions,
% duplicated IDs with their counts (or "none"), or the error that stopped the load.
%
% USAGE:
%
%    scanModels(outFile)
%
% INPUT:
%    outFile:    text file to write
%
global CBTDIR
files = [dir(fullfile(CBTDIR, 'test', 'models', 'mat', '*.mat')); dir(fullfile(CBTDIR, 'test', 'models', 'xml', '*.xml'))];
fid = fopen(outFile, 'w');
for k = 1:numel(files)
    name = fullfile(files(k).folder, files(k).name);
    rel = strrep(name, [CBTDIR filesep], '');
    try
        model = loadAnyModel(name);
        [ids, ~, j] = unique(model.rxns, 'stable');
        counts = accumarray(j(:), 1);
        dup = find(counts > 1);
        if isempty(dup)
            text = 'none';
        else
            text = strjoin(cellfun(@(x, n) sprintf('%s (%d)', x, n), ids(dup), num2cell(counts(dup)), 'UniformOutput', false), ', ');
        end
        fprintf(fid, '%s\t%d\t%s\n', rel, numel(model.rxns), text);
        fprintf('SCAN %s %d %s\n', rel, numel(model.rxns), text);
    catch ME
        % no local paths in the record
        message = strrep(ME.message, [CBTDIR filesep], '');
        fprintf(fid, '%s\tERROR\t%s (%s:%d)\n', rel, message, ME.stack(1).name, ME.stack(1).line);
        fprintf('SCAN %s ERROR %s\n', rel, message);
    end
    clear model
end
fclose(fid);
end

function model = loadAnyModel(name)
% readCbModel, or for a .mat file it does not recognise (whole-body models), the first
% variable of the file that is a struct with a rxns field
try
    model = readCbModel(name);
catch ME
    [~, ~, ext] = fileparts(name);
    if ~strcmp(ext, '.mat')
        rethrow(ME);
    end
    data = load(name);
    vars = fieldnames(data);
    for k = 1:numel(vars)
        if isstruct(data.(vars{k})) && isfield(data.(vars{k}), 'rxns')
            model = data.(vars{k});
            return
        end
    end
    rethrow(ME);
end
end
