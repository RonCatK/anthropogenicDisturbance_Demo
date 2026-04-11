# @requirement REQ-010: Study-area helpers support fixed fixtures and invalid-location errors
test_that("studyAreaGenerator supports fixed Demo study area fixtures", {
  source(file.path(demo_project_root(), "R", "studyAreaMakers.R"))

  withr::local_dir(demo_project_root())

  north <- studyAreaGenerator(where = "North", totalArea = 1000000, plotting = FALSE, typeArea = "circle")
  south <- studyAreaGenerator(where = "South", totalArea = 1000000, plotting = FALSE, typeArea = "circle")

  expect_s4_class(north, "SpatVector")
  expect_s4_class(south, "SpatVector")
  expect_error(studyAreaGenerator(where = "Somewhere", plotting = FALSE))
})

# @requirement REQ-011: Optional rasterToMatch integration returns a CRS-aligned raster
test_that("rtmGenerator opt-in integration path returns a SpatRaster", {
  skip_if_not(
    identical(Sys.getenv("DEMO_RUN_NETWORK_TESTS"), "true"),
    "Set DEMO_RUN_NETWORK_TESTS=true to run the Google Drive RTM integration test."
  )

  source(file.path(demo_project_root(), "R", "studyAreaMakers.R"))
  withr::local_dir(demo_project_root())

  study_area <- studyAreaGenerator(
    where = "South",
    totalArea = 1000000,
    plotting = FALSE,
    typeArea = "circle"
  )
  rtm <- rtmGenerator(
    studyArea = study_area,
    plotting = FALSE,
    destPath = file.path(demo_output_dir(), "rtm")
  )

  expect_s4_class(rtm, "SpatRaster")
  expect_identical(terra::crs(study_area), terra::crs(rtm))
})
