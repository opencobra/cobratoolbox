function runIgemRNACsvRegression(mode, fixtureDir, workDir, induceFailure)
% Reproduce IgemRNA regression tests from text fixtures without writing into
% the source tree. Only the legacy spreadsheet interface needs transient XLS.
% workDir must be a new directory returned by tempname.
if nargin < 4, induceFailure = false; end
assert(~isfolder(workDir), 'Test work directory already exists.');
parent = fileparts(workDir);
assert(strcmpi(char(java.io.File(parent).getCanonicalPath()), ...
               char(java.io.File(tempdir).getCanonicalPath())), ...
       'Only a fresh tempdir child can be cleaned up.');
oldDir = pwd;
mkdir(workDir);
guard = onCleanup(@()cleanWorkDir(oldDir, workDir));
modelDir = fullfile(workDir,'resultsPostOptimization','contextSpecificModels');
mkdir(modelDir);
cd(workDir);

% Materialize input CSVs as transient reaction-list spreadsheets. Preserve
% cells as text; the existing iGEMRNA functions parse bounds/fluxes with str2double.
toXls(fullfile(fixtureDir,'SRR8994357_WT.csv'),fullfile(modelDir,'SRR8994357_WT.xls'));
if induceFailure, error('IgemRNA:CleanupProbe','Deliberate assertion failure after writing fixture'); end
switch mode
    case 'flux'
        toXls(fullfile(fixtureDir,'SRR8994378_S47D.csv'),fullfile(modelDir,'SRR8994378_S47D.xls'));
        calculateFluxShifts({'SRR8994357_WT'},{'SRR8994378_S47D'});
        result = fullfile(workDir,'resultsPostOptimization','fluxShifts','SRR8994378_S47D_flux_shifts.xls');
        compareReference(result,fullfile(fixtureDir,'expected_flux_shifts.csv'));
        % Target=All, with two valid inputs and another lacking flux columns.
        toyXls(modelDir,'toySource.xls',{'Reaction','MinFlux','MaxFlux'; 'R1','1','2'; 'R2','0','0'; 'R3','2','4'; 'R4','0','0'});
        toyXls(modelDir,'toyTarget.xls',{'Reaction','MinFlux','MaxFlux'; 'R1','2','1'; 'R2','3','5'; 'R3','0','0'; 'R4','0','0'});
        toyXls(modelDir,'toyBroken.xls',{'Reaction';'R1';'R2'});
        % Isolate toy inputs from the full-size reference models.
        movefile(fullfile(modelDir,'SRR8994357_WT.xls'),fullfile(workDir,'SRR8994357_WT.xls'));
        movefile(fullfile(modelDir,'SRR8994378_S47D.xls'),fullfile(workDir,'SRR8994378_S47D.xls'));
        printed = evalc('calculateFluxShifts({''toySource''},''All'');');
        t = readcell(fullfile(workDir,'resultsPostOptimization','fluxShifts','toyTarget_flux_shifts.xls'));
        assert(contains(printed,'MinFlux'));
        assert(isequal(t(2:end,1),{'R1';'R2';'R3';'R4'}));
        assert(isequal(t(2:end,6),{2;'up';'down';1}));
        assert(isequal(t(2:end,7),{0.5;'up';'down';1}));
        assert(isequal(t(2:end,4:5),{1,2;0,0;2,4;0,0}));
    case 'nonflux'
        filterNonFluxReactions('WT');
        result = fullfile(workDir,'resultsPostOptimization','nonFluxReactions','nonFluxReactionsWT.xls');
        compareReference(result,fullfile(fixtureDir,'expected_nonflux.csv'));
        toyXls(modelDir,'first_toy.xls',{'Reaction','LowerBound','UpperBound';'R1','0','0';'R2','0','0';'R3','-1','1';'R4','0','2'});
        toyXls(modelDir,'second_toy.xls',{'Reaction','LowerBound','UpperBound';'R1','0','0';'R2','-1','0';'R3','0','0';'R4','1','2'});
        filterNonFluxReactions('toy');
        result = fullfile(workDir,'resultsPostOptimization','nonFluxReactions','nonFluxReactionstoy.xls');
        assert(isequal(sort(sheetnames(result)),sort(["first_toy";"second_toy";"Common_toy"])));
        assertIds(result,'first_toy',{'Reaction';'R1';'R2'});
        assertIds(result,'second_toy',{'Reaction';'R1';'R3'});
        assertIds(result,'Common_toy',{'Reaction';'R1'});
    case 'rate'
        filterRateLimittingReactions('WT');
        result = fullfile(workDir,'resultsPostOptimization','rateLimittingReactions','_rate_limitting_reactionsWT.xls');
        compareReference(result,fullfile(fixtureDir,'expected_rate_limiting.csv'));
        toyXls(modelDir,'first_toy.xls',{'Reaction','UpperBound','MaxFlux','GPR';'R1','10','10','g1';'R2','5','5','g2';'R3','8','5','g3';'R4','1000','1000','g4';'R5','0','0','g5';'R6','7','7',''});
        toyXls(modelDir,'second_toy.xls',{'Reaction','UpperBound','MaxFlux','GPR';'R1','10','10','g1';'R2','5','4','g2';'R3','8','5','g3';'R4','1000','1000','g4';'R5','0','0','g5';'R6','7','7',''});
        filterRateLimittingReactions('toy');
        result = fullfile(workDir,'resultsPostOptimization','rateLimittingReactions','_rate_limitting_reactionstoy.xls');
        assert(isequal(sort(sheetnames(result)),sort(["first_toy";"second_toy";"Common_toy"])));
        assertIds(result,'first_toy',{'Reaction';'R1';'R2'});
        assertIds(result,'second_toy',{'Reaction';'R1'});
        assertIds(result,'Common_toy',{'Reaction';'R1'});
        toyXls(modelDir,'noMaxFlux.xls',{'Reaction','UpperBound';'R1','10';'R2','5'});
        printed = evalc('filterRateLimittingReactions(''noMaxFlux'');');
        assert(contains(printed,'MaxFlux'));
        result=fullfile(workDir,'resultsPostOptimization','rateLimittingReactions','_rate_limitting_reactionsnoMaxFlux.xls');
        assert(isequal(readcell(result,'Sheet','Common_noMaxFlux'),{'Reaction','UpperBound'}));
    otherwise
        error('IgemRNA:UnknownTest','Unknown test mode: %s',mode);
end
fprintf('IgemRNA %s: PASS\n',mode);
end

function toXls(csvFile, xlsFile)
% Force all fixture fields to string, preserving identifiers, numeric text,
% formulas and empty cells. A CSV has only the required Reaction List sheet.
opts=detectImportOptions(csvFile,'VariableNamingRule','preserve','TextType','string');
opts=setvartype(opts,opts.VariableNames,'string');
t=readtable(csvFile,opts);
s=string(table2cell(t)); s(ismissing(s))="";
writecell([t.Properties.VariableNames;cellstr(s)],xlsFile,'Sheet','Reaction List');
end

function toyXls(folder, filename, data)
% Store test fixtures as plain code/CSV, create XLS only in the temporary sandbox.
csv=fullfile(fileparts(folder),[filename '.csv']);
writecell(data,csv);
toXls(csv,fullfile(folder,filename));
end

function compareReference(xls, csv)
assert(isfile(xls),'Function did not create its result here: %s',xls);
actual=readtable(xls);
opts=detectImportOptions(csv,'TextType','string');
opts=setvartype(opts,opts.VariableNames,'string');
expected=readtable(csv,opts);
assert(isequal(actual.Properties.VariableNames,expected.Properties.VariableNames),'Header mismatch for %s',csv);
assert(isequal(size(actual),size(expected)),'Shape mismatch for %s: actual %dx%d vs reference %dx%d',csv,height(actual),width(actual),height(expected),width(expected));
a=preciseText(actual); b=preciseText(expected);
% MATLAB's old MAT references stored undefined categorical annotations.
% The CSV conversion renders them as the literal "<undefined>"; the XLS
% interface renders the corresponding empty cell. Normalize only these
% three known annotation columns, never fluxes or other data.
unknownAnnotationColumns=ismember(expected.Properties.VariableNames,{'GPR','Subsystem','ECNumber'});
for j=find(unknownAnnotationColumns)
    a(a(:,j)=="<undefined>",j)="";
    b(b(:,j)=="<undefined>",j)="";
end
a(ismissing(a))=""; b(ismissing(b))="";
% Exact text match; numeric comparisons are limited to numeric value fields,
% not IDs, gene rules, descriptions or reaction equations.
ok=a==b;
numericCols=contains(lower(string(expected.Properties.VariableNames)),["flux","bound","objective","confidence","ratio"]);
for j=find(numericCols)
    x=str2double(a(:,j)); y=str2double(b(:,j));
    ok(:,j)=ok(:,j)|(isfinite(x)&isfinite(y)&abs(x-y)<=1e-8.*max(1,abs(y)));
end
if ~all(ok,'all')
    [r,c]=find(~ok,1);
    error('IgemRNA:ReferenceMismatch','%s: %d mismatches; first row %d column %s: actual "%s", expected "%s"',csv,sum(~ok,'all'),r,expected.Properties.VariableNames{c},a(r,c),b(r,c));
end
fprintf('Reference %s: %d rows x %d columns checked\n',csv,height(actual),width(actual));
end

function assertIds(file, sheet, expected)
values=readcell(file,'Sheet',sheet);
assert(isequal(values(:,1),expected));
end

function cleanWorkDir(oldDir, workDir)
cd(oldDir);
% workDir was created fresh inside tempdir by this test only.
if isfolder(workDir), rmdir(workDir,'s'); end
end

function out=preciseText(t)
raw=table2cell(t); out=strings(size(raw));
for k=1:numel(raw)
    v=raw{k};
    if isempty(v)||isa(v,'missing')
        out(k)="";
    elseif isnumeric(v)&&isscalar(v)
        out(k)=string(sprintf('%.17g',v));
    else
        out(k)=string(v);
    end
end
end