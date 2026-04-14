# @requirement REQ-001: Demo tracks the four upstream modules required by the simulation
test_that("all Demo modules are present as upstream submodules", {
  paths <- demo_module_paths()

  expect_named(stats::setNames(paths, demo_modules), demo_modules)
  expect_true(all(dir.exists(paths)))
  expect_true(all(file.exists(file.path(paths, paste0(demo_modules, ".R")))))

  gitmodules <- readLines(file.path(demo_project_root(), ".gitmodules"), warn = FALSE)
  for (module in demo_modules) {
    expect_true(any(grepl(paste0("tati-micheletti/", module), gitmodules, fixed = TRUE)))
  }
})

# @requirement REQ-002: All Demo modules initialize through SpaDES
test_that("all four modules load through SpaDES simInit", {
  sim <- demo_sim_init()

  expect_true(inherits(sim, "simList"))
  expect_true(all(demo_modules %in% SpaDES.core::modules(sim)))

  queued <- SpaDES.core::events(sim)
  init_events <- queued[queued$eventType == "init" & queued$moduleName %in% demo_modules]

  expect_setequal(init_events$moduleName, demo_modules)
  expect_true(all(init_events$eventTime == 2011))
})
