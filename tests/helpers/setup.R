suppressPackageStartupMessages({
  library(testthat)
  library(withr)
  library(terra)
  library(data.table)
  library(digest)
  library(SpaDES.core)
  library(reproducible)
  library(Require)
})

demo_project_root <- function() {
  env_root <- Sys.getenv("DEMO_PROJECT_ROOT", unset = "")
  if (nzchar(env_root)) {
    return(normalizePath(env_root, winslash = "/", mustWork = TRUE))
  }

  cwd <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
  if (dir.exists(file.path(cwd, "modules")) && file.exists(file.path(cwd, "runMe.R"))) {
    return(cwd)
  }
  normalizePath(file.path(cwd, "..", ".."), winslash = "/", mustWork = TRUE)
}

demo_modules <- c(
  "getReadySimulationFiles",
  "anthroDisturbance_DataPrep",
  "potentialResourcesNT_DataPrep",
  "anthroDisturbance_Generator"
)

demo_module_paths <- function(root = demo_project_root()) {
  file.path(root, "modules", demo_modules)
}

demo_output_dir <- function() {
  path <- file.path(tempdir(), "anthroDisturbance_Demo_tests")
  dir.create(path, recursive = TRUE, showWarnings = FALSE)
  normalizePath(path, winslash = "/", mustWork = TRUE)
}

demo_fixture_raster <- function(value = 0, n = 10) {
  r <- terra::rast(
    nrows = n, ncols = n,
    xmin = 0, xmax = n * 100,
    ymin = 0, ymax = n * 100,
    crs = "EPSG:3857"
  )
  terra::values(r) <- value
  names(r) <- "fixture"
  r
}

demo_fixture_study_area <- function(raster_to_match = demo_fixture_raster(1)) {
  terra::as.polygons(raster_to_match + 1, dissolve = TRUE)
}

demo_fixture_polygon <- function(x = 250, y = 250, width = 80, raster_to_match = demo_fixture_raster(0)) {
  point <- terra::vect(matrix(c(x, y), ncol = 2), crs = terra::crs(raster_to_match))
  terra::buffer(point, width = width)
}

demo_fixture_disturbance_dt <- function() {
  data.table::data.table(
    dataName = "fixture",
    URL = NA_character_,
    classToSearch = "existing",
    fieldToSearch = NA_character_,
    dataClass = "existing",
    fileName = NA_character_,
    dataType = "shapefile"
  )
}

demo_fixture_disturbance_list <- function(raster_to_match = demo_fixture_raster(0)) {
  existing <- demo_fixture_polygon(250, 250, 60, raster_to_match)
  potential <- demo_fixture_polygon(650, 650, 120, raster_to_match)
  list(
    fixture = list(
      existing = existing,
      potentialFixture = potential
    )
  )
}

demo_fixture_disturbance_parameters <- function() {
  data.table::data.table(
    dataName = "fixture",
    dataClass = "potentialFixture",
    disturbanceType = "Generating",
    disturbanceRate = 0,
    disturbanceSize = 1,
    disturbanceOrigin = "existing",
    disturbanceEnd = NA_character_,
    disturbanceInterval = 1,
    resolutionVector = 1
  )
}

demo_fixture_objects <- function() {
  rtm <- demo_fixture_raster(0)
  burn <- demo_fixture_raster(0)
  features_to_avoid <- demo_fixture_raster(0)
  features_to_avoid[1:10] <- 1

  list(
    studyArea = demo_fixture_study_area(rtm),
    rasterToMatch = rtm,
    disturbanceDT = demo_fixture_disturbance_dt(),
    disturbanceList = demo_fixture_disturbance_list(rtm),
    disturbanceParameters = demo_fixture_disturbance_parameters(),
    rstCurrentBurn = burn,
    DisturbanceRate = NULL,
    featuresToAvoid = features_to_avoid
  )
}

demo_fixture_params <- function(run_name = "test_run") {
  list(
    getReadySimulationFiles = list(
      .useCache = FALSE,
      .runName = run_name,
      runInterval = 1,
      lastHistoricalFireYearKnown = 2010,
      lastYearSimulations = 2012
    ),
    anthroDisturbance_DataPrep = list(.useCache = FALSE),
    potentialResourcesNT_DataPrep = list(.useCache = FALSE),
    anthroDisturbance_Generator = list(
      .useCache = FALSE,
      .runName = run_name,
      runInterval = 1,
      saveInitialDisturbances = FALSE,
      saveCurrentDisturbances = FALSE,
      disturbFirstYear = FALSE,
      totalDisturbanceRate = NULL,
      siteSelectionAsDistributing = NA_character_,
      maskWaterAndMountainsFromLines = FALSE,
      useRoadsPackage = FALSE
    )
  )
}

demo_sim_init <- function(
  modules = demo_modules,
  objects = demo_fixture_objects(),
  params = demo_fixture_params(),
  start = 2011,
  end = 2012
) {
  root <- demo_project_root()
  out <- demo_output_dir()
  cache <- file.path(out, "cache")
  input <- file.path(out, "inputs")
  output <- file.path(out, "outputs")
  dir.create(cache, recursive = TRUE, showWarnings = FALSE)
  dir.create(input, recursive = TRUE, showWarnings = FALSE)
  dir.create(output, recursive = TRUE, showWarnings = FALSE)

  withr::with_options(
    list(
      reproducible.cachePath = cache,
      reproducible.destinationPath = input,
      spades.DTthreads = 1,
      reproducible.useMemoise = FALSE
    ),
    SpaDES.core::simInit(
      times = list(start = start, end = end, timeunit = "year"),
      params = params,
      modules = modules,
      objects = objects,
      paths = list(
        modulePath = file.path(root, "modules"),
        inputPath = input,
        outputPath = output,
        cachePath = cache
      ),
      loadOrder = intersect(demo_modules, modules)
    )
  )
}

demo_patch_heavy_module_functions <- function(sim) {
  rtm <- sim$rasterToMatch
  disturbance_list <- sim$disturbanceList

  assign("getSimulationDataFromGDrive", function(...) character(), envir = sim$.mods$getReadySimulationFiles)
  assign("rstCurrentBurnListGenerator", function(...) {
    list(Year2011 = rtm, Year2012 = rtm)
  }, envir = sim$.mods$getReadySimulationFiles)

  assign("createDisturbanceList", function(...) disturbance_list, envir = sim$.mods$anthroDisturbance_DataPrep)
  assign("harmonizeList", function(disturbances, ...) disturbances, envir = sim$.mods$anthroDisturbance_DataPrep)

  assign("makePotentialMining", function(...) disturbance_list$fixture, envir = sim$.mods$potentialResourcesNT_DataPrep)
  assign("makePotentialOilGas", function(...) disturbance_list$fixture, envir = sim$.mods$potentialResourcesNT_DataPrep)
  assign("makePotentialCutblocks", function(...) disturbance_list$fixture, envir = sim$.mods$potentialResourcesNT_DataPrep)
  assign("replaceList", function(disturbanceList, ...) disturbanceList, envir = sim$.mods$potentialResourcesNT_DataPrep)

  assign("calculateSize", function(disturbanceParameters, ...) disturbanceParameters, envir = sim$.mods$anthroDisturbance_Generator)
  assign("calculateRate", function(disturbanceParameters, ...) disturbanceParameters, envir = sim$.mods$anthroDisturbance_Generator)
  assign("whichDisturbancesToGenerate", function(...) integer(), envir = sim$.mods$anthroDisturbance_Generator)
  assign("saveDisturbances", function(...) invisible(TRUE), envir = sim$.mods$anthroDisturbance_Generator)

  sim
}

demo_run_stubbed_spades <- function(seed = 1) {
  set.seed(seed)
  sim <- demo_sim_init()
  sim <- demo_patch_heavy_module_functions(sim)
  SpaDES.core::spades(sim, debug = FALSE)
}

demo_spatial_signature <- function(x) {
  digest::digest(list(
    class = class(x),
    crs = terra::crs(x),
    ext = as.vector(terra::ext(x)),
    res = tryCatch(terra::res(x), error = function(e) NA_real_),
    ncell = tryCatch(terra::ncell(x), error = function(e) NA_integer_)
  ))
}
