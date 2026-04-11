#!/usr/bin/env Rscript

# Demo test harness entry point. Run from the project root with:
#   Rscript tests/run_tests.R

`%||%` <- function(a, b) {
  if (is.null(a)) b else a
}

restore_library_paths <- function() {
  candidates <- character()

  if (exists("._oldLibPaths", envir = .GlobalEnv, inherits = FALSE)) {
    candidates <- c(candidates, get("._oldLibPaths", envir = .GlobalEnv))
  }
  if (exists(".oldLibPaths", envir = .GlobalEnv, inherits = FALSE)) {
    candidates <- c(candidates, get(".oldLibPaths", envir = .GlobalEnv))
  }

  candidates <- c(
    candidates,
    Sys.getenv("R_LIBS_USER", unset = NA_character_),
    .Library.site,
    .Library
  )
  candidates <- candidates[!is.na(candidates) & nzchar(candidates)]
  candidates <- unique(normalizePath(candidates, winslash = "/", mustWork = FALSE))
  candidates <- candidates[dir.exists(candidates)]
  if (length(candidates)) {
    .libPaths(candidates)
  }
}

restore_library_paths()

Sys.setenv(
  R_PROFILE = "/dev/null",
  R_PROFILE_USER = "/dev/null",
  R_ENVIRON = "/dev/null",
  R_ENVIRON_USER = "/dev/null",
  NOT_CRAN = "true"
)

options(
  repos = c(CRAN = "https://cloud.r-project.org"),
  spades.DTthreads = 1,
  reproducible.useMemoise = FALSE
)

required_packages <- c(
  "testthat", "withr", "terra", "data.table", "digest",
  "SpaDES.core", "reproducible", "Require"
)

missing_packages <- required_packages[!vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing_packages)) {
  stop(
    "Missing required test packages: ",
    paste(missing_packages, collapse = ", "),
    "\nInstall dependencies before running tests.",
    call. = FALSE
  )
}

script_arg <- commandArgs(FALSE)
script_file <- sub("^--file=", "", script_arg[grepl("^--file=", script_arg)][1])
if (is.na(script_file) || !nzchar(script_file)) {
  script_file <- "tests/run_tests.R"
}
project_root <- normalizePath(file.path(dirname(script_file), ".."), winslash = "/", mustWork = TRUE)
setwd(project_root)
Sys.setenv(DEMO_PROJECT_ROOT = project_root)

report_root <- file.path(project_root, "outputs", "traceability", "system_tests")
dir.create(report_root, recursive = TRUE, showWarnings = FALSE)
junit_path <- file.path(report_root, "testthat.xml")

reporter <- testthat::MultiReporter$new(list(
  testthat::SummaryReporter$new(),
  testthat::JunitReporter$new(file = junit_path)
))

results <- testthat::test_dir(
  path = file.path(project_root, "tests", "testthat"),
  reporter = reporter,
  stop_on_failure = FALSE,
  stop_on_warning = FALSE
)

summary_path <- file.path(report_root, "summary.csv")
summary_df <- as.data.frame(results)
summary_df[] <- lapply(summary_df, function(col) {
  if (is.list(col)) {
    vapply(col, function(x) paste(utils::capture.output(str(x, give.attr = FALSE)), collapse = " "), character(1))
  } else {
    col
  }
})
utils::write.csv(summary_df, summary_path, row.names = FALSE)

failed <- if ("failed" %in% names(summary_df)) sum(as.numeric(summary_df$failed), na.rm = TRUE) else 0
errors <- if ("error" %in% names(summary_df)) sum(as.numeric(summary_df$error), na.rm = TRUE) else 0

message("JUnit report: ", junit_path)
message("Summary report: ", summary_path)

if (failed > 0 || errors > 0) {
  quit(save = "no", status = 1, runLast = FALSE)
}

quit(save = "no", status = 0, runLast = FALSE)
