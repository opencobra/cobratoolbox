function timeFindRxnIDs(baselineDir, outFile)
% Times findRxnIDs on Recon3DModel_301 (10,600 reactions, no duplicated ID), changed against
% develop (feature 20261130-122828-duplicate-rxn-ids, SC-004): one ID looked up 1000 times, and
% the full reaction list looked up 20 times. Five alternating rounds; medians are reported.
%
% USAGE:
%
%    timeFindRxnIDs(baselineDir, outFile)
%
% INPUTS:
%    baselineDir:    folder with the develop version of findRxnIDs (extract_baseline.sh)
%    outFile:        text file to write
%
model = readCbModel('Recon3DModel_301.mat');
oneID = model.rxns{5000};
allIDs = model.rxns;
labels = {'changed', 'develop'};
times = zeros(5, 2, 2);
for round = 1:5
    for v = 1:2
        if v == 2
            addpath(baselineDir);
        end
        % warm-up and a check that the two versions agree on this model
        assert(isequal(findRxnIDs(model, allIDs), (1:numel(allIDs))'));
        t = tic;
        for k = 1:1000
            findRxnIDs(model, oneID);
        end
        times(round, v, 1) = toc(t);
        t = tic;
        for k = 1:20
            findRxnIDs(model, allIDs);
        end
        times(round, v, 2) = toc(t);
        if v == 2
            rmpath(baselineDir);
        end
    end
end
med = squeeze(median(times, 1));
fid = fopen(outFile, 'w');
fprintf(fid, 'findRxnIDs on Recon3DModel_301 (%d reactions, no duplicated ID); median of 5 rounds\n', numel(model.rxns));
fprintf(fid, 'case\tchanged (s)\tdevelop (s)\tratio\n');
fprintf(fid, 'one ID x1000\t%.4f\t%.4f\t%.2f\n', med(1, 1), med(2, 1), med(1, 1) / med(2, 1));
fprintf(fid, 'all IDs x20\t%.4f\t%.4f\t%.2f\n', med(1, 2), med(2, 2), med(1, 2) / med(2, 2));
fclose(fid);
fprintf('TIMING %s\n', strjoin(labels, '/'));
type(outFile);
end
