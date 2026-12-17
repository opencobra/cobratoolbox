% T034 (SC-007, SC-009): with every switch of the feature off, results equal develop's.
% SC_CODE = 'develop': develop's versions of the changed src files (git show HEAD:<file>) in front of the path;
% SC_CODE = 'featureOff': the tree, with zeroNoise 0 (LP, QP, MILP, MIQP), basicSolution 0, exactZero false and
% certifySigns false. Each run saves sc007-<SC_CODE>.mat; with SC_CODE = 'compare' the two are compared and
% sc007.txt is written. checkModelProperties takes no parameters for these switches, so
% findThermoConsistentFluxSubset is called directly with the parameters checkModelProperties uses.
fd = fileparts(mfilename('fullpath'));
addpath(fd);
code = getenv('SC_CODE');
if strcmp(code, 'compare')
    D = load(fullfile(fd, 'sc007-develop.mat')); F = load(fullfile(fd, 'sc007-featureOff.mat'));
    B = load(fullfile(fd, 'thermo-before.mat'));
    fid = fopen(fullfile(fd, 'sc007.txt'), 'w');
    fprintf(fid, '%s; SC-007/SC-009: develop code against the feature with zeroNoise 0, basicSolution 0, exactZero false, certifySigns false\n', version);
    ok = true;
    report = @(name, pass) fprintf(fid, '%-62s %s\n', name, char(string(pass)));
    names = fieldnames(D.r);
    for k = 1:numel(names)
        pass = isequal(D.r.(names{k}), F.r.(names{k}));
        report(['findThermoConsistentFluxSubset ' names{k} ' (isequal)'], pass);
        ok = ok && pass;
    end
    pass = isequal(F.fba.gurobi, B.ev.ecoli.fbaFull);
    report('e_coli_core FBA, gurobi, zeroNoise 0: equal to thermo-before.mat', pass); ok = ok && pass;
    if isfield(F.fba, 'mosek') && isfield(B.ev.ecoli, 'fbaFullMosek')
        d = max(abs(F.fba.mosek - B.ev.ecoli.fbaFullMosek));
        pass = d <= 1e-12;
        report(sprintf('e_coli_core FBA, mosek, zeroNoise 0: max difference %.3g <= 1e-12', d), pass); ok = ok && pass;
    end
    fprintf(fid, 'overall %s\n', char(string(ok)));
    fclose(fid);
    type(fullfile(fd, 'sc007.txt'));
    return
end
if strcmp(code, 'develop')
    addpath(genpath('/tmp/claude-1000/s/819625332921/scratchpad/orig/src'), '-begin');
    rehash path
end
fprintf('cycleFreeFlux: %s\n', which('cycleFreeFlux'));
thermoParam = struct('formulation', 'pqzw', 'epsilon', getCobraSolverParams('LP', 'feasTol') * 10, ...
    'printLevel', 0, 'nMax', 40, 'relaxBounds', 0, 'debug', 0, 'secondaryRemoval', 0);
if strcmp(code, 'featureOff')
    for type = {'LP', 'QP', 'MILP', 'MIQP'}
        changeCobraSolverParams(type{1}, 'zeroNoise', 0);
    end
    changeCobraSolverParams('LP', 'basicSolution', 0);
    thermoParam.exactZero = false;
    thermoParam.certifySigns = false;
end
S = load('ecoli_core_model.mat');
% the fields findThermoConsistentFluxSubset needs (stoichiometric and flux consistency), from checkModelProperties;
% its own thermo fields are removed so the direct call starts from the same state in both runs
ecoli = stripThermo(checkModelProperties(S.model, 0));
loop = stripThermo(checkModelProperties(buildLoopModel(), 0));
r = struct();
rng(0);
[~, r.ecoliRxnBool, mE] = findThermoConsistentFluxSubset(ecoli, thermoParam);
r.ecoliFwd = mE.thermoFwdFluxConsistentRxnBool;
r.ecoliRev = mE.thermoRevFluxConsistentRxnBool;
for seed = 1:5
    rng(seed);
    [~, r.(sprintf('loopRxnBoolSeed%d', seed))] = findThermoConsistentFluxSubset(loop, thermoParam);
end
fba = struct();
changeCobraSolver('gurobi', 'LP', 0);
sol = optimizeCbModel(ecoli);
fba.gurobi = sol.x;
if changeCobraSolver('mosek', 'LP', 0)
    sol = optimizeCbModel(ecoli);
    fba.mosek = sol.x;
end
save(fullfile(fd, ['sc007-' code '.mat']), 'r', 'fba');
fprintf('%s: e_coli_core thermo %d; loop seed 1 thermo %d\n', code, nnz(r.ecoliRxnBool), nnz(r.loopRxnBoolSeed1));

function model = stripThermo(model)
% remove the fields a previous thermodynamic consistency run wrote
thermoFields = fieldnames(model);
thermoFields = thermoFields(startsWith(thermoFields, 'thermo'));
model = rmfield(model, thermoFields);
end
