zs <- mysterycall_impute_standardize

test_that("matches the grace-ent zf() one-liner exactly", {
  zf <- function(x) {
    v <- suppressWarnings(as.numeric(x))
    v[is.na(v)] <- stats::median(v, na.rm = TRUE)
    as.numeric(scale(v))
  }
  x <- c(10, 20, NA, 40, 30, NA, 5)
  expect_equal(as.numeric(zs(x)), zf(x))
  x2 <- c("3.5", "", "7", NA, "1")
  expect_equal(as.numeric(zs(x2)), zf(x2))
})

test_that("attributes record imputed count, impute value, centre and scale", {
  z <- zs(c(10, 20, NA, 40, 30))
  expect_identical(attr(z, "n_imputed"), 1L)
  expect_identical(attr(z, "impute_value"), 25)
  v <- c(10, 20, 25, 40, 30)
  expect_identical(attr(z, "center"), mean(v))
  expect_identical(attr(z, "scale"), sd(v))
  expect_equal(as.numeric(z), (v - mean(v)) / sd(v))
})

test_that("no missing values: nothing imputed, ordinary z-scores", {
  z <- zs(1:5)
  expect_identical(attr(z, "n_imputed"), 0L)
  expect_equal(as.numeric(z), as.numeric(scale(1:5)))
  expect_equal(mean(z), 0)
  expect_equal(sd(z), 1)
})

test_that("back-transform recovers the observed values", {
  x <- c(2.5, NA, 9, 4, NA, 11)
  z <- zs(x)
  back <- as.numeric(z) * attr(z, "scale") + attr(z, "center")
  expect_equal(back[!is.na(x)], x[!is.na(x)])
  expect_equal(back[is.na(x)], rep(attr(z, "impute_value"), 2))
})

test_that("imputed rows sit at the z-score of the median", {
  z <- zs(c(1, 2, 3, NA, 100))
  expect_identical(attr(z, "impute_value"), 2.5)
  expect_equal(as.numeric(z)[4], (2.5 - attr(z, "center")) / attr(z, "scale"))
})

test_that("character input: blanks are missing, numbers parse, whitespace ignored", {
  z <- zs(c(" 1", "2 ", "", "   ", NA, "4"))
  expect_identical(attr(z, "n_imputed"), 3L)
  expect_identical(attr(z, "impute_value"), 2)
  expect_equal(as.numeric(zs(c("1e1", "20", "3.0e1"))), as.numeric(scale(c(10, 20, 30))))
})

test_that("non-numeric strings are refused, not silently imputed", {
  expect_error(zs(c("1", "2", "12a")), "12a")
  expect_error(zs(c("1", "2", "n/a")), "n/a")
  expect_error(zs(c("1", "2", "unknown", "x")), "2 value")
})

test_that("constant or near-empty input is refused", {
  expect_error(zs(c(5, 5, 5)), "two distinct")
  expect_error(zs(c(5, NA, NA)), "two distinct")
  expect_error(zs(c(NA, NA)), "two distinct")
  expect_error(zs(c(NA_real_)), "two distinct")
  expect_error(zs(numeric(0)), "two distinct")
  expect_error(zs(character(0)), "two distinct")
})

test_that("non-finite values are refused", {
  expect_error(zs(c(1, 2, Inf)), "non-finite")
  expect_error(zs(c(1, 2, -Inf)), "non-finite")
  expect_error(zs(c("1", "2", "Inf")), "non-finite")
})

test_that("wrong types are refused", {
  expect_error(zs(factor(c("1", "2", "3"))))
  expect_error(zs(list(1, 2, 3)))
  expect_error(zs(c(TRUE, FALSE, TRUE)))
})

test_that("NaN counts as missing", {
  z <- zs(c(1, 2, NaN, 4))
  expect_identical(attr(z, "n_imputed"), 1L)
  expect_false(any(is.na(z)))
})

test_that("length and order preserved; duplicates fine", {
  x <- c(3, 3, 1, NA, 3, 9)
  z <- zs(x)
  expect_length(z, 6L)
  expect_identical(order(as.numeric(z)[-4]), order(x[-4]))
  expect_equal(as.numeric(z)[1], as.numeric(z)[2])
})

test_that("integer input works", {
  z <- zs(c(1L, 2L, NA, 4L))
  expect_type(z, "double")
  expect_identical(attr(z, "n_imputed"), 1L)
})

test_that("standardising twice is a no-op on the values", {
  z <- zs(c(10, 20, NA, 40, 30))
  z2 <- zs(as.numeric(z))
  expect_equal(as.numeric(z2), as.numeric(z))
  expect_identical(attr(z2, "n_imputed"), 0L)
  expect_equal(attr(z2, "scale"), 1)
})
