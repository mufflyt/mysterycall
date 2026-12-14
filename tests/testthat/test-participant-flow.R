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
