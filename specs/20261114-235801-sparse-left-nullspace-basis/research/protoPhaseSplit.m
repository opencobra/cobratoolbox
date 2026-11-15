function protoPhaseSplit(seed, poolSize, reweight)
% Research (plan phase): where the weight of the Recon3D basis sits, phase A (anchored) vs B.
L = load('/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat', 'model');
S = L.model.S(:, L.model.SConsistentRxnBool);
changeCobraSolver('gurobi', 'all', 0);
r = protoSparse(S, struct('poolSize', poolSize, 'reweight', reweight, 'seed', seed, 'acceptanceTarget', 3.95e-13));
for ph = 1:2
    rs = r.rowSupport(r.phase == ph);
    fprintf('PHASE %d rays=%d weight=%d median=%g max=%d\n', ph, numel(rs), sum(rs), median(rs), max(rs));
end
rs = sort(r.rowSupport, 'descend');
fprintf('TOP supports: %s\n', mat2str(rs(1:20)'));
fprintf('HIST: <=5 %d, 6-20 %d, 21-100 %d, 101-1000 %d, >1000 %d\n', nnz(rs<=5), nnz(rs>5&rs<=20), nnz(rs>20&rs<=100), nnz(rs>100&rs<=1000), nnz(rs>1000));
covered = any(r.Zpos ~= 0, 1);
fprintf('covered metabolites %d of %d\n', nnz(covered), size(S, 1));
end
