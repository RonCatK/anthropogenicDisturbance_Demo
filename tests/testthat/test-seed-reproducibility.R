# @requirement REQ-012: Seeded fixture study-area generation is reproducible
test_that("fixture study area generation is reproducible with a fixed seed", {
  source(file.path(demo_project_root(), "R", "studyAreaMakers.R"))
  withr::local_dir(demo_project_root())

  first <- studyAreaGenerator(
    where = "South",
    totalArea = 1000000,
    plotting = FALSE,
    setSeed = 42,
    typeArea = "circle"
  )
  second <- studyAreaGenerator(
    where = "South",
    totalArea = 1000000,
    plotting = FALSE,
    setSeed = 42,
    typeArea = "circle"
  )

  expect_identical(demo_spatial_signature(first), demo_spatial_signature(second))
})

# @requirement REQ-013: Seeded stubbed Demo simulations are reproducible
test_that("stubbed end-to-end simulation is reproducible with the same seed", {
  first <- demo_run_stubbed_spades(seed = 99)
  second <- demo_run_stubbed_spades(seed = 99)

  stable_event_signature <- function(sim) {
    events <- as.data.frame(SpaDES.core::completed(sim))
    data.frame(
      eventTime = as.numeric(events$eventTime),
      moduleName = as.character(events$moduleName),
      eventType = as.character(events$eventType),
      eventPriority = as.numeric(events$eventPriority),
      stringsAsFactors = FALSE
    )
  }

  expect_identical(stable_event_signature(first), stable_event_signature(second))
  expect_identical(
    digest::digest(sort(names(first@.xData))),
    digest::digest(sort(names(second@.xData)))
  )
})
