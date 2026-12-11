# Adversarial tests for mysterycall_check_ratio_ci().
# Rules: est within tol of sqrt(lower * upper); CI excludes 1 exactly when
# p < alpha.

chk <- mysterycall_check_ratio_ci

test_that("geometric midpoint known answers", {
  # exp(log(1.1) + log(1.53)) / 2 = sqrt(1.683) = 1.29730
  r <- chk(1.30, 1.10, 1.53)
  expect_true(r$midpoint_ok)
  expect_equal(sqrt(1.10 * 1.53), 1.297305, tolerance = 1e-6)
  # Exact constructions from a log-scale estimate and SE
  b <- log(1.42); se <- 0.11
  lo <- exp(b - 1.96 * se); hi <- exp(b + 1.96 * se)
  expect_true(chk(1.42, lo, hi)$midpoint_ok)
  expect_true(chk(exp(-0.3), exp(-0.3 - 0.4), exp(-0.3 + 0.4))$midpoint_ok)
  # Arithmetic midpoint is not the geometric midpoint for a wide interval
  expect_false(chk((0.5 + 4) / 2, 0.5, 4)$midpoint_ok)
  expect_true(chk(sqrt(0.5 * 4), 0.5, 4)$midpoint_ok)
})

test_that("an estimate copied from another model fails the midpoint check", {
  expect_false(chk(1.25, 1.10, 1.53)$midpoint_ok)   # gap 0.047
  expect_false(chk(1.30, 1.20, 1.53)$midpoint_ok)   # sqrt = 1.355
})

test_that("tol bounds the allowed rounding gap", {
  mid <- sqrt(1.10 * 1.53)
  expect_true(chk(mid + 0.014, 1.10, 1.53)$midpoint_ok)
  expect_false(chk(mid + 0.016, 1.10, 1.53)$midpoint_ok)
  expect_true(chk(mid + 0.016, 1.10, 1.53, tol = 0.02)$midpoint_ok)
  expect_false(chk(mid + 0.001, 1.10, 1.53, tol = 0)$midpoint_ok)
  expect_true(chk(2, 1, 4, tol = 0)$midpoint_ok)
})

test_that("CI excludes 1 exactly when p < alpha", {
  expect_true(chk(1.30, 1.10, 1.53, p = 0.002)$ci_p_ok)
  expect_false(chk(1.30, 1.10, 1.53, p = 0.20)$ci_p_ok)
  expect_true(chk(1.05, 0.90, 1.22, p = 0.54)$ci_p_ok)
  expect_false(chk(1.05, 0.90, 1.22, p = 0.01)$ci_p_ok)
  # protective ratios: interval below 1
  expect_true(chk(0.70, 0.55, 0.89, p = 0.004)$ci_p_ok)
  expect_false(chk(0.70, 0.55, 0.89, p = 0.40)$ci_p_ok)
})

test_that("boundary cases at 1 and at alpha", {
  # lower exactly 1 does not exclude 1; p exactly alpha is not significant
  expect_true(chk(1.2, 1, 1.44, p = 0.05)$ci_p_ok)
  expect_false(chk(1.2, 1, 1.44, p = 0.049)$ci_p_ok)
  expect_true(chk(0.8, 0.64, 1, p = 0.05)$ci_p_ok)
})

test_that("alpha changes the decision", {
  expect_false(chk(1.30, 1.10, 1.53, p = 0.02, alpha = 0.01)$ci_p_ok)
  expect_true(chk(1.30, 1.10, 1.53, p = 0.005, alpha = 0.01)$ci_p_ok)
  expect_true(chk(1.05, 0.90, 1.22, p = 0.07, alpha = 0.10)$ci_p_ok == FALSE)
})

test_that("p = NULL gives NA ci_p_ok with one per row", {
  r <- chk(c(1.3, 1.05), c(1.1, 0.9), c(1.53, 1.22))
  expect_identical(r$ci_p_ok, c(NA, NA))
  expect_identical(r$midpoint_ok, c(TRUE, TRUE))
})

test_that("output shape and values are carried through", {
  r <- chk(c(1.3, 1.25), c(1.1, 1.1), c(1.53, 1.53), p = c(0.002, 0.5))
  expect_s3_class(r, "data.frame")
  expect_named(r, c("est", "lower", "upper", "midpoint_ok", "ci_p_ok"))
  expect_identical(nrow(r), 2L)
  expect_identical(r$est, c(1.3, 1.25))
  expect_identical(r$midpoint_ok, c(TRUE, FALSE))
  expect_identical(r$ci_p_ok, c(TRUE, FALSE))
})

test_that("row permutation permutes results", {
  est <- c(1.3, 1.25, 0.7, 1.05); lo <- c(1.1, 1.1, 0.55, 0.9)
  hi <- c(1.53, 1.53, 0.89, 1.22); p <- c(0.002, 0.002, 0.4, 0.54)
  r <- chk(est, lo, hi, p)
  o <- c(4, 2, 1, 3)
  r2 <- chk(est[o], lo[o], hi[o], p[o])
  expect_identical(r2$midpoint_ok, r$midpoint_ok[o])
  expect_identical(r2$ci_p_ok, r$ci_p_ok[o])
})

test_that("NA inputs give NA flags rather than TRUE", {
  r <- chk(c(1, NA), c(0.5, 1), c(2, 2), p = c(0.5, 0.01))
  expect_identical(r$midpoint_ok, c(TRUE, NA))
  expect_true(r$ci_p_ok[1])
  expect_identical(chk(1.3, 1.1, 1.53, p = NA_real_)$ci_p_ok, NA)
})

test_that("zero-length input gives a zero-row frame", {
  r <- chk(numeric(0), numeric(0), numeric(0))
  expect_identical(nrow(r), 0L)
})

test_that("negative ratios and length mismatches are rejected", {
  expect_error(chk(-1, 0.5, 2))
  expect_error(chk(1, -0.5, 2))
  expect_error(chk(1, 0.5, -2))
  expect_error(chk(c(1, 2), 0.5, 2))
  expect_error(chk(1, c(0.5, 0.6), 2))
  expect_error(chk("1.3", 1.1, 1.53))
})
