# Testing

This project uses a `testthat` test harness for the Demo repo. The tests are meant to catch common breakages in the Demo setup without downloading large Google Drive inputs or running the full production simulation.

## Quick Start

From the project root:

```sh
Rscript tests/run_tests.R
```

The runner checks that required R packages are installed, runs all tests in `tests/testthat/`, and writes results to:

- `outputs/traceability/system_tests/testthat.xml`
- `outputs/traceability/system_tests/summary.csv`

Most tests use small in-memory spatial fixtures. The Google Drive-backed `rtmGenerator()` integration test is skipped by default. Run it only when you intentionally want the network-backed check:

```sh
DEMO_RUN_NETWORK_TESTS=true Rscript tests/run_tests.R
```

## Test Categories

- `test-module-loading.R`: checks that the four Demo submodules are present under `modules/`, referenced in `.gitmodules`, and load through `SpaDES.core::simInit()`. This catches missing submodules and broken module entry points.
- `test-config-validation.R`: statically inspects `runMe.R` and module metadata. It checks that `setupProject()` configurations include the expected modules, years, inputs, local submodule paths, and the `getReadySimulationFiles` output needed by downstream modules.
- `test-parameter-ranges.R`: checks that numeric values and file paths declared in `runMe.R` are in sane ranges for the Demo runs. This catches accidental edits to simulation years, rates, run names, or output path wiring.
- `test-event-scheduling.R`: runs the stubbed SpaDES event loop and checks that expected follow-up events are scheduled for the Demo start year. This catches changes in module event names or ordering.
- `test-input-layer-integrity.R`: checks the minimal raster and study-area fixtures, including object classes, CRS, resolution, and extent relationships. It also checks that `anthroDisturbance_DataPrep` keeps the expected geometry contract during init.
- `test-exclusion-masks.R`: checks simple exclusion-mask behavior and verifies that `anthroDisturbance_Generator` receives a `featuresToAvoid` raster aligned to `rasterToMatch`.
- `test-seed-reproducibility.R`: checks that fixed seeds give reproducible study-area fixtures and stubbed end-to-end simulation signatures.
- `test-smoke-run.R`: runs a minimal stubbed SpaDES workflow across the four modules. Heavy or download-backed functions are replaced in the test environment so this remains a small CI-friendly smoke test.
- `test-migrated-unit-tests.R`: ports useful checks from the older `unitTests/tests.R` file, including `studyAreaGenerator()` behavior. The `rtmGenerator()` test in this file is opt-in through `DEMO_RUN_NETWORK_TESTS=true`.

Shared fixture and SpaDES helpers live in `tests/helpers/setup.R`. Testthat helper files in `tests/testthat/` load those helpers and provide static parsing helpers for `runMe.R` and module metadata.

## Adding New Tests

1. Decide which requirement the test covers. If it is a new requirement, add it to `docs/traceability/requirements.csv`.
2. Add a `# @requirement REQ-...` tag immediately before the new `test_that()` block. The traceability generator maps the tag to the next test block.
3. Put the test in the closest existing file in `tests/testthat/`, or create a new `test-*.R` file if the topic is new.
4. Reuse helpers from `tests/helpers/setup.R` when possible. Prefer small fixtures and stubbed heavy functions over large downloads.
5. Run the tests:

```sh
Rscript tests/run_tests.R
```

6. Regenerate the traceability matrix:

```sh
Rscript docs/traceability/generate_matrix.R
```

or:

```sh
make traceability
```

7. Review `docs/traceability/traceability_matrix.md` and `docs/traceability/traceability_matrix.csv` before committing.

Template:

```r
# @requirement REQ-014: Short requirement title
test_that("plain-language behavior being checked", {
  objects <- demo_fixture_objects()

  result <- some_function(objects$rasterToMatch)

  expect_s4_class(result, "SpatRaster")
  expect_identical(terra::crs(result), terra::crs(objects$rasterToMatch))
})
```

## Traceability

Traceability files live in `docs/traceability/`.

- `requirements.csv` is the editable requirement list.
- `generate_matrix.R` scans `# @requirement REQ-...` tags in `tests/testthat/`.
- `traceability_matrix.csv` and `traceability_matrix.md` are generated outputs.

Each `test_that()` block should have at least one requirement tag. If `outputs/traceability/system_tests/testthat.xml` exists from a recent test run, the generator uses that JUnit file to mark requirement status. Without the JUnit file, tagged requirements are marked as covered but not tied to a fresh run result.

## CI

Two GitHub Actions workflows currently run on pushes and pull requests targeting `main`.

`Test Suite` (`.github/workflows/test-suite.yml`) does the following:

1. Checks out the repo with submodules recursively.
2. Installs Ubuntu spatial/system libraries needed by R packages such as `terra`, `sf`, and `units`.
3. Sets up R.
4. Caches renv packages.
5. Runs `renv::restore(project = ".", lockfile = "renv.lock", prompt = FALSE)`.
6. Runs `Rscript tests/run_tests.R`.
7. Uploads `testthat.xml` and `summary.csv` as a `test-results` artifact, even when tests fail.

To read CI results, open the failed workflow run, then the failing step. Test failures are usually in the `Run tests` log. For a compact machine-readable summary, download the `test-results` artifact and inspect `summary.csv` or `testthat.xml`.

`Lint` (`.github/workflows/lint.yml`) installs `lintr` if needed and runs `lintr::lint_dir("R/")`. There is no `.lintr` config in this repo, so this uses lintr defaults for files under `R/`.

## Troubleshooting

### Submodules are not initialized

Symptoms include missing module directories, missing `modules/<module>/<module>.R`, or failures in `test-module-loading.R` / `test-config-validation.R`.

Run:

```sh
git submodule update --init --recursive
```

### renv is not restored

Symptoms include errors such as "Missing required test packages" for `testthat`, `withr`, `terra`, `data.table`, `digest`, `SpaDES.core`, `reproducible`, or `Require`.

Run:

```sh
Rscript -e 'install.packages("renv"); renv::restore(project = ".", lockfile = "renv.lock", prompt = FALSE)'
```

### Spatial libraries are missing

Symptoms often mention GDAL, GEOS, PROJ, UDUNITS, `terra`, `sf`, or `units` during package installation or loading.

On Ubuntu, install the same system libraries used in CI:

```sh
sudo apt-get update
sudo apt-get install -y --no-install-recommends \
  libgdal-dev gdal-bin libgeos-dev libproj-dev libudunits2-dev \
  libcurl4-openssl-dev libssl-dev libxml2-dev \
  libfontconfig1-dev libharfbuzz-dev libfribidi-dev
```

On macOS or Windows, install the equivalent geospatial system dependencies for your R setup, then rerun `renv::restore()`.

### Network-backed test is skipped

This is expected for normal local and CI runs. The `rtmGenerator()` test is skipped unless `DEMO_RUN_NETWORK_TESTS=true` is set.
