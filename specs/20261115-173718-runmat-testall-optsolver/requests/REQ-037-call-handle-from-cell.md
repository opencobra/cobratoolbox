# REQ-037: calling a function handle taken from a cell, h{k}(args)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: matlab-interface-spec (unless covered), then RunMat.

`h = {@sin}; v = h{1}(0);` RunMat (`runmat-f043ad69f`): `RunMat:InvalidObjectSubscriptBase: value does not support this
subscript`. Reproducer: `results/20261115-runmat-testall-optsolver/probe/rc/optarg/main.m` (last line). Found while triaging COBRA testAll failures.

Specify: `c{k}(args)` for a cell element holding a function handle (named and anonymous), with 0, 1 and several
outputs; `s.f(args)` where field f holds a handle; `c{k}()` with no arguments.
