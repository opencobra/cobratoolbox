# Contract: certifyFluxSigns (unchanged interface)

`[signClass, margin, report] = certifyFluxSigns(model, v, param)`

- Inputs, defaults (`certTol` 1e-9, `feasTol` from `getCobraSolverParams`, `printLevel` 0),
  outputs, report fields and the classes 0, 1, -1, 2 are unchanged.
- Changed behaviour: an entry that the correction would move outside its bounds, by any
  amount, is held at its previous value and the correction is repeated. Before, an entry moved
  outside by at most `certTol` was accepted and clipped.
- Guarantee kept: a certified entry has a witness that meets every row and bound to `certTol`.
