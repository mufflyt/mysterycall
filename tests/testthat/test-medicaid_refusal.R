st  <- c("2", "1", "4", NA, "", "3", "1", "3")
ins <- c("Medicaid", "Medicaid", "Medicaid", "Medicaid", "Medicaid", "BCBS", "BCBS", "Medicaid")

test_that("refusal comes from the code, and unknown answers stay NA", {
  expect_identical(mysterycall_medicaid_refused(st[1:5], ins[1:5]), c(1L, 0L, NA, NA, NA))
})

test_that("non_medicaid chooses NA for a rate and 0 for a disparity", {
  expect_identical(mysterycall_medicaid_refused(st[6:7], ins[6:7], "na"), c(NA_integer_, NA_integer_))
  expect_identical(mysterycall_medicaid_refused(st[6:7], ins[6:7], "zero"), c(0L, 0L))
  # coded "not a Medicaid call" overrides a Medicaid label
  expect_identical(mysterycall_medicaid_refused("3", "Medicaid", "zero"), 0L)
})

test_that("unknown codes fail closed; a missing refusal code fails only when required", {
  expect_error(mysterycall_medicaid_refused(c("1", "9"), c("Medicaid", "Medicaid")), "'9'")
  expect_error(mysterycall_validate_medicaid_status(c("1", "1")), "no refusal code")
  expect_silent(mysterycall_validate_medicaid_status(c("1", "1"), require_refusal = FALSE))
  expect_identical(mysterycall_medicaid_refused(c("1", "1"), c("Medicaid", "Medicaid")), c(0L, 0L))
})

test_that("a reworded label cannot change the result, a recoded codebook can", {
  codes <- mysterycall_medicaid_codes(accepted = "Y", refused = "N", not_medicaid_call = "X",
                                      undetermined = "U")
  expect_identical(mysterycall_medicaid_refused(c("N", "Y"), c("Medicaid", "Medicaid"),
                                                codes = codes), c(1L, 0L))
  expect_error(mysterycall_medicaid_codes(accepted = "1", refused = "1"))
})

test_that("definite and disparity scope", {
  expect_identical(mysterycall_medicaid_definite(st), c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, TRUE, FALSE))
  expect_identical(mysterycall_medicaid_disparity_scope(st), c(TRUE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE))
})

test_that("conflicts list both directions", {
  cf <- mysterycall_medicaid_conflicts(st, ins)
  expect_identical(cf$row, c(7L, 8L))
  expect_match(cf$reason[1], "labelled non-Medicaid")
  expect_match(cf$reason[2], "labelled Medicaid")
  expect_identical(nrow(mysterycall_medicaid_conflicts("1", "Medicaid")), 0L)
})

test_that("refusal rate on determinate answers, and on calls that reached a person", {
  s <- c(rep("2", 59), rep("1", 197), rep("4", 68), rep("3", 298))
  i <- c(rep("Medicaid", 324), rep("BCBS", 298))
  r <- mysterycall_medicaid_refusal_rate(s, i)
  expect_identical(c(r$numerator, r$denominator), c(59L, 256L))
  r2 <- mysterycall_medicaid_refusal_rate(s, i, reached = rep(TRUE, length(s)))
  expect_identical(r2$reached_denominator, 324L)
  expect_equal(r2$reached_pct, 100 * 59 / 324)
  bad <- rep(TRUE, length(s)); bad[1] <- FALSE
  expect_error(mysterycall_medicaid_refusal_rate(s, i, reached = bad), "outside `reached`")
})
