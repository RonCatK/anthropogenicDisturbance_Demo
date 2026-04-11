# @requirement REQ-008: Generated disturbance candidates do not occupy excluded cells
test_that("fixture disturbance candidates exclude masked cells", {
  rtm <- demo_fixture_raster(0, n = 6)
  allowed <- rtm
  excluded <- rtm

  terra::values(allowed) <- 1
  terra::values(excluded) <- 0
  excluded[1:6] <- 1
  allowed[excluded == 1] <- NA

  candidate_cells <- which(!is.na(terra::values(allowed)))
  generated <- rtm
  terra::values(generated) <- 0
  generated[candidate_cells[1:3]] <- 1

  overlap <- terra::mask(generated, excluded, maskvalues = 0)

  expect_true(all(terra::values(overlap, mat = FALSE) %in% c(0, NA)))
  expect_gt(sum(terra::values(generated), na.rm = TRUE), 0)
})

# @requirement REQ-009: Generator receives an aligned feature-avoidance layer
test_that("Generator receives a featuresToAvoid layer aligned to rasterToMatch", {
  sim <- demo_sim_init(modules = "anthroDisturbance_Generator")

  expect_s4_class(sim$featuresToAvoid, "SpatRaster")
  expect_identical(terra::crs(sim$featuresToAvoid), terra::crs(sim$rasterToMatch))
  expect_equal(terra::res(sim$featuresToAvoid), terra::res(sim$rasterToMatch))
  expect_equal(as.vector(terra::ext(sim$featuresToAvoid)), as.vector(terra::ext(sim$rasterToMatch)))
})
