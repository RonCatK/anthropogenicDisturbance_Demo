# anthropogenicDisturbance_Demo

[![Test Suite](https://github.com/tati-micheletti/anthropogenicDisturbance_Demo/actions/workflows/test-suite.yml/badge.svg)](https://github.com/tati-micheletti/anthropogenicDisturbance_Demo/actions/workflows/test-suite.yml)

This is a repository to run all three modules of the anthropogenic disturbance 
generation (with examples in the Northwest Territories).

Below you will find a step-by-step guide to run it. You will need RStudio or 
another software which supports `.Rproj` files:

1. Download or clone the repository to your computer.
2. Open the file `anthropogenicDisturbance_Demo.Rproj` in RStudio.
3. Open the file `runMe.R`.
4. Run the file line by line to get the results.

If you encounter any problems, please open an Issue with a reproducible example, 
and a detail description of your system so I can provide a bug fix. 

## Testing

The Demo test suite uses `testthat` and small spatial fixtures to check module loading, Demo configuration, event scheduling, input-layer contracts, masking behavior, and reproducibility without running the full download-heavy workflow.

Run the full default suite from the project root:

```sh
Rscript tests/run_tests.R
```

Test reports are written to `outputs/traceability/system_tests/testthat.xml` and `outputs/traceability/system_tests/summary.csv`.

See [`docs/TESTING.md`](docs/TESTING.md) for the test categories, traceability workflow, CI details, and troubleshooting notes.

## Development

For development work, clone the repo with submodules or initialize them after cloning:

```sh
git submodule update --init --recursive
```

Restore the R package environment from `renv.lock`:

```sh
Rscript -e 'install.packages("renv"); renv::restore(project = ".", lockfile = "renv.lock", prompt = FALSE)'
```

On Linux, spatial packages may require system libraries for GDAL, GEOS, PROJ, UDUNITS, curl, SSL, XML, and font rendering. The exact Ubuntu packages used by CI are listed in `.github/workflows/test-suite.yml`.

Before opening a pull request, run:

```sh
Rscript tests/run_tests.R
```

See [`CONTRIBUTING.md`](CONTRIBUTING.md) for the fork, branch, pull request, test, and style expectations.
