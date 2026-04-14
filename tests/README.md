# Demo Test Harness

This directory contains the Demo repo testthat harness ported from the thesis helper workflow and adapted to the flat Demo project layout.

## Structure

- `run_tests.R`: top-level runner. Run it from the project root with `Rscript tests/run_tests.R`.
- `helpers/setup.R`: shared package loading, temporary paths, tiny spatial fixtures, and SpaDES sim helpers.
- `testthat/`: testthat-convention test files.

The default suite targets the upstream `tati-micheletti/*` submodules vendored under `modules/` and the Demo repo's `runMe.R` module contract. It avoids modifying module code and avoids running full Google Drive downloads by default.

## Test Groups

- `test-module-loading.R`: verifies all four Demo modules are present and load via `SpaDES.core::simInit()`.
- `test-event-scheduling.R`: verifies module `init` events schedule the expected follow-up events.
- `test-seed-reproducibility.R`: verifies deterministic fixture study-area and stubbed SpaDES run behavior.
- `test-input-layer-integrity.R`: verifies CRS, extent, and resolution contracts for minimal Demo fixtures.
- `test-exclusion-masks.R`: verifies masked cells are excluded in fixture disturbance candidates and the Generator receives an aligned exclusion layer.
- `test-smoke-run.R`: runs a minimal end-to-end SpaDES event loop with external/download-heavy functions stubbed inside the test sim environment.
- `test-migrated-unit-tests.R`: ports useful coverage from `unitTests/tests.R`; the network-backed `rtmGenerator()` check is opt-in.

## Running

```sh
Rscript tests/run_tests.R
```

Reports are written to:

- `outputs/traceability/system_tests/testthat.xml`
- `outputs/traceability/system_tests/summary.csv`

To run the Google Drive-backed RTM integration test:

```sh
DEMO_RUN_NETWORK_TESTS=true Rscript tests/run_tests.R
```

The existing `unitTests/` directory is preserved as-is for comparison while the new harness uses the standard `tests/testthat/` layout.
