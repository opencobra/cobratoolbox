function protoExchange(modelName, seed, K, poolSize, passes, threshold)
% Research (plan phase): matroid exchange on the large rays of a Recon3D basis. For each ray h
% with more than 100 non-zeros (largest first), K anchored LPs at random metabolites u of h, with
% cost 1 off supp(h) and penalty 10 on supp(h) other than u, look for a sparser ray r such that
% the basis with h replaced by r still has full rank. For a matroid, a basis is minimum-weight
% iff no single exchange improves it.
if strcmp(modelName, 'ecoli')
    model = findSExRxnInd(getDistributedModel('ecoli_core_model.mat'));
    S = model.S(:, model.SIntRxnBool);
else
    L = load('/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat', 'model');
    S = L.model.S(:, L.model.SConsistentRxnBool);
end
changeCobraSolver('gurobi', 'all', 0);
r = protoSparse(S, struct('poolSize', poolSize, 'seed', seed, 'acceptanceTarget', 3.95e-13));
B = r.Zpos; m = size(S, 1); n = size(S, 2);
w0 = nnz(B); nLP = 0; t = tic;
for pass = 1:passes
[~, order] = sort(full(sum(B ~= 0, 2)), 'descend');
for h = order'
    sh = nnz(B(h, :));
    if sh <= threshold, break, end
    supp = find(B(h, :));
    for k = 1:K
        u = supp(randi(numel(supp)));
        c = ones(m, 1); c(supp) = 10; c(u) = 1;
        LP = struct('A', [S'; sparse(1, u, 1, 1, m)], 'b', [zeros(n, 1); 1], 'c', c, 'lb', zeros(m, 1), ...
            'ub', inf(m, 1), 'csense', repmat('E', n + 1, 1), 'osense', 1);
        sol = solveCobraLP(LP); nLP = nLP + 1;
        if sol.stat ~= 1, continue, end
        x = sparse(max(sol.full, 0));
        if nnz(x) >= nnz(B(h, :)) || norm(S' * x, inf) > 3.95e-13, continue, end
        trial = B; trial(h, :) = x';
        cols = any(trial ~= 0, 1);
        if getRankLUSOL(trial(:, cols)) == size(B, 1)
            fprintf('EXCHANGE ray %d: %d -> %d\n', h, nnz(B(h, :)), nnz(x));
            B = trial;
        end
    end
end
end
rs = sort(full(sum(B ~= 0, 2)), 'descend');
fprintf('RESULT %s pool=%d passes=%d thr=%d seed=%d K=%d before=%d after=%d nLP=%d elapsed=%.1f top=%s\n', modelName, poolSize, passes, threshold, seed, K, w0, nnz(B), nLP, toc(t), mat2str(rs(1:min(12,end))'));
end
