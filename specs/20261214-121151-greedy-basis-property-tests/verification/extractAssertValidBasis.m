% extractAssertValidBasis: copies the local function assertValidBasis out of the two greedy tests into
% verification/assertValidBasis.m, so verification scripts can call the same text; asserts that the
% text is byte-identical in both tests and in the copy (tasks T007, T013).
testDir = fullfile(fileparts(which('initCobraToolbox')), 'test', 'verifiedTests', 'analysis', 'testTopology');
here = fileparts(mfilename('fullpath'));
marker = 'function verdict = assertValidBasis(';
texts = cell(1, 2);
files = {'testGreedyExtremeRayBasis.m', 'testGreedyExtremeRayBasisResume.m'};
for k = 1:2
    source = fileread(fullfile(testDir, files{k}));
    first = strfind(source, marker);
    assert(numel(first) == 1, '%s: expected one definition of assertValidBasis, found %d.', files{k}, numel(first));
    texts{k} = source(first:end);   % the last local function of the file
end
assert(strcmp(texts{1}, texts{2}), 'assertValidBasis differs between %s and %s.', files{:});
copyFile = fullfile(here, 'assertValidBasis.m');
fid = fopen(copyFile, 'w');
fwrite(fid, texts{1});
fclose(fid);
clear assertValidBasis
assert(strcmp(fileread(copyFile), texts{1}), 'The copy differs from the tests.');
fprintf('assertValidBasis: identical in both tests (%d bytes); copied to %s\n', numel(texts{1}), copyFile);
