# @requirement REQ-003: A minimal stubbed Demo run completes the upstream module event chain
test_that("minimal stubbed end-to-end SpaDES run completes", {
  sim <- demo_run_stubbed_spades(seed = 123)
  completed <- SpaDES.core::completed(sim)

  expect_true(inherits(sim, "simList"))
  expect_true(all(demo_modules %in% SpaDES.core::modules(sim)))
  expect_true(any(completed$moduleName == "getReadySimulationFiles" &
                    completed$eventType == "getRstCurrBurn"))
  expect_true(any(completed$moduleName == "anthroDisturbance_DataPrep" &
                    completed$eventType == "loadAndHarmonizeDisturbanceDT"))
  expect_true(any(completed$moduleName == "potentialResourcesNT_DataPrep" &
                    completed$eventType == "replaceInDisturbanceList"))
  expect_true(any(completed$moduleName == "anthroDisturbance_Generator" &
                    completed$eventType == "generatingDisturbances"))
})

# @requirement REQ-004: runMe declares upstream module sources and key module parameters
test_that("real Demo runMe entry point still declares upstream module params", {
  runme <- readLines(file.path(demo_project_root(), "runMe.R"), warn = FALSE)

  expect_true(any(grepl("tati-micheletti/getReadySimulationFiles@main", runme, fixed = TRUE)))
  expect_true(any(grepl("tati-micheletti/anthroDisturbance_DataPrep@main", runme, fixed = TRUE)))
  expect_true(any(grepl("tati-micheletti/potentialResourcesNT_DataPrep@main", runme, fixed = TRUE)))
  expect_true(any(grepl("tati-micheletti/anthroDisturbance_Generator@main", runme, fixed = TRUE)))
  expect_true(any(grepl("getReadySimulationFiles = list", runme, fixed = TRUE)))
  expect_true(any(grepl("anthroDisturbance_Generator = list", runme, fixed = TRUE)))
})
