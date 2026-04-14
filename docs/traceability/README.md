# Requirements Traceability

This directory contains the Demo repo traceability matrix for requirements covered by `tests/testthat/`.

## Files

- `requirements.csv` is the editable source of truth for Demo requirements.
- `generate_matrix.R` scans requirement tags in test files and writes the generated matrix outputs.
- `traceability_matrix.csv` is the generated machine-readable matrix.
- `traceability_matrix.md` is the generated human-readable matrix.
- `evidence/` is reserved for manually curated evidence snapshots that should live with the repo.

## Requirement Tags

Add one or more requirement tags immediately before each `test_that()` block:

```r
# @requirement REQ-001: Modules load without error
test_that("all Demo modules are present as upstream submodules", {
  ...
})
```

The generator maps each tag to the next `test_that()` block. Every `test_that()` block in `tests/testthat/` must have at least one tag, and every tag must reference an ID in `requirements.csv`.

## Run Locally

```bash
Rscript docs/traceability/generate_matrix.R
```

or:

```bash
make traceability
```

The script can run without CI. If `outputs/traceability/system_tests/testthat.xml` exists from `Rscript tests/run_tests.R`, the matrix status uses the JUnit results. Without that artifact, requirements with tagged tests are marked `covered`.

## Updating

1. Edit `requirements.csv` when requirements change.
2. Add or update `# @requirement REQ-...` tags in `tests/testthat/`.
3. Run `Rscript docs/traceability/generate_matrix.R`.
4. Review both generated matrix files before committing.
