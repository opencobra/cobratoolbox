function researchBiGG(S, R)
cd([R filesep 'test' filesep 'models']);
oldMat = getDistributedModel('iJO1366.mat'); layoutReport(oldMat, 'oldMat');
oldXml = getDistributedModel('iIT341.xml');  layoutReport(oldXml, 'oldXml');
newJ = readCbModel([S '/new/iJO1366.biggr.xml']); layoutReport(newJ, 'newJ');
newI = readCbModel([S '/new/iIT341.biggr.xml']); layoutReport(newI, 'newI');
fprintf('RESULT oldMat mets sample: %s\n', strjoin(oldMat.mets(1:5)', ' '));
fprintf('RESULT oldXml mets sample: %s\n', strjoin(oldXml.mets(1:5)', ' '));
fprintf('RESULT newJ mets: %s\n', strjoin(newJ.mets([1:3 end-2:end])', ' '));
fprintf('RESULT newI mets: %s\n', strjoin(newI.mets([1:3 end-2:end])', ' '));
fprintf('RESULT oldMat rxns: %s | newJ rxns: %s\n', strjoin(oldMat.rxns(1:4)', ' '), strjoin(newJ.rxns(1:4)', ' '));
fprintf('RESULT oldXml rxns: %s | newI rxns: %s\n', strjoin(oldXml.rxns(1:4)', ' '), strjoin(newI.rxns(1:4)', ' '));
fprintf('RESULT oldMat order: rxns sorted %d mets sorted %d | oldXml: rxns sorted %d mets sorted %d | newJ rxns sorted %d\n', issorted(oldMat.rxns), issorted(oldMat.mets), issorted(oldXml.rxns), issorted(oldXml.mets), issorted(newJ.rxns));
fprintf('RESULT genes: oldMat %s ... newJ %s\n', strjoin(oldMat.genes(1:3)', ' '), strjoin(newJ.genes(1:3)', ' '));
for p = {{oldMat, newJ, 'iJO1366'}, {oldXml, newI, 'iIT341'}}
    a = p{1}{1}; b = p{1}{2};
    for s = {'max', 'min'}
        sa = optimizeCbModel(a, s{1}); sb = optimizeCbModel(b, s{1});
        fprintf('RESULT FBA %s %s old %.12g (stat %d) new %.12g (stat %d)\n', p{1}{3}, s{1}, sa.f, sa.stat, sb.f, sb.stat);
    end
end
lst = webread('https://bigg.bio/api/v3/models');
fprintf('RESULT webread class %s, fields %s, data class %s size %s\n', class(lst), strjoin(fieldnames(lst)', ','), class(lst.data), mat2str(size(lst.data)));
if isstruct(lst.data), fprintf('RESULT data fields: %s\n', strjoin(fieldnames(lst.data)', ',')); end
try
    x = webread('https://bigg.bio/api/v3/nonexistent');
    fprintf('RESULT 404 webread returned class %s\n', class(x));
catch e
    fprintf('RESULT 404 webread error id [%s]: %s\n', e.identifier, e.message);
end
end
