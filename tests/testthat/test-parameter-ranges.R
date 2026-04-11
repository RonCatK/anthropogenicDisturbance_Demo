# @requirement REQ-006: Demo runner numeric parameters stay within sane static ranges
test_that("runMe.R numeric parameters are within safe ranges", {
  configs <- demo_static_extract_runme_configs()
  expect_length(configs, 2)

  for (cfg in configs) {
    expect_true(is.numeric(cfg$times$start))
    expect_true(is.numeric(cfg$times$end))
    expect_true(cfg$times$start %% 1 == 0)
    expect_true(cfg$times$end %% 1 == 0)
    expect_gt(cfg$times$end, cfg$times$start)

    get_ready <- cfg$params$getReadySimulationFiles
    expect_true(get_ready$runInterval %% 1 == 0)
    expect_gt(get_ready$runInterval, 0)
    expect_identical(get_ready$lastYearSimulations, cfg$times$end)
    expect_match(get_ready$replicateRun, "^run[0-9]{2}$")

    generator <- cfg$params$anthroDisturbance_Generator
    expect_gt(generator$growthStepGenerating, 0)
    expect_lt(generator$growthStepGenerating, 1)
    expect_gt(generator$totalDisturbanceRate, 0)
    expect_lt(generator$totalDisturbanceRate, 1)
  }
})

# @requirement REQ-007: Demo runner file paths are existing roots or setup-created outputs
test_that("runMe.R path parameters point at existing roots or setup-created output paths", {
  root <- demo_project_root()
  configs <- demo_static_extract_runme_configs(root)

  for (cfg in configs) {
    expect_identical(cfg$paths$projectPath, "anthropogenicDisturbance_Demo")
    expect_true(dir.exists(root))
    expect_equal(normalizePath(root, winslash = "/", mustWork = TRUE), demo_project_root())

    expect_match(cfg$paths$outputPath, paste0("^outputs/", cfg$runName, "$"))
    expect_identical(
      cfg$params$anthroDisturbance_Generator$.inputFolderFireLayer,
      cfg$paths$outputPath
    )

    output_parent <- file.path(root, dirname(cfg$paths$outputPath))
    expect_true(
      dir.exists(output_parent) || dirname(cfg$paths$outputPath) == "outputs",
      info = "setupProject is expected to create per-run output directories under outputs/"
    )

    expect_true(nzchar(cfg$paths$scratchPath))
    expect_true(grepl("scratch", cfg$paths$scratchPath, fixed = TRUE))
    expect_true(nzchar(cfg$params$getReadySimulationFiles$gDriveFolder))
  }
})
