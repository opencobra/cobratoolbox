function baselineCheck()
m.S = sparse([-1 0 0 0; 1 -1 0 0; 0 1 -1 0; 0 0 1 -1]); m.mets = {'A';'B';'C';'D'};
m.rxns = {'R1';'R2';'R3';'R4'}; m.lb = zeros(4,1); m.ub = 10*ones(4,1);
m.c = [0;0;0;1]; m.b = zeros(4,1); m.csense = repmat('E',4,1);
m0 = m;
m.C = sparse([1 1 0 0; 0 0 1 1; 1 0 0 0; 0 0 0 0]); m.d = [5;6;7;0];
m.dsense = ['L';'L';'L';'L']; m.ctrs = {'mixed12';'mixed34';'only1';'empty'};
for meth = {'exclusive','inclusive','legacy'}
    try
        [o, mr, cr] = removeRxns(m, {'R1'}, 'ctrsRemoveMethod', meth{1});
        fprintf('%s: kept=%s removed=%s mr=%s\n', meth{1}, strjoin(o.ctrs',','), strjoin(cr(:)',','), class(mr));
    catch ME, fprintf('%s: ERROR %s\n', meth{1}, ME.message); end
end
m2 = rmfield(m,'ctrs');
try, [o,~,cr] = removeRxns(m2, {'R1'}, 'ctrsRemoveMethod','legacy'); disp(cr'); catch ME, fprintf('legacy noctrs: ERROR %s\n', ME.message); end
[o,~,cr] = removeRxns(m2, {'R1'}); fprintf('noctrs default: removed rows %s\n', mat2str(cr'));
% infeasible
mi = m0; mi.C = sparse([1 1 0 0; 1 0 0 0; 0 0 1 1]); mi.d = [15;7;1]; mi.dsense = ['G';'G';'L']; mi.ctrs = {'mixed12';'only1';'mixed34'};
[o,~,cr] = removeRxns(mi, {'R1'}, 'ctrsRemoveMethod','infeasible'); fprintf('infeasible: kept=%s cr=%s\n', strjoin(o.ctrs',','), strjoin(cr(:)',','));
s = optimizeCbModel(o); fprintf('infeasible FBA stat %d\n', s.stat);
[o,mr] = removeRxns(m, {'R1'}, 'metFlag', false); fprintf('metFlag false mr: %s size %s\n', class(mr), mat2str(size(mr)));
[o,~,cr] = removeRxns(m0, {'R1'}); fprintf('no C: cr class %s size %s\n', class(cr), mat2str(size(cr)));
% D / evars
me = m; me.evars = {'e1'}; me.evarlb = 0; me.evarub = 10; me.evarc = 0; me.D = sparse([0;0;1;0]); me.E = sparse(4,1); me.evarNames = {'e1'};
try, o = removeRxns(me, {'R1'}); fprintf('evars: size C %s size D %s ctrs %s\n', mat2str(size(o.C)), mat2str(size(o.D)), strjoin(o.ctrs',',')); r = verifyModel(o,'simpleCheck',true); disp(r); catch ME, fprintf('evars: ERROR %s\n', ME.message); end
% removeMetabolites
o = removeMetabolites(m0, m0.mets); fprintf('rmAllMets: size S %s isequal %d\n', mat2str(size(o.S)), isequal(o,m0));
try, [o, l] = removeMetabolites(m0, m0.mets); catch ME, fprintf('rmAllMets 2 outputs: ERROR %s\n', ME.message); end
[o, l] = removeMetabolites(m0, {'A'}, false); fprintf('removeRxnFlag false: %s\n', class(l));
mc = m; [o, l] = removeMetabolites(mc, {'A'}); fprintf('rmMet A with C: rxns removed %s ctrs kept %s\n', strjoin(l',','), strjoin(o.ctrs',','));
end
