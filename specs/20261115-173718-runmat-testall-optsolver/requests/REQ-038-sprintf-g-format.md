# REQ-038: sprintf %g of whole numbers and zero

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (check against
the imported `sprintf` 0.2.0; spec repo only if not covered).

`runmat-f043ad69f` (includes feature 091): `sprintf('%g', 2)` gives `2.` and `sprintf('%g', 0)` gives `0.00000`.
C/MATLAB `%g` gives `2` and `0` (trailing zeros and the decimal point are removed). Reproducer: `results/20261115-runmat-testall-optsolver/probe/rc/optarg/main.m`.
COBRA prints and compares numbers with `%g` widely.
