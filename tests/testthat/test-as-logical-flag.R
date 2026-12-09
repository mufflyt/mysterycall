fl <- mysterycall_as_logical_flag

test_that("missing stays missing (the six-maps copy turned it into FALSE)", {
  expect_identical(fl(NA), NA)
  expect_identical(fl(NA_character_), NA)
  expect_identical(fl(c("yes", NA, "no")), c(TRUE, NA, FALSE))
  expect_identical(fl(c(1, NA, 0)), c(TRUE, NA, FALSE))
  expect_false(isFALSE(fl(NA_character_)))
  expect_identical(sum(is.na(fl(c("", "NA", "n/a", "unknown", "missing", ".")))), 6L)
})

test_that("TRUE tokens", {
  expect_identical(fl(c("1", "true", "t", "yes", "y")), rep(TRUE, 5))
  expect_identical(fl(c("TRUE", "True", "T", "YES", "Yes", "Y")), rep(TRUE, 6))
})

test_that("FALSE tokens", {
  expect_identical(fl(c("0", "false", "f", "no", "n")), rep(FALSE, 5))
  expect_identical(fl(c("FALSE", "False", "F", "NO", "No", "N")), rep(FALSE, 6))
})

test_that("NA tokens, any case", {
  expect_identical(fl(c("", "na", "NA", "N/A", "Unknown", "MISSING", ".")), rep(NA, 7))
})

test_that("whitespace is ignored", {
  expect_identical(fl(c(" yes", "no ", "  1  ", "\tTRUE\t", "   ")), c(TRUE, FALSE, TRUE, TRUE, NA))
})

test_that("logical input passes through unchanged", {
  x <- c(TRUE, FALSE, NA)
  expect_identical(fl(x), x)
  expect_identical(fl(logical(0)), logical(0))
})

test_that("numeric input compares by value", {
  expect_identical(fl(c(1L, 0L)), c(TRUE, FALSE))
  expect_identical(fl(c(1.0, 0.0)), c(TRUE, FALSE))
  expect_error(fl(2), "2")
  expect_error(fl(1.5), "1.5")
  expect_error(fl(-1), "-1")
  expect_error(fl(c(0, 1, 10)), "1 value")
  expect_identical(fl(NaN), NA)
})

test_that("factors are read by their labels", {
  f <- factor(c("no", "yes"), levels = c("yes", "no"))  # internal codes 2, 1
  expect_identical(fl(f), c(FALSE, TRUE))
  expect_identical(fl(factor(c("1", "0", NA))), c(TRUE, FALSE, NA))
})

test_that("unrecognised values are an error naming them", {
  expect_error(fl("maybe"), "maybe")
  expect_error(fl(c("yes", "yes please")), "yes please")
  expect_error(fl(c("present", "absent")), "2 value")
  expect_error(fl("ja"), "extra_true")
  expect_error(fl("yes!"), "yes!")
  expect_error(fl("sí"), "sí")
})

test_that("extra tokens extend the vocabulary", {
  expect_identical(fl(c("accepted", "declined", NA), extra_true = "accepted",
                      extra_false = "declined"), c(TRUE, FALSE, NA))
  expect_identical(fl(c("Present", " IN "), extra_true = c("present", "in")), c(TRUE, TRUE))
  expect_identical(fl("sí", extra_true = "sí"), TRUE)
  expect_identical(fl(c("yes", "no"), extra_true = "accepted"), c(TRUE, FALSE))
})

test_that("a token cannot be both TRUE and FALSE", {
  expect_error(fl("x", extra_true = "x", extra_false = "x"), "both")
  expect_error(fl("yes", extra_false = "yes"), "both")
  expect_error(fl("no", extra_true = "NO"), "both")
})

test_that("bad extra_true / extra_false arguments are refused", {
  expect_error(fl("yes", extra_true = 1))
  expect_error(fl("yes", extra_true = NA_character_))
  expect_error(fl("yes", extra_false = list("a")))
})

test_that("wrong input types are refused", {
  expect_error(fl(list("yes")))
  expect_error(fl(as.Date("2026-01-01")))
  expect_error(fl(data.frame(a = "yes")))
})

test_that("zero-length, length, order, duplicates", {
  expect_identical(fl(character(0)), logical(0))
  expect_identical(fl(numeric(0)), logical(0))
  x <- c("y", "n", "y", "y", NA, "n")
  expect_identical(fl(x), c(TRUE, FALSE, TRUE, TRUE, NA, FALSE))
  expect_identical(fl(rev(x)), rev(fl(x)))
})

test_that("idempotent", {
  x <- c("yes", "no", NA, "1", "")
  expect_identical(fl(fl(x)), fl(x))
})

test_that("rates keep the right denominator", {
  x <- c("yes", "no", NA, NA)
  expect_identical(mean(fl(x), na.rm = TRUE), 0.5)
  # The old %in% copy gave 0.25 by counting the missing rows as "no".
  expect_false(isTRUE(all.equal(mean(fl(x), na.rm = TRUE), 0.25)))
})
