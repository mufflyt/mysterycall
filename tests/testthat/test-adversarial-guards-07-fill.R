# Error class 7: fill-down across rows copying a neighbour's arm or practice.

test_that("fill_within never crosses units", {
  d <- data.frame(npi = c("1", "1", "2", "2", NA),
                  practice = c("A", NA, NA, "B", NA))
  out <- mysterycall_fill_within(d, "practice", by = "npi")
  expect_identical(out$practice, c("A", "A", NA, "B", NA))
  up <- mysterycall_fill_within(d, "practice", by = "npi", direction = "downup")
  expect_identical(up$practice, c("A", "A", "B", "B", NA))
})

test_that("fill_within refuses to fill the arm or the unit itself", {
  d <- data.frame(npi = c("1", "1"), insurance = c("Medicaid", NA))
  expect_error(mysterycall_fill_within(d, "insurance", by = "npi", arm_col = "insurance"),
               "Refusing to fill 'insurance'")
  expect_error(mysterycall_fill_within(d, "npi", by = "npi"), "Refusing to fill 'npi'")
})

test_that("fill_within keeps row order and handles several keys", {
  d <- data.frame(npi = c("2", "1", "2", "1"), arm = c("M", "M", "M", "B"),
                  site = c("x", "y", NA, NA))
  out <- mysterycall_fill_within(d, "site", by = c("npi", "arm"))
  expect_identical(out$site, c("x", "y", "x", NA))
})

test_that("clean_data no longer copies one physician's practice to the next", {
  raw <- data.frame(phone = c("1", "2", "3"),
                    insurance = c("Medicaid", "BCBS", "Medicaid"),
                    academic_affiliation = c("University", NA, "Community"),
                    business_days_until_appointment = c(3, 5, 7),
                    stringsAsFactors = FALSE)
  out <- suppressMessages(mysterycall_clean_data(raw, age_col = NULL))
  expect_true(is.na(as.character(out[["Academic affiliation"]][2])))
  # Rows of the same physician still share the value before deduplication.
  raw2 <- data.frame(phone = c("1", "1"), insurance = "Medicaid",
                     academic_affiliation = c(NA, "University"),
                     business_days_until_appointment = 3)
  out2 <- suppressMessages(mysterycall_clean_data(raw2, age_col = NULL))
  expect_identical(as.character(out2[["Academic affiliation"]]), "Academic Practice")
})

test_that("clean_data refuses to fill the insurance arm", {
  raw <- data.frame(phone = c("1", "1"), insurance = c("Medicaid", NA),
                    business_days_until_appointment = 3)
  expect_error(suppressMessages(mysterycall_clean_data(raw, age_col = NULL, fill_cols = "insurance")),
               "Refusing to fill 'insurance'")
})

test_that("clean_data without an id column does not fill at all", {
  raw <- data.frame(insurance = "M", academic_affiliation = c("University", NA))
  expect_warning(out <- suppressMessages(mysterycall_clean_data(raw, id_col = NULL, age_col = NULL)),
                 "No id_col to fill within")
  expect_true(is.na(out[["Academic affiliation"]][2]))
})
