# Adversarial tests for binomial support in mysterycall_overdispersion_test().
# Rules: grouped binomial data use Pearson chi-square / df; beta-binomial data
# must be flagged with a quasibinomial / random-effect recommendation; plain
# binomial data must not be flagged; ungrouped 0/1 data are not identifiable
# without unit_id; with unit_id, residuals aggregate within unit.

sim_counts <- function(betabin, seed = 2024, n = 300, size = 20) {
  set.seed(seed)
  x <- rnorm(n)
  p <- stats::plogis(-0.5 + 0.4 * x)
  if (betabin) {
    rho <- 0.15                       # intra-unit correlation
    a <- p * (1 - rho) / rho; b <- (1 - p) * (1 - rho) / rho
    p <- stats::rbeta(n, a, b)
  }
  y <- stats::rbinom(n, size, p)
  data.frame(y = y, f = size - y, x = x)
}

test_that("beta-binomial grouped counts are flagged with the right advice", {
  d <- sim_counts(TRUE)
  fit <- glm(cbind(y, f) ~ x, binomial, d)
  od <- mysterycall_overdispersion_test(fit)
  expect_gt(od$phi, 1.5)
  expect_true(od$category %in% c("moderate", "severe"))
  expect_match(od$recommendation, "quasibinomial")
  expect_match(od$recommendation, "random intercept")
  expect_true(od$binomial$grouped)
})

test_that("plain binomial grouped counts are not flagged", {
  d <- sim_counts(FALSE)
  fit <- glm(cbind(y, f) ~ x, binomial, d)
  od <- mysterycall_overdispersion_test(fit)
  expect_equal(od$phi, 1, tolerance = 0.2)
  expect_true(od$category %in% c("none", "underdispersion"))
  expect_equal(od$phi, sum(residuals(fit, "pearson")^2) / df.residual(fit))
})

test_that("ungrouped 0/1 data are not identifiable without unit_id", {
  set.seed(5)
  d <- data.frame(y = rbinom(200, 1, 0.4), x = rnorm(200))
  od <- mysterycall_overdispersion_test(glm(y ~ x, binomial, d))
  expect_identical(od$category, "not_identifiable")
  expect_match(od$recommendation, "unit_id")
})

test_that("unit_id aggregates clustered 0/1 rows and flags between-unit variation", {
  set.seed(8)
  units <- 60; per <- 15
  u <- rep(seq_len(units), each = per)
  re <- rnorm(units, 0, 1.2)[u]
  d <- data.frame(y = rbinom(units * per, 1, plogis(-0.3 + re)), unit = u)
  fit <- glm(y ~ 1, binomial, d)
  od <- mysterycall_overdispersion_test(fit, unit_id = "unit")
  expect_gt(od$phi, 1.5)
  expect_equal(od$df, units - 1L)
  expect_equal(od$binomial$n_repeated_units, units)
  expect_match(od$recommendation, "quasibinomial")
  # same answer when the ids are passed as a vector
  expect_equal(mysterycall_overdispersion_test(fit, unit_id = d$unit)$phi, od$phi)

  # no clustering: not flagged
  d0 <- data.frame(y = rbinom(units * per, 1, 0.4), unit = u)
  od0 <- mysterycall_overdispersion_test(glm(y ~ 1, binomial, d0), unit_id = "unit")
  expect_lt(od0$phi, 1.5)
})

test_that("bad unit_id is rejected", {
  set.seed(1)
  d <- data.frame(y = rbinom(50, 1, 0.5), u = rep(1:10, 5))
  fit <- glm(y ~ 1, binomial, d)
  expect_error(mysterycall_overdispersion_test(fit, unit_id = 1:3), "one value per")
  expect_error(mysterycall_overdispersion_test(fit, unit_id = "nope"), "not found")
  expect_error(mysterycall_overdispersion_test(fit, unit_id = c(NA, d$u[-1])), "NA")
})

test_that("poisson path is unchanged", {
  set.seed(42)
  d <- data.frame(y = rpois(200, 3), x = rnorm(200))
  fit <- glm(y ~ x, poisson, d)
  od <- mysterycall_overdispersion_test(fit)
  expect_null(od$binomial)
  expect_equal(od$phi, sum(residuals(fit, "pearson")^2) / df.residual(fit))
})
