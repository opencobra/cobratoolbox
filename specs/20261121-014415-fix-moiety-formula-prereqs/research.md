# Research: Conserved moiety formulas on a model with real data

**Feature**: `20261121-014415-fix-moiety-formula-prereqs` | **Date**: 2026-11-21

No NEEDS CLARIFICATION markers were raised in the spec. This file records what was established
before planning: the evidence for each defect, the resolution of the spec's one open assumption,
and why the result is wanted.

## Why the formulas are wanted

A conserved moiety is a set of atoms no reaction splits. Because it is a set of atoms it has a
formula, and therefore a mass, and because it is never split its route through the network is a
connected walk rather than a hyperedge: it leaves exactly one metabolite and arrives in exactly
one. Those two facts are what make a moiety the right object to reason about matter moving through
a network, and the mass is what makes the reasoning quantitative.

The consumer that prompted this feature is a metabolic map layout. Treat the matter moving along an
edge as a particle of mass *m* travelling at speed *v*, where *v* is the reaction rate. At constant
speed the force on it is purely normal — it changes direction, not magnitude — with

    |F| = m v² κ

for curvature κ. The impulse, the accumulated force needed to change its momentum along an edge, is
then

    J = ∫ |F| dt = ∫ m v² κ (ds / v) = m v ∫ κ ds = m v Δθ

momentum times total turn angle. Minimising the summed impulse over a drawing makes heavy moieties
moving fast travel straight and leaves light moieties moving slowly to take the curvature. The
weight is *m v*, which is why the moiety masses are needed and why a reaction rate alone will not
do.

None of that is in scope here. It is recorded because it is the reason the three defects below were
worth fixing rather than working around.

## Defect 1 — the rxnfile checker throws while reporting

`src/dataIntegration/chemoInformatics/RXN/checkRXNFiles.m`, in the loop over reactions, sets a flag
when an rxnfile's substrate and product atom elements disagree, then prints a message. The print
uses two names it does not have:

- `RXNfileName` is not a variable of the function. The identifier in scope is `rxn`, assigned at
  line 101 and used by every other message in the same loop.
- `rxnFormula` is a cell array returned by `printRxnFormula`, and it is assigned only inside a
  different branch (the atom-parity check). It is therefore neither reliably in scope nor printable
  with `%s`.

**Evidence**: on the iDopaNeuroC corpus the call dies with `Unrecognized function or variable
'RXNfileName'`, raised from this line, after correctly printing the preceding diagnostics for the
same reaction. Because the error aborts the run, each malformed rxnfile is discovered by a separate
run; more than 50 were found this way before the approach was abandoned.

**Resolution**: name the reaction `rxn` and obtain the formula locally with `printRxnFormula` as
line 128 does, indexing the cell. The flag assignment above it is already correct and is not
touched.

## Defect 2 — the element reference data is absent

`src/analysis/topology/conservedMoieties/constructElementalMatrix.m` begins its work with
`load atomicNumbers.mat`, and that file is not in the repository. The function cannot run at all,
for any caller, on any model.

**Evidence, and the spec's open assumption now settled**: the file was tracked and was deleted by
commit `008e0e4f5` (Ronan Fleming, 2020-10-31, *"optimizeCbModel supports optimizeCardinality"*).
The same commit moved `generateMoietyMoleculeNetwork.m`,
`identifyConservedMoietiesLegacyInterface.m` and `identifyConservedMoietiesOld.m` into `old/`. The
deletion was collateral to that reorganisation rather than a decision about the data: the commit is
about `optimizeCbModel`, nothing replaced the file, and `constructElementalMatrix.m` was left
loading it. The spec's assumption that it was lost rather than retired is therefore no longer an
assumption.

The blob at the parent commit is 741 bytes and md5 `93caf19f1b54a5d24aa4f6d3f589ba99`, identical to
the copies in three older local toolboxes. It holds `s`, the element symbols, and `n`, their atomic
numbers.

**Resolution**: restore that exact blob to the path its loader names.

## Defect 3 — an empty formula is indexed

`src/reconstruction/modelGeneration/massBalance/numAtomsOfElementInFormula.m` tests
`~isletter(formula(1))` to warn about a reversed formula convention, without first checking the
formula is non-empty.

**Evidence**: `constructElementalMatrix` calls it once per metabolite per element, so any model
with an unknown formula fails with `Index exceeds array bounds`. iDopaNeuroC has such metabolites
and the toolbox already marks them in `model.missingFormulaeBool`; the field exists precisely
because incomplete formulas are expected.

**Resolution**: an empty or whitespace-only formula contains zero atoms of any element. Return 0
before the convention check rather than guarding the check alone, so the function is total over its
documented input.

## Alternatives considered

- **Pre-filtering malformed rxnfiles outside the toolbox.** This is what was done while the defect
  stood: copy the corpus, run, read the name out of the crash, set that file aside, run again. It
  works and it touches nothing, but it costs one full run per bad file and leaves the defect for
  the next person. Rejected once the repository became the place to fix it.
- **Shadowing the faulty functions from the caller's path.** Rejected: the constitution forbids
  shadowing, and it was a shadowed overlay of `optimizeCbModel` that caused an unrelated loss of
  time earlier in this same work.
- **Treating an empty formula as an error at the caller.** Rejected: it would push the check into
  every caller, and the function's own contract already implies a count of zero for a formula with
  no atoms.
- **Regenerating the element data rather than restoring it.** Rejected: the original blob is
  available and identical across four independent copies, so restoring it is exact and
  reviewable, while regenerating invites a silent difference in element coverage or ordering.
