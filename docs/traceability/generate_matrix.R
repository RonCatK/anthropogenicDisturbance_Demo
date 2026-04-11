#!/usr/bin/env Rscript

# Generate the Demo traceability matrix from requirements.csv plus requirement
# tags in tests/testthat. The script is intentionally standalone and uses only
# base R so it can run locally without CI-specific dependencies.

`%||%` <- function(a, b) {
  if (is.null(a) || length(a) == 0 || (length(a) == 1 && is.na(a))) b else a
}

args <- commandArgs(trailingOnly = TRUE)
opt <- list(
  requirements = "docs/traceability/requirements.csv",
  tests_dir = "tests/testthat",
  junit = "outputs/traceability/system_tests/testthat.xml",
  out_csv = "docs/traceability/traceability_matrix.csv",
  out_md = "docs/traceability/traceability_matrix.md"
)

for (arg in args) {
  if (grepl("^--requirements=", arg)) opt$requirements <- sub("^--requirements=", "", arg)
  if (grepl("^--tests-dir=", arg)) opt$tests_dir <- sub("^--tests-dir=", "", arg)
  if (grepl("^--junit=", arg)) opt$junit <- sub("^--junit=", "", arg)
  if (grepl("^--out-csv=", arg)) opt$out_csv <- sub("^--out-csv=", "", arg)
  if (grepl("^--out-md=", arg)) opt$out_md <- sub("^--out-md=", "", arg)
}

required_cols <- c("id", "tier", "requirement", "acceptance", "cadence")
requirements <- utils::read.csv(opt$requirements, stringsAsFactors = FALSE, check.names = FALSE)
missing_cols <- setdiff(required_cols, names(requirements))
if (length(missing_cols)) {
  stop("Requirements file missing columns: ", paste(missing_cols, collapse = ", "), call. = FALSE)
}

repo_as_of <- tryCatch(
  {
    out <- suppressWarnings(system2("git", c("log", "-1", "--format=%cs"), stdout = TRUE, stderr = TRUE))
    out <- trimws(out)
    if (length(out) && grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", out[[1]])) out[[1]] else format(Sys.Date(), "%Y-%m-%d")
  },
  error = function(e) format(Sys.Date(), "%Y-%m-%d")
)

extract_test_title <- function(line) {
  m <- regexec('test_that\\s*\\(\\s*"([^"]+)"', line, perl = TRUE)
  hit <- regmatches(line, m)[[1]]
  if (length(hit) >= 2) hit[[2]] else NA_character_
}

extract_requirement_tag <- function(line) {
  m <- regexec("^\\s*#\\s*@requirement\\s+([A-Za-z0-9_-]+)(?::\\s*(.*))?\\s*$", line, perl = TRUE)
  hit <- regmatches(line, m)[[1]]
  if (length(hit) >= 2) {
    label <- if (length(hit) >= 3) hit[[3]] else ""
    return(list(id = hit[[2]], label = label %||% ""))
  }
  NULL
}

scan_test_file <- function(path) {
  lines <- readLines(path, warn = FALSE)
  pending <- list()
  out <- list()

  for (i in seq_along(lines)) {
    tag <- extract_requirement_tag(lines[[i]])
    if (!is.null(tag)) {
      pending[[length(pending) + 1]] <- tag
      next
    }

    title <- extract_test_title(lines[[i]])
    if (is.na(title)) next

    if (!length(pending)) {
      out[[length(out) + 1]] <- data.frame(
        requirement_id = NA_character_,
        tag_label = NA_character_,
        test_file = path,
        test_line = i,
        test_name = title,
        stringsAsFactors = FALSE
      )
    } else {
      for (tag_item in pending) {
        out[[length(out) + 1]] <- data.frame(
          requirement_id = tag_item$id,
          tag_label = tag_item$label,
          test_file = path,
          test_line = i,
          test_name = title,
          stringsAsFactors = FALSE
        )
      }
      pending <- list()
    }
  }

  if (!length(out)) {
    return(data.frame(
      requirement_id = character(),
      tag_label = character(),
      test_file = character(),
      test_line = integer(),
      test_name = character(),
      stringsAsFactors = FALSE
    ))
  }

  do.call(rbind, out)
}

scan_tests <- function(tests_dir) {
  files <- list.files(tests_dir, pattern = "^test.*\\.R$", full.names = TRUE)
  files <- sort(files)
  if (!length(files)) {
    return(data.frame(
      requirement_id = character(),
      tag_label = character(),
      test_file = character(),
      test_line = integer(),
      test_name = character(),
      stringsAsFactors = FALSE
    ))
  }
  do.call(rbind, lapply(files, scan_test_file))
}

xml_attr <- function(line, attr) {
  m <- regexec(paste0('(?:^|\\s)', attr, '="([^"]*)"'), line, perl = TRUE)
  hit <- regmatches(line, m)[[1]]
  if (length(hit) >= 2) hit[[2]] else NA_character_
}

junit_name <- function(x) {
  x <- gsub("[^A-Za-z0-9]+", "_", x)
  x <- gsub("^_+|_+$", "", x)
  x
}

parse_junit <- function(path) {
  if (!file.exists(path)) {
    return(list(available = FALSE, path = path, by_name = data.frame(), summary = paste0(path, " (missing)")))
  }

  lines <- readLines(path, warn = FALSE)
  testcase_starts <- grep("<testcase\\b", lines)
  blocks <- character()

  for (start in testcase_starts) {
    block <- lines[[start]]
    if (!grepl("/>\\s*$", block) && !grepl("</testcase>", block, fixed = TRUE)) {
      end <- start
      while (end < length(lines) && !grepl("</testcase>", lines[[end]], fixed = TRUE)) {
        end <- end + 1
      }
      block <- paste(lines[start:end], collapse = "\n")
    }
    blocks <- c(blocks, block)
  }

  tests <- length(blocks)
  names <- vapply(blocks, xml_attr, character(1), attr = "name")
  failures <- grepl("<failure\\b", blocks)
  errors <- grepl("<error\\b", blocks)
  skipped <- grepl("<skipped\\b", blocks)
  status <- ifelse(failures | errors, "failed", ifelse(skipped, "skipped", "passed"))

  by_name <- data.frame(test_name = names, junit_name = junit_name(names), status = status, stringsAsFactors = FALSE)
  by_name <- by_name[!is.na(by_name$test_name) & nzchar(by_name$test_name), , drop = FALSE]

  list(
    available = TRUE,
    path = path,
    by_name = by_name,
    summary = sprintf(
      "%s (%s tests; %s failed; %s errors; %s skipped)",
      path,
      tests,
      sum(failures),
      sum(errors),
      sum(skipped)
    )
  )
}

collapse_unique <- function(x) {
  x <- unique(x[!is.na(x) & nzchar(x)])
  if (!length(x)) "" else paste(x, collapse = "; ")
}

escape_md <- function(x) {
  x <- as.character(x)
  x <- gsub("\\|", "\\\\|", x)
  x <- gsub("\n", " ", x, fixed = TRUE)
  x
}

write_markdown_table <- function(df, path) {
  display_cols <- c(
    "id", "tier", "requirement", "acceptance", "tests", "evidence", "status", "cadence", "as_of"
  )
  md <- c(
    "# Traceability Matrix",
    "",
    paste0("Generated from `docs/traceability/requirements.csv` and `tests/testthat/` on `", repo_as_of, "`."),
    "",
    paste0("| ", paste(display_cols, collapse = " | "), " |"),
    paste0("| ", paste(rep("---", length(display_cols)), collapse = " | "), " |")
  )

  for (i in seq_len(nrow(df))) {
    vals <- escape_md(df[i, display_cols, drop = TRUE])
    md <- c(md, paste0("| ", paste(vals, collapse = " | "), " |"))
  }

  writeLines(md, path, useBytes = TRUE)
}

tags <- scan_tests(opt$tests_dir)
known_ids <- requirements$id
tagged_ids <- unique(tags$requirement_id[!is.na(tags$requirement_id)])
unknown_ids <- setdiff(tagged_ids, known_ids)
if (length(unknown_ids)) {
  stop("Unknown requirement tag(s): ", paste(unknown_ids, collapse = ", "), call. = FALSE)
}

untagged <- tags[is.na(tags$requirement_id), , drop = FALSE]
if (nrow(untagged)) {
  refs <- paste0(untagged$test_file, ":", untagged$test_line, " (", untagged$test_name, ")")
  stop("Untagged test_that block(s): ", paste(refs, collapse = "; "), call. = FALSE)
}

junit <- parse_junit(opt$junit)

rows <- lapply(seq_len(nrow(requirements)), function(i) {
  req <- requirements[i, , drop = FALSE]
  req_tags <- tags[tags$requirement_id == req$id, , drop = FALSE]

  if (nrow(req_tags)) {
    test_refs <- paste0(req_tags$test_file, ":", req_tags$test_line, " - ", req_tags$test_name)
    test_names <- unique(req_tags$test_name)
    tests <- collapse_unique(test_refs)
    evidence <- tests
    status <- "covered"

    if (isTRUE(junit$available) && nrow(junit$by_name)) {
      matched <- junit$by_name[junit$by_name$junit_name %in% junit_name(test_names), , drop = FALSE]
      if (nrow(matched)) {
        status <- if (any(matched$status == "failed")) {
          "not_met"
        } else if (any(matched$status == "passed")) {
          "met"
        } else if (all(matched$status == "skipped")) {
          "not_evaluated"
        } else {
          "covered"
        }
        evidence <- paste0(evidence, "; ", junit$summary)
      } else {
        evidence <- paste0(evidence, "; ", junit$path, " (no matching testcase names)")
      }
    } else {
      evidence <- paste0(evidence, "; ", junit$summary)
    }
  } else {
    tests <- ""
    evidence <- "No tagged tests found"
    status <- "not_covered"
  }

  data.frame(
    id = req$id,
    tier = req$tier,
    requirement = req$requirement,
    acceptance = req$acceptance,
    tests = tests,
    evidence = evidence,
    status = status,
    cadence = req$cadence,
    as_of = repo_as_of,
    stringsAsFactors = FALSE
  )
})

matrix <- do.call(rbind, rows)
dir.create(dirname(opt$out_csv), recursive = TRUE, showWarnings = FALSE)
utils::write.csv(matrix, opt$out_csv, row.names = FALSE, na = "")
write_markdown_table(matrix, opt$out_md)

message("Wrote ", opt$out_csv)
message("Wrote ", opt$out_md)
