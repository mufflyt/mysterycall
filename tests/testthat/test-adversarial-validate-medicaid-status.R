# Adversarial tests for mysterycall_validate_medicaid_status().

test_that("a clean export passes and returns the code table invisibly", {
  st <- c("1", "2", "2", "3", "4", NA)
  expect_invisible(mysterycall_validate_medicaid_status(st))
  tb <- mysterycall_validate_medicaid_status(st)
  expect_s3_class(tb, "table")
  expect_identical(as.integer(tb[c("1", "2", "3", "4")]), c(1L, 2L, 1L, 1L))
  expect_identical(as.integer(tb[is.na(names(tb))]), 1L)
  expect_identical(sum(tb), 6L)
})

test_that("unknown codes fail closed and are named", {
  expect_error(mysterycall_validate_medicaid_status(c("1", "2", "9")), "'9'")
  expect_error(mysterycall_validate_medicaid_status(c("2", "5", "7")), "'5', '7'")
  expect_error(mysterycall_validate_medicaid_status(c("2", "Accepts Medicaid")), "unrecognised")
  # a REDCap display label is not a code
  expect_error(mysterycall_validate_medicaid_status(c("2", "Does not accept Medicaid")),
               "unrecognised")
})

test_that("unknown-code check runs even when require_refusal = FALSE", {
  expect_error(mysterycall_validate_medicaid_status(c("1", "0"), require_refusal = FALSE),
               "'0'")
})

test_that("lookalike codes are unknown: '2.0', '02', 'two'", {
  expect_error(mysterycall_validate_medicaid_status(c("2", "2.0")), "'2.0'")
  expect_error(mysterycall_validate_medicaid_status(c("2", "02")), "'02'")
  expect_error(mysterycall_validate_medicaid_status(c("2", "two")), "'two'")
})

test_that("no refusal code fails by default, passes when not required", {
  expect_error(mysterycall_validate_medicaid_status(c("1", "1", "3")), "no refusal code '2'")
  expect_silent(mysterycall_validate_medicaid_status(c("1", "1", "3"), require_refusal = FALSE))
  expect_error(mysterycall_validate_medicaid_status(rep(NA, 5)), "no refusal")
})

test_that("empty and all-NA inputs", {
  expect_error(mysterycall_validate_medicaid_status(character(0)), "no refusal")
  tb <- mysterycall_validate_medicaid_status(character(0), require_refusal = FALSE)
  expect_length(tb, 0L)
  tb2 <- mysterycall_validate_medicaid_status(c(NA, NA), require_refusal = FALSE)
  expect_identical(sum(tb2), 2L)
})

test_that("whitespace and blank strings are normalised", {
  tb <- mysterycall_validate_medicaid_status(c(" 2", "1 ", "", "  "))
  expect_identical(as.integer(tb[c("1", "2")]), c(1L, 1L))
  expect_identical(as.integer(tb[is.na(names(tb))]), 2L)
  expect_silent(mysterycall_validate_medicaid_status(c("\t2\t", "1")))
})

test_that("numeric, integer and factor inputs validate like character", {
  expect_silent(mysterycall_validate_medicaid_status(c(1, 2, 3, 4)))
  expect_silent(mysterycall_validate_medicaid_status(1:4))
  expect_silent(mysterycall_validate_medicaid_status(factor(c("1", "2"))))
  expect_error(mysterycall_validate_medicaid_status(c(1, 2, 2.5)), "'2.5'")
  # an unused factor level is not a seen code
  expect_silent(mysterycall_validate_medicaid_status(factor(c("1", "2"), levels = c("1", "2", "9"))))
})

test_that("require_refusal must be a flag", {
  expect_error(mysterycall_validate_medicaid_status("2", require_refusal = NA))
  expect_error(mysterycall_validate_medicaid_status("2", require_refusal = "yes"))
  expect_error(mysterycall_validate_medicaid_status("2", require_refusal = c(TRUE, FALSE)))
})

test_that("custom codebook changes which code counts as refusal", {
  cb <- mysterycall_medicaid_codes(accepted = "A", refused = "R",
                                   not_medicaid_call = "C", undetermined = "U")
  expect_silent(mysterycall_validate_medicaid_status(c("A", "R"), cb))
  expect_error(mysterycall_validate_medicaid_status(c("A", "U"), cb), "no refusal code 'R'")
  expect_error(mysterycall_validate_medicaid_status(c("A", "R", "2"), cb), "'2'")
})

test_that("validation is permutation invariant", {
  st <- c("1", "2", "3", "4", NA, "2")
  set.seed(1)
  expect_identical(mysterycall_validate_medicaid_status(st),
                   mysterycall_validate_medicaid_status(sample(st)))
})
