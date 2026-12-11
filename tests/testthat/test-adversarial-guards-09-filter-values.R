# Error class 9: a filter label that matches nothing silently drops a group.

spec <- data.frame(specialty = c("Pediatric Otolaryngology", "General Otolaryngology",
                                 "Otology", "General Otolaryngology"),
                   city = "Denver", state_code = "CO", stringsAsFactors = FALSE)

test_that("filter_values errors on a label with zero matches and suggests one", {
  expect_error(mysterycall_filter_values(spec, "specialty", "Pediatric Otolaryngologist"),
               "did you mean 'Pediatric Otolaryngology'")
  expect_error(mysterycall_filter_values(spec, "specialty", c("Otology", "Rhinology", "Laryngology")),
               "2 requested value")
  out <- mysterycall_filter_values(spec, "specialty", c("Otology", "General Otolaryngology"))
  expect_identical(nrow(out), 3L)
})

test_that("filter_values drops NA rows and keeps factor input working", {
  d <- data.frame(s = factor(c("a", NA, "b")))
  expect_identical(nrow(mysterycall_filter_values(d, "s", "a")), 1L)
  expect_error(mysterycall_filter_values(d, "nope", "a"))
})

test_that("assign_scenarios refuses a generalist label that matches nothing", {
  map <- c("Pediatric Otolaryngology" = "Peds", "Otology" = "Ear")
  expect_error(mysterycall_assign_scenarios(spec, generalist_level = "General Otolaryngologist",
                                            specialty_col = "specialty",
                                            scenario_map = map),
               "did you mean 'General Otolaryngology'")
  expect_warning(suppressMessages(mysterycall_assign_scenarios(
    spec, generalist_level = "General Otolaryngology", specialty_col = "specialty",
    scenario_map = c(map, "Rhinology" = "Nose"))), "Rhinology")
  out <- suppressMessages(mysterycall_assign_scenarios(spec, generalist_level = "General Otolaryngology",
                                                       specialty_col = "specialty",
                                                       scenario_map = map))
  expect_setequal(out$scenario[out$specialty == "General Otolaryngology"], c("Peds", "Ear"))
})
