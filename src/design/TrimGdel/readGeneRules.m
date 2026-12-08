function [term, ng, nt, nr, nko, reactionKO, reactionKO2term] = readGeneRules(model)
% readGeneRules is a submodule of gDel_minRN that reads the
% gene-protein-reaction (GPR) relations and produces the information needed
% to formulate the mixed-integer linear program (MILP).
%
% USAGE:
%
%    [term, ng, nt, nr, nko, reactionKO, reactionKO2term] = readGeneRules(model)
%
% INPUT:
%    model:    COBRA model structure with the fields:
%
%                * .rxns - reaction identifiers (n x 1 cell array)
%                * .genes - gene identifiers (g x 1 cell array)
%                * .grRules - gene-protein-reaction association rules (n x 1 cell array)
%
% OUTPUTS:
%    term:               struct array of Boolean-function terms extracted from
%                        the GPR rules, with the fields:
%
%                          * .output - output variable name of the term
%                          * .function - Boolean operator ('and', 'or', 'equal')
%                          * .input - input variable name(s) of the term
%
%    ng:                 number of genes
%    nt:                 number of internal terms
%    nr:                 number of reactions
%    nko:                number of repressible reactions
%    reactionKO:         number of reaction-repression (knockout) terms identified
%    reactionKO2term:    `n x 1` map from a reaction index to the index of its
%                        corresponding term in term (0 for a reaction without a
%                        rule)
%
% The operators are the words 'and' and 'or' (whole words: a gene named 'gor'
% is a gene). A rule without operator is one gene, with or without
% parentheses, and gives an 'equal' term. Parentheses group the operations;
% within one group all operators must be the same, otherwise the function
% stops with the error 'Boolean functions are inappropriate.' (after saving its
% workspace to readGeneRules.mat in the current folder). Parentheses around a
% single name are ignored. The internal terms come first in term, then the
% reactionKO terms. A model without any rule gives an empty term (with the
% fields output, function and input) and zero counts.
%
% NOTE:
%    2026-12-08 (feature 20261208-133922-blocker-batch-a): rules enclosed in
%    parentheses, single genes in parentheses and genes whose names contain
%    'or' or 'and' are read; a model without rules returns an empty term list;
%    reactionKO2term indexes the returned term list and has one entry per
%    reaction. Before: such rules stopped with 'Index exceeds the number of
%    array elements' (a gene such as 'gor' was also taken as an 'or' rule); a
%    model without rules stopped with 'Unrecognized function or variable
%    'term2''; reactionKO2term pointed into the term list before the internal
%    terms were moved first, and ended at the last reaction with a rule.
%
% .. Author:    - Takeyuki Tamura, Mar 06, 2025
%
x = 1; y = 1; reactionKO = 0; qq = 0; ww = 0;
term = struct('output', {}, 'function', {}, 'input', {});
reactionKO2term = zeros(numel(model.grRules), 1);
for i=1:numel(model.grRules)
    GRrelation = model.grRules{i};
    empty = 0;
    if isempty(GRrelation) == 0
        if ~isempty(regexp(GRrelation, '\<(and|or)\>', 'once'))
            GRrelation=strcat('(', GRrelation, ')');
        else
            % a single gene, with or without parentheses
            GRrelation = strtrim(strrep(strrep(GRrelation, '(', ''), ')', ''));
            term(x).output = sprintf('reactionKO_%d', i);
            term(x).function = 'equal';
            term(x).input{1, 1} = GRrelation;
            reactionKO2term(i, 1) = x;
            x = x+1;
            reactionKO = reactionKO + 1;
            qq = qq+1;
        end
    else
        empty = 1;
    end
    flag = 1;
    while isempty(strfind(GRrelation, ')')) == 0
        p_tail_list = strfind(GRrelation, ')');
        p_tail = p_tail_list(1);
        j = p_tail;
        flag = 1;
        while flag == 1
            j = j-1;
            if  GRrelation(j) == '('
                p_head = j;
                flag = 0;
            end
        end
        extract = GRrelation(p_head+1:p_tail-1);
        extract2 = strtrim(extract);
        unit = strsplit(extract2);
        str = sprintf('(%s)', extract);
        if numel(unit) == 1
            % parentheses around a single name (a gene or an inner term)
            GRrelation = strrep(GRrelation, str, extract2);
            continue
        end
        term(x).output = sprintf('term_%d', y);
        y = y+1;
        for k=1:floor(size(unit, 2)/2)
            if strcmp(unit(2), unit(2*k)) == 0
                save('readGeneRules.mat');
                error('Boolean functions are inappropriate.')
            end
        end
        
        term(x).function = unit(2);
        for k=1:ceil(size(unit,2)/2)
            term(x).input{k,1} = unit(2*k-1);
        end
        GRrelation = strrep(GRrelation, str, term(x).output);
        x = x+1;
    end
    if (empty == 0 && strcmp(term(x-1).function, 'equal') == 0)
        term(x-1).output = sprintf('reactionKO_%d', i);
        reactionKO2term(i, 1) = x-1;
        reactionKO = reactionKO + 1;
        ww = ww + 1;
    end
end
ng = size(model.genes, 1);
nr = size(model.rxns, 1);
nko = ww + qq;
nt = y - ww - 1;
% the internal terms first, then the reactionKO terms, each in their order
outputs = arrayfun(@(t) char(t.output), term, 'UniformOutput', false);
isInternal = startsWith(outputs, 'term');
term = [term(isInternal), term(~isInternal)];
% reactionKO2term indexes the reordered list
outputs = [outputs(isInternal), outputs(~isInternal)];
for i = find(reactionKO2term)'
    reactionKO2term(i) = find(strcmp(outputs, sprintf('reactionKO_%d', i)));
end

end
