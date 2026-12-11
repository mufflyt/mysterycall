# Error class 3: exclusion labels that contradict the outcome.

calls <- function() data.frame(
  physician_information = paste("Dr", LETTERS[1:6]),
  id_number = sprintf("%03d", 1:6),
  insurance = c("Medicaid", "BCBS", "BCBS", "Medicaid", "BCBS", "Medicaid"),
  reason_for_exclusions = c("Able to contact",           # fine: wait recorded
                            "Physician not available",   # rule 1: reason but wait
                            "Able to contact",           # rule 2: contact, no wait, no reason
                            "Does not accept Medicaid",  # fine on Medicaid arm
                            "Does not accept Medicaid",  # rule 3: Medicaid reason, BCBS arm
                            NA),                         # no reason, no wait: not flagged
  business_days_until_appointment = c(4, 9, NA, NA, NA, NA),
  stringsAsFactors = FALSE)

test_that("flag_exclusion_discrepancy finds all three contradictions with counts", {
  expect_message(res <- mysterycall_flag_exclusion_discrepancy(calls(), output_dir = NA,
                                                               arm_col = "insurance"),
                 "3 contradiction")
  expect_setequal(res$id_number, c("002", "003", "005"))
  expect_setequal(res$rule, c("exclusion reason but appointment obtained",
                              "contact recorded but no appointment and no reason",
                              "Medicaid reason on a non-Medicaid call"))
})

test_that("without arm_col the Medicaid rule is not run", {
  res <- suppressMessages(mysterycall_flag_exclusion_discrepancy(calls(), output_dir = NA))
  expect_setequal(res$id_number, c("002", "003"))
})

test_that("a clean sheet passes with zero rows", {
  ok <- calls()[c(1, 4, 6), ]
  expect_message(res <- mysterycall_flag_exclusion_discrepancy(ok, output_dir = NA,
                                                               arm_col = "insurance"),
                 "passed")
  expect_identical(nrow(res), 0L)
})

test_that("a row breaking two rules is listed under both", {
  d <- calls()[2, ]
  d$reason_for_exclusions <- "Medicaid not accepted"
  res <- suppressMessages(mysterycall_flag_exclusion_discrepancy(d, output_dir = NA,
                                                                 arm_col = "insurance"))
  expect_identical(nrow(res), 2L)
})

test_that("clean_data stops on contradictions by default and flags on request", {
  d <- calls()
  d$phone <- sprintf("303-555-%04d", 1:6)
  expect_error(suppressMessages(mysterycall_clean_data(d)), "3 exclusion label")
  expect_warning(out <- suppressMessages(mysterycall_clean_data(d, on_contradiction = "flag")),
                 "contradict")
  expect_identical(sum(!is.na(out$.exclusion_contradiction)), 3L)
  # Correct data cleans without error or flag column.
  ok <- d[c(1, 4, 6), ]
  out_ok <- suppressMessages(mysterycall_clean_data(ok))
  expect_false(".exclusion_contradiction" %in% names(out_ok))
  # Skipping the check is explicit.
  expect_no_error(suppressMessages(mysterycall_clean_data(d, exclusion_col = NULL)))
})
