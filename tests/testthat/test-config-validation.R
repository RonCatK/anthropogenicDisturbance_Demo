# @requirement REQ-003: Demo runner configuration is statically consistent with module metadata
test_that("runMe.R setupProject arguments match declared module metadata", {
  root <- demo_project_root()
  configs <- demo_static_extract_runme_configs(root)
  expect_length(configs, 2)

  metadata <- demo_static_module_metadata(root)

  for (cfg in configs) {
    expect_setequal(cfg$modules, demo_modules)
    expect_identical(cfg$times$start, 2011)
    expect_identical(cfg$times$end, 2051)

    supplied_by_runner <- demo_static_setup_object_args(cfg$call)
    supplied_by_params <- unique(unlist(lapply(cfg$params, names), use.names = FALSE))
    declared_outputs <- demo_static_declared_outputs_all(metadata)

    for (module in cfg$modules) {
      md <- metadata[[module]]
      expect_identical(md$name, module)
      expect_identical(md$timeunit, "year")

      inputs <- md$inputObjects
      if (is.null(inputs) || !nrow(inputs)) {
        next
      }

      for (input_name in inputs$objectName) {
        input_row <- inputs[inputs$objectName == input_name, , drop = FALSE][1, ]
        supplied <- input_name %in% supplied_by_runner ||
          input_name %in% supplied_by_params ||
          input_name %in% declared_outputs ||
          !is.na(input_row$sourceURL) ||
          demo_static_module_has_default_input_loader(root, module, input_name)

        expect_true(
          supplied,
          info = paste(module, "declares unsatisfied input object", input_name)
        )
      }
    }
  }
})

# @requirement REQ-004: Demo submodules are initialized locally before static validation
test_that("all .gitmodules entries are present on disk", {
  root <- demo_project_root()
  paths <- demo_static_gitmodule_paths(root)

  expect_setequal(paths, file.path("modules", demo_modules))
  for (path in paths) {
    abs_path <- file.path(root, path)
    module_name <- basename(path)
    expect_true(dir.exists(abs_path), info = paste("Missing submodule directory:", path))
    expect_true(
      file.exists(file.path(abs_path, paste0(module_name, ".R"))),
      info = paste("Missing module entry file for:", path)
    )
  }
})

# @requirement REQ-005: Demo-specific getReadySimulationFiles output feeds downstream modules
test_that("getReadySimulationFiles is ordered before modules that need its fire output", {
  root <- demo_project_root()
  configs <- demo_static_extract_runme_configs(root)
  metadata <- demo_static_module_metadata(root)

  get_ready_outputs <- metadata$getReadySimulationFiles$outputObjects$objectName
  expect_true("rstCurrentBurn" %in% get_ready_outputs)

  for (cfg in configs) {
    expect_lt(
      match("getReadySimulationFiles", cfg$modules),
      match("anthroDisturbance_Generator", cfg$modules)
    )

    generator_inputs <- metadata$anthroDisturbance_Generator$inputObjects$objectName
    expect_true("rstCurrentBurn" %in% generator_inputs)
    expect_true("rstCurrentBurn" %in% get_ready_outputs)

    data_prep_inputs <- unique(c(
      metadata$anthroDisturbance_DataPrep$inputObjects$objectName,
      metadata$potentialResourcesNT_DataPrep$inputObjects$objectName
    ))
    expect_true(all(c("studyArea", "rasterToMatch") %in% data_prep_inputs))
    expect_true(all(c("studyArea", "rasterToMatch") %in% demo_static_setup_object_args(cfg$call)))
  }
})
