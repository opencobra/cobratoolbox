% Phase 0 baseline for feature 20261115-192306-greedy-lusol-sparse-basis (research only, no source edits).
% Configurations: P = plain (sparseBasis false, no seed); S = seed-only (sparseBasis false, LUSOL seed via
% param.initialBasis); D = develop default (sparseBasis true); DS = develop default + seed. Seeds 1..5, gurobi.
% Also: sign-definite tolerance sweep and size of the slim Recon3T N fixture.
recon3tFile = '/home/rfleming/drive/sbgCloud/projects/variationalKinetics/repo/data/interim/Recon3T_problem_3_fullRankFR.mat';
X = load(recon3tFile, 'model');
inst(1).name = 'Recon3T_fullRankFR'; inst(1).N = X.model.S(:, X.model.SConsistentRxnBool); clear X
E = getDistributedModel('ecoli_core_model.mat');
[~,~,~,~,~,~,E] = findStoichConsistentSubset(E, 0, 0);
NE = E.S(:, E.SConsistentRxnBool); inst(2).name = 'ecoli_core'; inst(2).N = NE(any(NE,2), :);
seeds = 1:5; cfgs = {'P','S','D','DS'};
rows = {};
for k = 1:numel(inst)
    N = inst(k).N;
    [Z, rankN] = getNullSpace(N', 0); d = size(Z,2);
    colmax = full(max(abs(Z), [], 1));
    fprintf('\n== %s: N %dx%d, d=%d, resid %.1e\n', inst(k).name, size(N), d, full(norm(N'*Z, inf)));
    for rtol = [0 1e-15 1e-12 1e-9 1e-6]
        sdp = full(all(Z >= -rtol*colmax, 1)); sdn = full(all(Z <= rtol*colmax, 1));
        fprintf('  rtol %-6g: sign-definite %d (pos %d, neg-only %d)\n', rtol, sum(sdp|sdn), sum(sdp), sum(sdn & ~sdp));
    end
    rtol = 1e-9;
    sdp = full(all(Z >= -rtol*colmax, 1)); sdn = full(all(Z <= rtol*colmax, 1)) & ~sdp;
    Zc = Z; Zc(abs(Z) < rtol*colmax) = 0;
    L0 = [max(Zc(:, sdp), 0)'; max(-Zc(:, sdn), 0)'];
    mm = struct('S', N, 'SConsistentRxnBool', true(size(N,2),1));
    for c = 1:numel(cfgs)
        for s = seeds
            p = struct('printLevel', 0, 'maxTime', 1800, 'solver', 'gurobi');
            p.sparseBasis = any(strcmp(cfgs{c}, {'D','DS'}));
            if any(strcmp(cfgs{c}, {'S','DS'})), p.initialBasis = L0; end
            rng(s); t = tic; [Zp, ~, st] = greedyExtremeRayBasis(mm, p); el = toc(t);
            supp = full(sum(Zp ~= 0, 2));
            nLP = NaN; if isfield(st, 'nLPSolves'), nLP = st.nLPSolves; end
            kept = 0; if isfield(st, 'initialBasisKept'), kept = st.initialBasisKept; end
            rows(end+1, :) = {inst(k).name, cfgs{c}, s, st.outcome, size(Zp,1), nnz(Zp), max(supp), el, nLP, kept, full(norm(Zp*N, inf))}; %#ok<SAGROW>
            fprintf('  %-3s seed %d: %-10s rays %4d nnz %7d maxSupp %5d time %7.1fs LPs %5g kept %4d resid %.1e\n', rows{end, 2:end});
        end
    end
end
T = cell2table(rows, 'VariableNames', {'instance','config','seed','outcome','rays','nnz','maxSupport','time','nLP','seedKept','residual'});
G = groupsummary(T, {'instance','config'}, 'median', {'nnz','maxSupport','time','nLP'});
disp(G)
here = fileparts(mfilename('fullpath'));
writetable(T, fullfile(here, 'phase0Baseline.csv'));
% slim fixture size probe
N = inst(1).N; tmp = [tempname '.mat']; save(tmp, 'N', '-v7'); f = dir(tmp);
fprintf('Slim Recon3T N fixture: nnz %d, %.2f MB (-v7)\n', nnz(N), f.bytes/1e6); delete(tmp);
