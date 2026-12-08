function protoGiantRank(seed)
% Research (plan phase): are the large rays of a Recon3D basis forced? Let U be the
% metabolites covered only by rays with more than 1000 non-zeros. Every basis spans the
% nullspace, so at least rank(Z(:,U)) basis rays must touch U.
L = load('/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat', 'model');
S = L.model.S(:, L.model.SConsistentRxnBool);
changeCobraSolver('gurobi', 'all', 0);
r = protoSparse(S, struct('poolSize', 1, 'seed', seed, 'acceptanceTarget', 3.95e-13));
big = r.rowSupport > 1000;
U = any(r.Zpos(big, :) ~= 0, 1) & ~any(r.Zpos(~big, :) ~= 0, 1);
Z = getNullSpace(S', 0);
if size(Z, 2) ~= size(S, 1), Z = Z'; end
fprintf('GIANT rays=%d U=%d rank(Z(:,U))=%d\n', nnz(big), nnz(U), rank(full(Z(:, U))));
for th = [100 1000 4000]
    b = r.rowSupport > th;
    Ut = any(r.Zpos(b, :) ~= 0, 1) & ~any(r.Zpos(~b, :) ~= 0, 1);
    fprintf('THRESH %d rays=%d U=%d rankZU=%d\n', th, nnz(b), nnz(Ut), rank(full(Z(:, Ut))));
end
end
