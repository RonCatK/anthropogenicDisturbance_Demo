# @requirement REQ-005: Module follow-up events are scheduled for the Demo start year
test_that("module init events schedule the expected follow-up events", {
  sim <- demo_run_stubbed_spades(seed = 11)
  completed <- SpaDES.core::completed(sim)

  expect_true(any(completed$moduleName == "getReadySimulationFiles" &
                    completed$eventType == "getRstCurrBurn" &
                    completed$eventTime == 2011))
  expect_true(any(completed$moduleName == "anthroDisturbance_DataPrep" &
                    completed$eventType == "loadAndHarmonizeDisturbanceDT" &
                    completed$eventTime == 2011))

  potential_events <- completed[
    completed$moduleName == "potentialResourcesNT_DataPrep" &
      completed$eventType %in% c(
        "createPotentialMining",
        "createPotentialOilGas",
        "createPotentialSeismicLines",
        "createPotentialCutblocks",
        "replaceInDisturbanceList"
      )
  ]
  expect_setequal(
    potential_events$eventType,
    c(
      "createPotentialMining",
      "createPotentialOilGas",
      "createPotentialSeismicLines",
      "createPotentialCutblocks",
      "replaceInDisturbanceList"
    )
  )
  expect_true(all(potential_events$eventTime == 2011))

  generator_events <- completed[
    completed$moduleName == "anthroDisturbance_Generator" &
      completed$eventType %in% c(
        "calculatingSize",
        "calculatingRate",
        "generatingDisturbances",
        "updatingDisturbanceList"
      )
  ]
  expect_setequal(
    generator_events$eventType,
    c(
      "calculatingSize",
      "calculatingRate",
      "generatingDisturbances",
      "updatingDisturbanceList"
    )
  )
  for (event_type in unique(generator_events$eventType)) {
    expect_true(any(generator_events$eventType == event_type & generator_events$eventTime == 2011))
  }
})
