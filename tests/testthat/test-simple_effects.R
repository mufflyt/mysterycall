sim_calls <- function(seed = 1) {
  set.seed(seed)
  d <- expand.grid(npi = factor(1:40), scenario = factor(c("A", "B", "C")),
                   insurance = factor(c("BCBS", "Medicaid")))
  re <- rnorm(40, 0, 0.4)[d$npi]
  mu <- exp(3.5 + re + 0.3 * (d$insurance == "Medicaid" & d$scenario == "A"))
  d$days <- rnbinom(nrow(d), mu = mu, size = 3)
  d
}

test_that("adjustment spans every by-group, not each group alone", {
  skip_if_not_installed("emmeans"); skip_if_not_installed("glmmTMB")
  d <- sim_calls()
  fit <- glmmTMB::glmmTMB(days ~ insurance * scenario + (1 | npi), data = d,
                          family = glmmTMB::nbinom2)
  se <- mysterycall_simple_effects(fit, specs = "insurance", by = "scenario")
  expect_equal(nrow(se), 3L)
  expect_equal(se$family_size, rep(3L, 3))
  expect_equal(se$p_adjusted, pmin(1, 3 * se$p_raw))
  expect_true(all(se$lower_ci_adj <= se$lower_ci + 1e-12))
  expect_true(all(se$estimate > 0))
})

