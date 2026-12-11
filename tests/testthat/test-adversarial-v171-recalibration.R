# Bug: mysterycall_recalibration_assessment() silently turned any family
# other than "binomial" into Poisson, accepted non-0/1 binary outcomes, and
# scored apparent (fitting-data) predictions without warning even though a
# GLM's apparent calibration is intercept 0 / slope 1 by construction.

recal_data <- function(n = 200, seed = 4) {
  set.seed(seed)
  x <- rnorm(n)
  list(x = x, y = rbinom(n, 1, plogis(0.5 + x)))
}

test_that("unknown family is an error, not silent Poisson (exact case)", {
  d <- recal_data()
  expect_error(
    mysterycall_recalibration_assessment(d$y, plogis(d$x), family = "gaussian",
                                         plot = FALSE, basis = "held_out"),
    "should be one of"
  )
  expect_error(
    mysterycall_recalibration_assessment(d$y, plogis(d$x), family = "Binomial",
                                         plot = FALSE, basis = "held_out")
  )
})

test_that("apparent basis warns and is recorded; held_out does not warn", {
  d <- recal_data()
  fit <- glm(d$y ~ d$x, family = binomial)
  expect_warning(
    res <- mysterycall_recalibration_assessment(d$y, fitted(fit), plot = FALSE),
    "by construction"
  )
  expect_equal(res$basis, "apparent")
  expect_equal(res$calibration_intercept, 0, tolerance = 1e-6)
  expect_equal(res$calibration_slope, 1, tolerance = 1e-6)
  expect_no_warning(
    res2 <- mysterycall_recalibration_assessment(d$y, plogis(d$x), plot = FALSE,
                                                 basis = "held_out")
  )
  expect_equal(res2$basis, "held_out")
})

test_that("binomial rejects outcomes that are not 0/1", {
  d <- recal_data()
  for (bad in list(d$y * 2, d$y + 0.5, c(d$y[-1], -1))) {
    expect_error(
      mysterycall_recalibration_assessment(bad, plogis(d$x), plot = FALSE,
                                           basis = "external"),
      "0/1"
    )
  }
  expect_error(
    mysterycall_recalibration_assessment(as.character(d$y), plogis(d$x),
                                         plot = FALSE, basis = "external"),
    "0/1"
  )
})

test_that("logical outcome and NA outcomes are accepted for binomial", {
  d <- recal_data()
  y <- as.logical(d$y); y[1:3] <- NA
  expect_no_error(
    mysterycall_recalibration_assessment(y, plogis(d$x), plot = FALSE,
                                         basis = "held_out")
  )
})

test_that("length mismatch is an error", {
  expect_error(
    mysterycall_recalibration_assessment(c(0, 1, 1), c(0.2, 0.5), plot = FALSE,
                                         basis = "held_out"),
    "same length"
  )
})

test_that("poisson family still fits a log-scale calibration", {
  set.seed(2)
  mu <- exp(rnorm(100, 1, 0.5))
  res <- mysterycall_recalibration_assessment(rpois(100, mu), mu,
                                              family = "poisson", plot = FALSE,
                                              basis = "external")
  expect_true(is.finite(res$calibration_slope))
})

test_that("unknown basis is an error", {
  expect_error(
    mysterycall_recalibration_assessment(c(0, 1), c(0.2, 0.7), plot = FALSE,
                                         basis = "cv")
  )
})
