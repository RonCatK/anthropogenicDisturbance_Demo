# Contributing

This repo is a Demo workflow for ecological simulation work. Please keep changes small, reproducible, and easy to review.

## Workflow

1. Fork the repository.
2. Create a branch for your change:

```sh
git checkout -b short-description
```

3. Make the change in the Demo repo. Do not edit files under `.reference/`; that directory is only local reference material.
4. Run the relevant tests locally:

```sh
Rscript tests/run_tests.R
```

5. Open a pull request against `main` and describe what changed, why it changed, and which checks you ran.

## CI Before Merge

Pull requests should pass GitHub Actions before merge:

- `Test Suite` runs the Demo test harness with `Rscript tests/run_tests.R`.
- `Lint` runs `lintr::lint_dir("R/")`.

If CI fails, open the failed workflow step first. For test failures, the `test-results` artifact contains `summary.csv` and `testthat.xml`.

## Adding Tests With Features

When a change affects behavior, configuration, spatial inputs, module ordering, reproducibility, or outputs, add or update tests in `tests/testthat/`.

Use the existing helpers in `tests/helpers/setup.R` where possible. Prefer small in-memory spatial fixtures and stubbed external calls over large downloads or long simulations.

Each new `test_that()` block should have a traceability tag immediately above it:

```r
# @requirement REQ-014: Short requirement title
test_that("behavior being checked", {
  ...
})
```

If the change needs a new requirement, add it to `docs/traceability/requirements.csv`, then regenerate the matrix:

```sh
Rscript docs/traceability/generate_matrix.R
```

See `docs/TESTING.md` for the full testing and traceability workflow.

## Code Style

There is no project-specific `.lintr` config at the moment. CI uses lintr defaults on the `R/` directory.

Practical expectations:

- Keep R code readable and close to the style already used in the surrounding file.
- Use descriptive names for ecological objects and simulation parameters.
- Avoid adding network downloads or long-running work to default tests.
- Keep generated outputs and large local data out of commits unless they are intentionally part of the repo.
