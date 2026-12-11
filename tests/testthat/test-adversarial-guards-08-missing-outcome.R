# Error class 8: a missing outcome turned into an invented category.

test_that("clean_data keeps a missing wait missing", {
  raw <- data.frame(phone = as.character(1:4), insurance = "Medicaid",
                    business_days_until_appointment = c(3, NA, 10, NA),
                    reason_for_exclusions = c("Able to contact", "No answer",
                                              "Able to contact", NA))
  out <- suppressMessages(mysterycall_clean_data(raw, age_col = NULL))
  expect_identical(sum(is.na(out[["Business days until appointment"]])), 2L)
  expect_true(is.numeric(out[["Business days until appointment"]]))
})

test_that("a recode map cannot send NA to a category", {
  raw <- data.frame(phone = c("1", "2"), insurance = "Medicaid",
                    academic_affiliation = c("University", NA))
  bad <- c("University" = "Academic", "NA" = "No appointment made")
  expect_error(suppressMessages(mysterycall_clean_data(raw, age_col = NULL, recode_academic = bad)),
               "missing stays missing")
  bad2 <- setNames(c("Academic", "Unknown"), c("University", NA))
  expect_error(suppressMessages(mysterycall_clean_data(raw, age_col = NULL, recode_academic = bad2)),
               "missing stays missing")
  ok <- suppressMessages(mysterycall_clean_data(raw, age_col = NULL,
                                                recode_academic = c("University" = "Academic")))
  expect_true(is.na(as.character(ok[["Academic affiliation"]][2])))
})
