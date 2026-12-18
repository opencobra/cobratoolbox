% SC-004 evidence: e_coli_core thermo consistency over seeds 0-9. SWEEP_CODE=develop puts develop's versions of the
% changed src files (git show HEAD:<file>, in an overlay folder) in front of the path; SWEEP_CODE=feature uses the tree.
codeTag = getenv('SWEEP_CODE');
if strcmp(codeTag, 'develop')
    addpath(genpath('/tmp/claude-1000/s/819625332921/scratchpad/orig/src'), '-begin'); rehash path
end
fprintf('cycleFreeFlux from %s\n', which('cycleFreeFlux'));
S = load('ecoli_core_model.mat'); ecoli = S.model;
seeds = 0:9;
T = false(numel(ecoli.rxns), numel(seeds));
for i = 1:numel(seeds)
    rng(seeds(i));
    m = checkModelProperties(ecoli, 0);
    T(:, i) = m.thermoFluxConsistentRxnBool;
    fprintf('%s seed %d: thermo %d\n', getenv('SWEEP_CODE'), seeds(i), nnz(T(:, i)));
end
rxns = ecoli.rxns;
save(['/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox/specs/20261216-143300-certified-zero-flux/verification/sweep-' getenv('SWEEP_CODE') '.mat'], 'T', 'rxns');
fprintf('%s union %d, intersection %d\n', getenv('SWEEP_CODE'), nnz(any(T, 2)), nnz(all(T, 2)));
