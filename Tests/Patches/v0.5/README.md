# Test-only patches for v0.5

Functions here are put ahead of the toolbox on the path when the regression tests run v0.5
(LFToolboxVersion starting 'v0.5'), and recorded in the run's provenance. They never change the
toolbox. Each fixes a v0.5 bug that would otherwise stop tests from producing a reference, with
the smallest change possible; each marks its changes with REGRESSION-TEST PATCH.

- LFCalInit.m: for rectangular checkerboards, skip the two transposing corner reorientations and
  keep the detector's order (from v0.6 8c34d5f). Without it v0.5 can't calibrate rectangular boards
  in some orientations. Unchanged wherever v0.5 already succeeded.
- struct2array.m: stands in for the Matlab function of that name, removed from recent releases;
  v0.5 rectification uses it.
