test_that("participant flow reconciles and rejects corrupted ledgers", {
  ledger <- base::data.frame(
    step = 1:3, label = c("Sampled", "Reached", "Analyzed"),
    remaining = c(100, 80, 70), excluded = c(0, 20, 10),
    reason = c("", "Unreachable", "Ineligible"),
    unit = "practice", run_id = "reference")
  path <- base::tempfile(fileext = ".csv")
  utils::write.csv(ledger, path, row.names = FALSE)
  flow <- mysterycall_participant_flow(path, "reference", "practice", 100, 70)
  expect_true(flow$spec$closed)
  expect_equal(base::unname(flow$spec$spine), c(100, 80, 70))
  expect_error(mysterycall_participant_flow(
    path, "other", "practice", 100, 70), "unit/run")
  expect_error(mysterycall_participant_flow(
    path, "reference", "practice", 100, 71), "endpoints")
  ledger$excluded[2] <- 19
  utils::write.csv(ledger, path, row.names = FALSE)
  expect_error(mysterycall_participant_flow(
    path, "reference", "practice", 100, 70), "does not close")
})

test_that("journal profiles preserve counts and export figures", {
  ledger <- base::data.frame(
    step = 1:2, label = c("Sampled", "Analyzed"),
    remaining = c(100, 80), excluded = c(0, 20),
    reason = c("", "Ineligible"),
    unit = "practice", run_id = "reference")
  path <- base::tempfile(fileext = ".csv")
  utils::write.csv(ledger, path, row.names = FALSE)
  baseline <- mysterycall_participant_flow(
    path, "reference", "practice", 100, 80)
  for (journal in c("obstetrics_gynecology", "laryngoscope")) {
    folder <- base::tempfile()
    flow <- mysterycall_participant_flow(
      path, "reference", "practice", 100, 80,
      journal = journal, save_dir = folder,
      width = 4, height = 5, dpi = 150)
    expect_identical(flow$spec, baseline$spec)
    expect_identical(flow$ledger, baseline$ledger)
    expect_identical(flow$journal, journal)
    expect_length(flow$paths, 4)
    expect_true(base::all(base::file.exists(flow$paths)))
    expect_true(base::all(base::file.info(flow$paths)$size > 0))
    expect_true(base::all(base::grepl(journal, flow$paths)))
    base::unlink(folder, recursive = TRUE)
  }
  expect_error(mysterycall_participant_flow(
    path, "reference", "practice", 100, 80,
    journal = "unknown"))
})
