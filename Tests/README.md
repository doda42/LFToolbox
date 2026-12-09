# LF Toolbox regression tests

These tests record what the toolbox does on real data, so that changes to the code can be checked
against an earlier version. Every output is summarised (statistics plus a SHA-256 checksum), along
with runtime and peak memory, and runs are compared output by output.

## Quick start

1. Get the test data: the LFToolbox v0.5 sample pack (`LFToolbox0.5_Samples.zip`), from the
   project page https://roboticimaging.org/Tools/LFToolbox/.
2. Tell the tests where things are, in `Tests/LFTestLocalConfig.json` (not under version control):

   ```json
   {
     "WorkRoot": "/path/with/space/for/test/output",
     "SamplePackZip": "/path/to/LFToolbox0.5_Samples.zip"
   }
   ```

   Optional: `PaperDataPath` (calibration tests), `GantryPath` (Stanford gantry light fields),
   `LytroArchivePath` (Lytro camera archives). Tests needing absent data are reported as skipped.
3. In Matlab, from the `Tests` folder:

   ```matlab
   RefDir = LFTestGenerateRef( 'master' );   % reference: run the suite on another version
   RunDir = LFTestRunAll;                    % run the suite on this version
   LFTestCompare( RunDir, RefDir );          % compare
   ```

   On Linux, `Tests/run_tests.sh` runs the suite with a memory cap (default 12 GB, set
   `LFTEST_MEMORY_MAX`) and low CPU priority, so a runaway test can't take the machine down.

A full run takes roughly 10-15 minutes per toolbox version and writes a few GB under `WorkRoot`.
Set `Level` to `'quick'` in the config or options to skip the slower Illum cases.

## How it works

- Each test group runs in its own Matlab process (`matlab -batch`) starting from a clean path, so
  your `startup.m` and other toolbox copies on your path can't affect results, and peak memory can
  be measured per test. Figures are invisible.
- Each run unpacks a fresh copy of the test data; the toolbox writes outputs next to its inputs, so
  the original data is never touched.
- Only one run at a time: a lock file in `WorkRoot` enforces this.
- References are generated, not downloaded: `LFTestGenerateRef` exports another version with
  `git archive` (the repository is untouched) and runs the same tests on it. Generated on the same
  machine and Matlab version, checksums can match exactly.

## Groups

| Group | Covers |
|---|---|
| FileIO | LFReadLFP, LFReadRaw, metadata and ESLF reading / round trips, LFFindFilesRecursive, thumbnail extraction, gantry and archive reading |
| WhiteImages | LFUtilProcessWhiteImages for the F01 and Illum |
| Decode | LFUtilDecodeLytroFolder on the whole sample pack with defaults, plus variants: resampling, dehex, square s,t, precision, colour correction, the Simple decoder, and v0.6 colour options; LFLytroDecodeImage |
| Filters | filter shapes, 2D / 4D frequency-domain filters, shift-sum, histogram equalisation, colour correction, on a synthetic light field |
| Demos | each LFDemo* script, recording the image in every figure |
| Display | each LFDisp* function, headless |
| Calibration | small calibration example and paper calibration sets with default settings: white images, decode, calibrate, rectify, display |
| PaperCal | opt-in, not run by default: the paper's methods (HD, TL, PC-RT, PC-4D) on paper calibration sets, as the paper's runner runs them, with pose evaluation against the robot arm; PC needs the PC add-on in `AddonPaths` |

Groups run in this order; later groups use earlier groups' outputs (e.g. demos load decoded files).
Run PaperCal by name, e.g. `struct( 'Groups', {{'PaperCal'}}, 'AddonPaths', {{'/path/to/addon'}} )`.

## Reading a comparison

`LFTestCompare` classifies each output as `same`, `differs`, `expected`, `new` or `missing`, and
reports tests whose status changed (e.g. pass -> error). Slower runtimes and higher memory are
noted but never fail. The report is saved as `Results/Compare.txt` in the run folder.

Intended changes go in `Tests/ExpectedDiffs.json`, each with a reason. An entry names a group,
test and optionally output (`*` wildcards allowed), and optionally `Fields`, the specific values
allowed to change, and `Change` (e.g. `"new"`: only newly added fields are excused). Keep entries
as narrow as possible, so unintended changes in the same output still show up. The reasons are
material for the CHANGELOG.

## Adding tests

Add a function `Tests/Cases/LFTestGroup<Name>.m` returning a cell array of results from
`LFTestRecord( Name, @() ... )`, and list it in `LFTestGroups.m`. Each test function returns a
struct of named outputs to summarise. Call `LFTestSkip` when optional data is missing. Write tests
against the oldest API you want to compare with (currently v0.5), using `LFTestIsV05` where the
versions genuinely differ.
