function scanCoupledModels(shimDir, modelFiles)
% What the corrected default of removeRxns changes on the distributed models that carry
% constraints (feature 20261208-110251-remove-rxns-mets-fixes, report for T021/T022).
%
% Removing a reaction r keeps a constraint that r shares with other reactions, without r's
% coefficient (the old default removed it). Whether that changes the model's feasible set
% depends on the leftover row. For every row with two entries (a coupling constraint
% v_r - c*v_bio (sense) d, for example), and for each of its two reactions, this function checks
% whether the leftover single-variable row a*x (sense) d already holds for every x within that
% reaction's bounds (redundant: no change to any optimisation result) or not (the new default
% keeps a limit the old one dropped). Rows with three or more entries are counted separately.
% Then, for three reactions per model (the most constrained reaction, a reaction whose leftovers
% are all redundant, and one with a non-redundant leftover), removeRxns_base and removeRxns_new
% (makeShim.sh) are run with the default and the kept constraints are compared, with FBA on the
% two results when gurobi is available.
%
% USAGE:
%
%    scanCoupledModels(shimDir, modelFiles)
%
% INPUTS:
%    shimDir:      folder written by makeShim.sh
%    modelFiles:   cell array of .mat files (relative to the toolbox root)
addpath(shimDir, '-end');
haveGurobi = changeCobraSolver('gurobi', 'LP', 0) == 1;
fprintf('SCAN gurobi available: %d\n', haveGurobi);
for f = 1:numel(modelFiles)
    v = whos('-file', modelFiles{f});
    s = load(modelFiles{f}, v(1).name);
    model = s.(v(1).name);
    clear s
    [~, name] = fileparts(modelFiles{f});
    C = model.C;
    nnzRow = full(sum(C ~= 0, 2));
    fprintf('SCAN %s: %d reactions, %d constraints; rows with 0/1/2/3+ entries: %d/%d/%d/%d\n', ...
        name, size(C, 2), size(C, 1), nnz(nnzRow == 0), nnz(nnzRow == 1), nnz(nnzRow == 2), nnz(nnzRow >= 3));
    % leftovers of the two-entry rows
    rows2 = find(nnzRow == 2);
    [ri, ci, vals] = find(C(rows2, :));
    [ri, order] = sort(ri);
    ci = ci(order);
    vals = vals(order);
    % ri now lists each row twice: entries (1,2), (3,4), ...
    first = 1:2:numel(ri);
    pairs = [ci(first), ci(first + 1)];
    coefs = [vals(first), vals(first + 1)];
    rowIdx = rows2(ri(first));
    nonRedundantRemoved = [];
    nRed = 0;
    nNonRed = 0;
    for side = 1:2
        removed = pairs(:, side);
        other = pairs(:, 3 - side);
        a = coefs(:, 3 - side);
        lo = min(a .* model.lb(other), a .* model.ub(other));
        hi = max(a .* model.lb(other), a .* model.ub(other));
        d = model.d(rowIdx);
        sense = model.dsense(rowIdx);
        sense = sense(:);
        redundant = (sense == 'L' & hi <= d) | (sense == 'G' & lo >= d) | ...
            (sense == 'E' & lo == d & hi == d);
        nRed = nRed + nnz(redundant);
        nNonRed = nNonRed + nnz(~redundant);
        nonRedundantRemoved = [nonRedundantRemoved; removed(~redundant)]; %#ok<AGROW>
    end
    fprintf('SCAN %s: two-entry rows: %d leftovers redundant, %d not redundant\n', name, nRed, nNonRed);
    inC = find(any(C ~= 0, 1))';
    inShared = find(any(C(nnzRow >= 2, :) ~= 0, 1))';
    nonRedRxns = unique(nonRedundantRemoved);
    in3 = find(any(C(nnzRow >= 3, :) ~= 0, 1))';
    fprintf(['SCAN %s: reactions in some constraint: %d; in a shared constraint (result of the ' ...
        'default differs structurally): %d; whose removal leaves a non-redundant two-entry row: ' ...
        '%d; in a row with 3+ entries: %d\n'], name, numel(inC), numel(inShared), numel(nonRedRxns), numel(in3));
    [cnt, ~] = histcounts(nonRedundantRemoved, [nonRedRxns; max(nonRedRxns) + 1]);
    [cnt, o] = sort(cnt, 'descend');
    top = nonRedRxns(o(1:min(10, numel(o))));
    for t = 1:numel(top)
        fprintf('SCAN %s:   non-redundant leftovers when removing %s: %d\n', name, model.rxns{top(t)}, cnt(t));
    end
    % three removals, old and new default
    redOnly = setdiff(inShared, union(nonRedRxns, in3));
    picks = {};
    if ~isempty(top)
        picks{end + 1} = model.rxns{top(1)};
    end
    if ~isempty(redOnly)
        picks{end + 1} = model.rxns{redOnly(1)};
    end
    lowNonRed = setdiff(nonRedRxns, top(1));
    if ~isempty(lowNonRed)
        picks{end + 1} = model.rxns{lowNonRed(1)};
    end
    if haveGurobi
        s0 = optimizeCbModel(model);
        fprintf('SCAN %s: FBA of the full model: stat %d, f %.6g\n', name, s0.stat, s0.f);
    end
    for p = 1:numel(picks)
        oBase = removeRxns_base(model, picks(p), 'metFlag', false);
        oNew = removeRxns_new(model, picks(p), 'metFlag', false);
        fprintf('SCAN %s: remove %s: constraints kept old %d, new %d\n', name, picks{p}, ...
            size(oBase.C, 1), size(oNew.C, 1));
        if haveGurobi
            sb = optimizeCbModel(oBase);
            sn = optimizeCbModel(oNew);
            fprintf('SCAN %s: remove %s: FBA old stat %d f %.6g; new stat %d f %.6g\n', name, ...
                picks{p}, sb.stat, sb.f, sn.stat, sn.f);
        end
        clear oBase oNew
    end
    clear model C
end
end
