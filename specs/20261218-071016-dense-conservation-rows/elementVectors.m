function ev = elementVectors(net, printLevel, allElements)
% Element count vectors (and charge) of the metabolites of an internal network,
% with explicit exclusions and conservation residuals (spec FR-002, FR-003;
% research R2; for allElements, User Story 4 and research R8).
%
% USAGE:
%    ev = elementVectors(net, printLevel, allElements)
%
% INPUT:
%    net:          output of loadInternalNetwork
%
% OPTIONAL INPUTS:
%    printLevel:   0 silent, 1 (default) prints the RESULT lines
%    allElements:  false (default): C, H, O, N, P, S and charge (if present);
%                  true: every chemical element in the formulas, no charge
%
% OUTPUT:
%    ev:  structure with fields
%           * .names (1 x k cell), .E (m x k, excluded metabolites carry 0)
%           * .excludedBool (m x 1), .excludedReason (m x 1 cell)
%           * .residualFull, .residualRestricted, .nUnbalancedFull,
%             .nUnbalancedRestricted (1 x k)
%           * .isConserved (residualFull <= 1e-9 and E(:, j) nonzero), .support (1 x k)
%           * .restrictedRxnBool (n x 1): reactions whose metabolites are all kept
%
% NOTE:
%    A metabolite is excluded from every vector if its formula is empty, contains a
%    symbol that is not a chemical element (R, X, generic groups), has a non-integer
%    or non-finite count, or has more than 1,000 atoms of one element. The residual
%    of a vector e is max_j |(e'N)_j| / max_i |e_i|; a reaction is unbalanced in e when
%    |(e'N)_j| > 1e-9 * max_i |e_i|. Feature 20261218-071016-dense-conservation-rows.

if ~exist('printLevel', 'var') || isempty(printLevel)
    printLevel = 1;
end
if ~exist('allElements', 'var') || isempty(allElements)
    allElements = false;
end

N = net.N;
[m, ~] = size(N);
periodicTable = {'H','He','Li','Be','B','C','N','O','F','Ne','Na','Mg','Al','Si','P','S', ...
    'Cl','Ar','K','Ca','Sc','Ti','V','Cr','Mn','Fe','Co','Ni','Cu','Zn','Ga','Ge','As','Se', ...
    'Br','Kr','Rb','Sr','Y','Zr','Nb','Mo','Tc','Ru','Rh','Pd','Ag','Cd','In','Sn','Sb','Te', ...
    'I','Xe','Cs','Ba','La','Ce','Pr','Nd','Pm','Sm','Eu','Gd','Tb','Dy','Ho','Er','Tm','Yb', ...
    'Lu','Hf','Ta','W','Re','Os','Ir','Pt','Au','Hg','Tl','Pb','Bi','Po','At','Rn','Fr','Ra', ...
    'Ac','Th','Pa','U','Np','Pu','Am','Cm','Bk','Cf','Es','Fm','Md','No','Lr','Rf','Db','Sg', ...
    'Bh','Hs','Mt','Ds','Rg','Cn','Nh','Fl','Mc','Lv','Ts','Og'};

formulaModel = struct('mets', {net.mets}, 'metFormulas', {net.metFormulas});
[counts, symbols] = computeElementalMatrix(formulaModel, net.mets, false, true);
counts = full(counts);
isElement = ismember(symbols, periodicTable);

% exclusions, in order of precedence
excludedReason = repmat({''}, m, 1);
emptyFormula = cellfun(@(f) isempty(f) || all(isspace(f)), net.metFormulas(:));
excludedReason(emptyFormula) = {'empty formula'};
genericSymbol = any(counts(:, ~isElement) ~= 0 & isfinite(counts(:, ~isElement)), 2) | ...
    any(isnan(counts(:, ~isElement)), 2);
excludedReason(~emptyFormula & genericSymbol) = {'non-element symbol'};
badCount = any(~isfinite(counts(:, isElement)) | ...
    abs(counts(:, isElement) - round(counts(:, isElement))) > 0, 2);
excludedReason(cellfun(@isempty, excludedReason) & badCount) = {'non-integer or non-finite count'};
hugeCount = any(counts(:, isElement) > 1000, 2);
excludedReason(cellfun(@isempty, excludedReason) & hugeCount) = {'more than 1,000 atoms of one element'};
excludedBool = ~cellfun(@isempty, excludedReason);

if allElements
    names = symbols(isElement);
    names = names(:)';
else
    names = {'C', 'H', 'O', 'N', 'P', 'S'};
end
k = numel(names);
E = zeros(m, k);
for j = 1:k
    column = find(strcmp(symbols, names{j}), 1);
    if ~isempty(column)
        E(:, j) = counts(:, column);
    end
end
if ~allElements && ~isempty(net.metCharges)
    names{end + 1} = 'charge';
    E(:, end + 1) = net.metCharges(:);
    k = k + 1;
end
E(excludedBool, :) = 0;
E(~isfinite(E)) = 0;

restrictedRxnBool = full(~any(N(excludedBool, :) ~= 0, 1))';
residualFull = nan(1, k);
residualRestricted = nan(1, k);
nUnbalancedFull = zeros(1, k);
nUnbalancedRestricted = zeros(1, k);
for j = 1:k
    e = E(:, j);
    scale = max(abs(e));
    if scale == 0
        continue
    end
    imbalance = abs(full(e' * N));
    residualFull(j) = max(imbalance) / scale;
    nUnbalancedFull(j) = nnz(imbalance > 1e-9 * scale);
    imbalanceRestricted = imbalance(restrictedRxnBool);
    if isempty(imbalanceRestricted)
        residualRestricted(j) = 0;
    else
        residualRestricted(j) = max(imbalanceRestricted) / scale;
    end
    nUnbalancedRestricted(j) = nnz(imbalanceRestricted > 1e-9 * scale);
end

ev.names = names;
ev.E = E;
ev.excludedBool = excludedBool;
ev.excludedReason = excludedReason;
ev.residualFull = residualFull;
ev.residualRestricted = residualRestricted;
ev.nUnbalancedFull = nUnbalancedFull;
ev.nUnbalancedRestricted = nUnbalancedRestricted;
ev.isConserved = residualFull <= 1e-9 & any(E ~= 0, 1);
ev.support = sum(E ~= 0, 1);
ev.restrictedRxnBool = restrictedRxnBool;

if printLevel > 0
    if ~allElements && isempty(net.metCharges)
        fprintf('RESULT charge %s absent (no metCharges field)\n', net.modelName);
    end
    for j = 1:k
        fprintf(['RESULT element %s %s support %d residualFull %.2e nUnbalancedFull %d ' ...
            'residualRestricted %.2e nUnbalancedRestricted %d conserved %d\n'], net.modelName, ...
            names{j}, ev.support(j), residualFull(j), nUnbalancedFull(j), residualRestricted(j), ...
            nUnbalancedRestricted(j), ev.isConserved(j));
    end
    reasons = unique(excludedReason(excludedBool));
    reasonText = '';
    for r = 1:numel(reasons)
        reasonText = sprintf('%s %s:%d', reasonText, strrep(reasons{r}, ' ', '_'), ...
            nnz(strcmp(excludedReason, reasons{r})));
    end
    fprintf('RESULT excluded %s %d restrictedRxns %d of %d%s\n', net.modelName, nnz(excludedBool), ...
        nnz(restrictedRxnBool), numel(restrictedRxnBool), reasonText);
    if printLevel > 1
        excludedIndex = find(excludedBool);
        for i = excludedIndex(:)'
            fprintf('  excluded %s (%s): %s\n', net.mets{i}, net.metFormulas{i}, excludedReason{i});
        end
    end
end
end
