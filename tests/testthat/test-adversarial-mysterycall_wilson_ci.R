# Adversarial tests for mysterycall_wilson_ci()

test_that("matches the closed-form Wilson interval and prop.test", {
  out <- mysterycall_wilson_ci(12, 40)
  ref <- suppressWarnings(stats::prop.test(12, 40, correct = FALSE)$conf.int)
  expect_equal(c(out$lower, out$upper), as.numeric(ref), tolerance = 1e-12)
  expect_identical(out$proportion, 0.3)
  expect_named(out, c("x", "n", "proportion", "lower", "upper"))
})

test_that("is vectorized and recycles a length-1 argument", {
  out <- mysterycall_wilson_ci(0:5, 5)
  expect_identical(nrow(out), 6L)
  expect_identical(out$n, rep(5, 6))
  expect_true(all(diff(out$lower) > 0))
  expect_identical(nrow(mysterycall_wilson_ci(3, c(5, 10, 20))), 3L)
  expect_error(mysterycall_wilson_ci(1:3, c(5, 5)), "same length")
})

test_that("bounds stay inside [0, 1] and contain the estimate", {
  n <- rep(c(1, 2, 7, 30, 1000, 1e6), each = 3)
  x <- c(0, 0, 0, 0, 1, 2, 0, 3, 7, 0, 15, 30, 0, 500, 1000, 0, 1, 1e6)
  out <- mysterycall_wilson_ci(x, n)
  expect_true(all(out$lower >= 0 & out$upper <= 1))
  expect_true(all(out$lower <= out$proportion & out$proportion <= out$upper))
  expect_identical(out$upper[out$x == out$n], rep(1, sum(out$x == out$n)))
})

test_that("n = 0 and NA give NA rows, not errors", {
  out <- mysterycall_wilson_ci(c(0, NA, 3), c(0, 10, NA))
  expect_true(all(is.na(out$proportion)))
  expect_true(all(is.na(out$lower)) && all(is.na(out$upper)))
  allna <- mysterycall_wilson_ci(c(NA, NA), c(NA, NA))
  expect_true(all(is.na(allna$lower)))
})

test_that("empty input returns a zero-row frame", {
  out <- mysterycall_wilson_ci(numeric(0), numeric(0))
  expect_identical(nrow(out), 0L)
  expect_named(out, c("x", "n", "proportion", "lower", "upper"))
})

test_that("refuses impossible counts and bad confidence levels", {
  expect_error(mysterycall_wilson_ci(6, 5), "exceed")
  expect_error(mysterycall_wilson_ci(-1, 5))
  expect_error(mysterycall_wilson_ci(1.5, 5))
  expect_error(mysterycall_wilson_ci(1, 5.5))
  expect_error(mysterycall_wilson_ci(1, Inf))
  expect_error(mysterycall_wilson_ci("1", 5))
  expect_error(mysterycall_wilson_ci(factor(1), 5))
  expect_error(mysterycall_wilson_ci(1, 5, conf_level = 1))
  expect_error(mysterycall_wilson_ci(1, 5, conf_level = 0))
  expect_error(mysterycall_wilson_ci(1, 5, conf_level = c(0.9, 0.95)))
  expect_error(mysterycall_wilson_ci(1, 5, conf_level = NA))
})

test_that("higher confidence widens the interval and values are not rounded", {
  a <- mysterycall_wilson_ci(7, 23, 0.90)
  b <- mysterycall_wilson_ci(7, 23, 0.99)
  expect_lt(b$lower, a$lower)
  expect_gt(b$upper, a$upper)
  expect_false(isTRUE(all.equal(a$lower, round(a$lower, 6), tolerance = 0)))
})

test_that("symmetry: interval for x is the mirror of n - x", {
  a <- mysterycall_wilson_ci(3, 17)
  b <- mysterycall_wilson_ci(14, 17)
  expect_equal(a$lower, 1 - b$upper, tolerance = 1e-12)
  expect_equal(a$upper, 1 - b$lower, tolerance = 1e-12)
})

test_that("handles huge n without overflow", {
  out <- mysterycall_wilson_ci(5e8, 1e9)
  expect_equal(out$proportion, 0.5)
  expect_lt(out$upper - out$lower, 1e-4)
})

test_that("exact bounds at x = 0 and x = n", {
  out <- mysterycall_wilson_ci(c(0, 21, 0, 9), c(21, 21, 1, 9))
  expect_identical(out$lower[c(1, 3)], c(0, 0))
  expect_identical(out$upper[c(2, 4)], c(1, 1))
})

test_that("agrees with the package's internal Wilson copies to rounding", {
  # The three internal copies are kept (they differ from this function by
  # floating-point rounding only); this pins them together.
  for (n in c(1, 2, 9, 21, 49, 333)) for (x in unique(round(seq(0, n, length.out = 8)))) {
    new <- unlist(mysterycall_wilson_ci(x, n)[c("lower", "upper")], use.names = FALSE)
    expect_equal(mysterycall:::.mc_wilson_ci(x, n), new, tolerance = 1e-14)
    expect_equal(mysterycall:::.wilson_ci(x, n, 0.95), new, tolerance = 1e-14)
  }
  expect_identical(mysterycall:::.mc_wilson_ci(3, 0), c(NA_real_, NA_real_))
})
