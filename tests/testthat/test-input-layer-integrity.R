# @requirement REQ-006: Minimal Demo spatial fixtures use compatible geometry
test_that("minimal input raster and study area share CRS and extent constraints", {
  objects <- demo_fixture_objects()
  rtm <- objects$rasterToMatch
  study_area <- objects$studyArea

  expect_s4_class(rtm, "SpatRaster")
  expect_s4_class(study_area, "SpatVector")
  expect_false(is.na(terra::crs(rtm)))
  expect_identical(terra::crs(study_area), terra::crs(rtm))
  expect_equal(terra::res(rtm), c(100, 100))

  area_ext <- terra::ext(study_area)
  raster_ext <- terra::ext(rtm)
  expect_gte(area_ext$xmin, raster_ext$xmin)
  expect_lte(area_ext$xmax, raster_ext$xmax)
  expect_gte(area_ext$ymin, raster_ext$ymin)
  expect_lte(area_ext$ymax, raster_ext$ymax)
})

# @requirement REQ-007: DataPrep init preserves geometry contracts
test_that("DataPrep init preserves fixture layer geometry contracts", {
  sim <- demo_sim_init(modules = "anthroDisturbance_DataPrep")
  event_fun <- get(
    "doEvent.anthroDisturbance_DataPrep",
    envir = sim$.mods$anthroDisturbance_DataPrep
  )
  sim <- event_fun(sim, SpaDES.core::time(sim), "init")

  expect_s4_class(sim$rasterToMatch, "SpatRaster")
  expect_s4_class(sim$studyArea, "SpatVector")
  expect_identical(terra::crs(sim$studyArea), terra::crs(sim$rasterToMatch))
})
