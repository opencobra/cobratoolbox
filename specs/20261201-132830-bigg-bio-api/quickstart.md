# Quickstart: validating the BiGG move

Prerequisites: MATLAB with the toolbox initialised (`initCobraToolbox(false)`), an LP solver, and
network access to `https://bigg.bio`.

## 1. The tests

```matlab
runScriptFile('testListBiGGModels.m')   % offline sections always; network section if bigg.bio is reachable
runScriptFile('testLoadBiGGModel.m')
```

Expected: both pass. Without a network, the network sections are skipped as "requirements not
met", not failed. On `develop` both fail (research R1).

## 2. The list keeps its layout

```matlab
data = jsondecode(listBiGGModels());
isfield(data, 'results_count') && numel(data.results) == data.results_count   % true
any(strcmp({data.results.bigg_id}, 'e_coli_core'))                             % true
```

## 3. A model in the old .mat layout

```matlab
cd(fullfile(CBTDIR, 'test', 'models'));
oldModel = getDistributedModel('iJO1366.mat');      % the old BiGG download
newModel = loadBiGGModel('iJO1366');                % BiGG 2026, converted
isequal(fieldnames(oldModel), fieldnames(newModel))  % true, same order
structfun(@class, newModel, 'UniformOutput', false)  % the classes of data-model.md
any(contains([newModel.rxns; newModel.mets], '__iJO1366__'))   % false
```

Expected: one warning `COBRA:loadBiGGModel:renamedIDs` for `1tdecg3p_p` (research R6), and the
FBA maximum 0.982371812727, minimum 0, as for `oldModel`.

## 4. The SBML layout and readCbModel

```matlab
m = loadBiGGModel('iIT341', 'sbml');               % mets like 'atp[c]', FBA max 0.692812693473487
r = readCbModel('iIT341', 'fileType', 'BiGGSBML'); % same model as m
```

## 5. Evidence of the content changes (research)

The scripts in `verification/research/` compare archived copies of the old downloads with the new
files. The archived copies were taken from the Internet Archive and are not committed:
- `web.archive.org/web/20261118164432id_/https://bigg.ucsd.edu/static/models/e_coli_core.mat` (gzip-compressed);
- `web.archive.org/web/20240605221222id_/http://bigg.ucsd.edu/static/models/iJR904.mat`;
- `web.archive.org/web/20260926203948id_/https://bigg.ucsd.edu/api/v2/models`.
