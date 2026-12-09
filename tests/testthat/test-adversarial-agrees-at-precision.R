# Adversarial tests for mysterycall_agrees_at_precision().
# Rule: a printed number agrees with a value when the value, rounded to the
# printed number of decimals, equals it; "<x" agrees with any value below x.

a <- mysterycall_agrees_at_precision

test_that("rounding to the printed precision decides agreement", {
  expect_true(a("0.18", 0.1812))
  expect_true(a("0.18", 0.1849))
  expect_false(a("0.18", 0.1851))
  expect_false(a("0.18", 0.1749))
  expect_true(a("0.18", 0.1751))
  expect_true(a("1.30", 1.2971))
  expect_true(a("1.3", 1.34))
  expect_false(a("1.30", 1.34))      # two printed decimals demand 1.30, not 1.34
  expect_true(a("18", 18.4))
  expect_false(a("18", 18.6))
  expect_true(a("0.0012", 0.00123))
  expect_false(a("0.0012", 0.00126))
})

test_that("trailing zeros carry precision", {
  expect_true(a("0.050", 0.0504))
  expect_false(a("0.050", 0.0506))
  expect_true(a("0.05", 0.0506))
  expect_true(a("2.0", 1.96))
  expect_false(a("2.00", 1.96))
})

test_that("'<' claims agree only with values strictly below the bound", {
  expect_true(a("<.001", 0.0002))
  expect_true(a("< 0.001", 0.00099))
  expect_false(a("<0.001", 0.001))
  expect_false(a("<.001", 0.002))
  expect_true(a("<0.05", 0.049))
  expect_false(a("<0.05", 0.05))
  expect_true(a("<  .001", 0))
})

test_that("whitespace anywhere is ignored", {
  expect_true(a(" 0.18 ", 0.181))
  expect_true(a("0. 18", 0.181))
  expect_true(a("\t1.30\n", 1.3))
})

test_that("negative numbers and a leading point", {
  expect_true(a("-0.5", -0.5))
  expect_true(a("-0.12", -0.124))
  expect_false(a("-0.12", -0.126))
  expect_true(a(".5", 0.5))
  expect_true(a(".18", 0.1812))
})

test_that("unparseable printed text gives NA, which never counts as agreement", {
  expect_identical(a("abc", 1), NA)
  expect_identical(a("1,000", 1000), NA)
  expect_identical(a("", 1), NA)
  expect_identical(a("18%", 0.18), NA)
})

test_that("scientific notation is never reported as agreeing", {
  # Not supported: precision is taken from the digits after a decimal point,
  # so "1e-3" is read as zero decimals. The result must not be TRUE.
  expect_false(isTRUE(a("1e-3", 0.001)))
})

test_that("NA values give NA; NA printed gives NA", {
  expect_identical(a("0.18", NA_real_), NA)
  expect_identical(a("<.001", NA_real_), NA)
  expect_identical(a(NA_character_, 0.18), NA)
  expect_identical(a(c("0.18", "0.18"), c(NA, 0.18)), c(NA, TRUE))
})

test_that("vectorised, order-preserving and permutation-invariant", {
  pr <- c("1.30", "1.3", "<.001", "< 0.001", "0.18", "abc")
  vl <- c(1.2971, 1.34, 0.0004, 0.002, 0.1851, 1)
  expected <- c(TRUE, TRUE, TRUE, FALSE, FALSE, NA)
  expect_identical(a(pr, vl), expected)
  o <- c(6, 3, 1, 5, 2, 4)
  expect_identical(a(pr[o], vl[o]), expected[o])
  expect_identical(a(character(0), numeric(0)), logical(0))
})

test_that("integer values are accepted", {
  expect_true(a("18", 18L))
  expect_false(a("17", 18L))
})

test_that("bad types and lengths are rejected", {
  expect_error(a(0.18, 0.18))
  expect_error(a(factor("0.18"), 0.18))
  expect_error(a("0.18", "0.18"))
  expect_error(a(c("0.18", "0.2"), 0.18))
  expect_error(a("0.18", c(0.18, 0.2)))
})
