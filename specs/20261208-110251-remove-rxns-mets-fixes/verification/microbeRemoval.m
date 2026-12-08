function microbeRemoval(shimDir, modelFile, biomassRxn)
% Removing a microbe's biomass reaction from a microbiome whole-body model with the old and the
% corrected default of removeRxns (feature 20261208-110251-remove-rxns-mets-fixes, report T021).
% For three reactions coupled to that biomass reaction, the largest flux FBA allows is compared:
% with the old default the coupling constraints are removed with the biomass reaction; with the
% new default they are kept without it (v_r - c*v_bio (sense) d becomes v_r (sense) d).
%
% USAGE:
%
%    microbeRemoval(shimDir, modelFile, biomassRxn)
%
% INPUTS:
%    shimDir:      folder written by makeShim.sh
%    modelFile:    .mat file of a model with coupling constraints
%    biomassRxn:   ID of the biomass reaction to remove
addpath(shimDir, '-end');
assert(changeCobraSolver('gurobi', 'LP', 0) == 1);
v = whos('-file', modelFile);
s = load(modelFile, v(1).name);
model = s.(v(1).name);
clear s
b = findRxnIDs(model, biomassRxn);
rows = find(model.C(:, b) ~= 0 & sum(model.C ~= 0, 2) == 2);
coupled = zeros(numel(rows), 1);
for k = 1:numel(rows)
    cols = find(model.C(rows(k), :));
    coupled(k) = cols(cols ~= b);
end
coupled = unique(coupled);
% three coupled reactions: the first, middle and last of the microbe's coupled reactions
picks = coupled(unique(round(linspace(1, numel(coupled), 3))));
fprintf('MICROBE %s: %d coupling constraints, %d coupled reactions\n', biomassRxn, numel(rows), numel(coupled));
oBase = removeRxns_base(model, {biomassRxn}, 'metFlag', false);
oNew = removeRxns_new(model, {biomassRxn}, 'metFlag', false);
fprintf('MICROBE constraints kept: old %d, new %d\n', size(oBase.C, 1), size(oNew.C, 1));
sb = optimizeCbModel(oBase);
sn = optimizeCbModel(oNew);
fprintf('MICROBE model objective (%s): old stat %d f %.6g; new stat %d f %.6g\n', ...
    strjoin(model.rxns(model.c ~= 0), ','), sb.stat, sb.f, sn.stat, sn.f);
for p = 1:numel(picks)
    r = model.rxns{picks(p)};
    mb = changeObjective(oBase, r);
    mn = changeObjective(oNew, r);
    sb = optimizeCbModel(mb, 'max');
    sn = optimizeCbModel(mn, 'max');
    full0 = optimizeCbModel(changeObjective(model, r), 'max');
    fprintf('MICROBE max flux of %s: full model stat %d f %.6g; old default stat %d f %.6g; new default stat %d f %.6g\n', ...
        r, full0.stat, full0.f, sb.stat, sb.f, sn.stat, sn.f);
end
end
