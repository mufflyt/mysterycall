# Error class 1: a paired design (same physicians called under both arms)
# analysed with an independent-samples test.

paired_calls <- function(n = 40) {
  data.frame(npi = rep(sprintf("1%09d", seq_len(n)), each = 2),
             arm = rep(c("Medicaid", "BCBS"), n),
             reached = TRUE,
             appt = rep(c(TRUE, FALSE, TRUE, TRUE), length.out = 2 * n),
             appt01 = rep(c(1, 0, 1, 1), length.out = 2 * n),
             stringsAsFactors = FALSE)
}

test_that("check_design reads paired, independent and mixed designs", {
  d <- paired_calls(10)
  res <- mysterycall_check_design(d, "npi", "arm")
  expect_identical(res$design, "paired")
  expect_identical(res$n_multi_arm_units, 10L)
  ind <- data.frame(npi = as.character(1:6), arm = rep(c("A", "B"), 3))
  expect_identical(mysterycall_check_design(ind, "npi", "arm")$design, "independent")
  mixed <- rbind(ind, data.frame(npi = "1", arm = "B"))
  r <- mysterycall_check_design(mixed, "npi", "arm")
  expect_identical(r$design, "mixed")
  expect_identical(r$n_multi_arm_units, 1L)
  expect_identical(r$n_single_arm_units, 5L)
})

test_that("check_design ignores rows with a missing unit or arm", {
  d <- data.frame(npi = c("1", "1", NA, ""), arm = c("A", NA, "B", "B"))
  r <- mysterycall_check_design(d, "npi", "arm")
  expect_identical(r$design, "independent")
  expect_identical(r$n_rows, 1L)
  expect_identical(mysterycall_check_design(d[0, ], "npi", "arm")$design, "independent")
})

test_that("two_arm_rate refuses a paired design when told the unit", {
  d <- paired_calls()
  expect_error(mysterycall_two_arm_rate(d, "arm", "appt", "reached", unit_col = "npi"),
               "design is paired.*mcnemar")
  # Unpaired data passes cleanly.
  ind <- d[!duplicated(d$npi), ]
  ind$arm <- rep(c("Medicaid", "BCBS"), length.out = nrow(ind))
  expect_silent(out <- mysterycall_two_arm_rate(ind, "arm", "appt", "reached", unit_col = "npi"))
  expect_equal(nrow(out), 2L)
})

test_that("two_arm_rate refuses a mixed design too", {
  d <- paired_calls(10)
  d <- d[-1, ]   # one physician lost the Medicaid call
  expect_error(mysterycall_two_arm_rate(d, "arm", "appt", "reached", unit_col = "npi"),
               "design is mixed")
})

test_that("disparities_table refuses a paired design when told the unit", {
  d <- paired_calls()
  expect_error(mysterycall_disparities_table(d, "appt01", "arm", unit_col = "npi"),
               "design is paired")
  expect_no_error(mysterycall_disparities_table(d, "appt01", "arm"))
})

test_that("table1 refuses paired p-values but allows the descriptive table", {
  d <- paired_calls()
  d$x <- rep(c("a", "b"), length.out = nrow(d))
  expect_error(mysterycall_table1(d, "x", stratify_by = "arm", unit_col = "npi"),
               "design is paired")
  expect_no_error(mysterycall_table1(d, "x", stratify_by = "arm", unit_col = "npi",
                                     p_value = FALSE))
})

test_that("check_design validates its arguments", {
  expect_error(mysterycall_check_design(data.frame(a = 1), "npi", "a"))
  expect_error(mysterycall_check_design("x", "npi", "a"))
})
