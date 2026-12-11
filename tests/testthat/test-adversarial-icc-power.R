# Adversarial tests for the log-link ICC, caller-effect report and power
# formulas. Synthetic data only.

ldv <- function(...) mysterycall:::.mysterycall_latent_dist_var(...)

# ---- 1. log-link observation-level variance -------------------------------

test_that("NB ICC converges to the Poisson ICC as theta grows", {
  s2 <- 0.5
  lam <- 21
  icc_pois <- s2 / (s2 + ldv("poisson", lam))
  icc_nb <- s2 / (s2 + ldv("nbinom", lam, 1e8))
  expect_equal(icc_nb, icc_pois, tolerance = 1e-6)
  # hand value: log(1 + 1/21)
  expect_equal(ldv("poisson", 21), log(22 / 21))
  expect_equal(ldv("nbinom", 21, 2), log(1 + 1 / 21 + 1 / 2))
})

test_that("NB ICC is monotone increasing in theta and lies in [0, 1]", {
  thetas <- c(1e-3, 0.1, 0.5, 1, 2, 5, 20, 100, 1e4)
  for (lam in c(0.01, 1, 21, 1e5)) {
    for (s2 in c(0, 1e-6, 0.5, 50)) {
      icc <- vapply(thetas, function(t) s2 / (s2 + ldv("nbinom", lam, t)), 1)
      expect_true(all(icc >= 0 & icc <= 1))
      if (s2 > 0) expect_true(all(diff(icc) > 0))
    }
  }
})

test_that("old pi^2/3 behaviour is gone for log links (ICC no longer collapses)", {
  # Old code gave 0.00005 at theta = 100; the Poisson-limit value is about 0.91
  expect_gt(0.5 / (0.5 + ldv("nbinom", 21, 100)), 0.85)
  expect_equal(ldv("binomial"), pi^2 / 3)
})

test_that("unusable theta falls back to Poisson; bad lambda errors", {
  expect_equal(ldv("nbinom", 5, NA), ldv("poisson", 5))
  expect_equal(ldv("nbinom", 5, NULL), ldv("poisson", 5))
  expect_equal(ldv("nbinom", 5, Inf), ldv("poisson", 5))
  expect_equal(ldv("nbinom", 5, -1), ldv("poisson", 5))
  for (bad in list(NULL, NA_real_, 0, -2, Inf, c(1, 2))) {
    expect_error(ldv("poisson", bad), "lambda")
  }
})

test_that("mysterycall_icc on a fitted Poisson GLMM uses the mean fitted count", {
  skip_if_not_installed("lme4")
  set.seed(11)
  phys <- factor(rep(seq_len(30), each = 4))
  u <- stats::rnorm(30, 0, 0.6)
  y <- stats::rpois(120, exp(log(10) + u[phys]))
  fit <- suppressWarnings(lme4::glmer(y ~ 1 + (1 | phys), family = stats::poisson))
  mr <- structure(list(model = fit), class = "mysterycall_poisson_model")
  res <- mysterycall_icc(mr)
  s2 <- as.numeric(lme4::VarCorr(fit)[[1L]])
  lam <- mean(stats::fitted(fit))
  expect_equal(res$icc, s2 / (s2 + log(1 + 1 / lam)), tolerance = 1e-10)
  expect_true(res$icc > 0 && res$icc < 1)
  rev <- mysterycall_random_effect_variance(fit)
  expect_equal(rev$icc, res$icc, tolerance = 1e-10)
})

# ---- 2. caller-effect ICC report ----------------------------------------

test_that("caller-effect report: higher caller spread gives higher ICC, no kappa", {
  set.seed(3)
  mk <- function(p) data.frame(
    caller_id = rep(c("a", "b", "c", "d"), each = 50),
    offered = stats::rbinom(200, 1, rep(p, each = 50))
  )
  lo <- mysterycall_icc_report(mk(c(0.5, 0.5, 0.5, 0.5)))
  hi <- mysterycall_icc_report(mk(c(0.05, 0.95, 0.1, 0.9)))
  expect_gt(hi$icc, lo$icc)
  expect_null(hi$kappa)
  expect_no_match(hi$sentence, "excellent|good|poor|agreement|kappa")
  expect_match(hi$sentence, "attributable to which caller")
  expect_match(mysterycall_icc_report(mk(rep(.5, 4)), conf_level = 0.9)$sentence,
               "90% CI", fixed = TRUE)
})

test_that("caller-effect report handles all-events and factor callers", {
  df <- data.frame(caller_id = factor(rep(c("x", "y"), each = 5)), offered = 1)
  expect_warning(r <- mysterycall_icc_report(df), "identical")
  expect_equal(r$icc, 0)
})

test_that("mysterycall_icc_sentence uses conf_level, not a hardcoded 95", {
  obj <- structure(list(icc = 0.2, ci = c(0.1, 0.3), conf_level = 0.9),
                   class = "mysterycall_icc")
  expect_match(mysterycall_icc_sentence(obj), "90% bootstrap CI", fixed = TRUE)
  obj$conf_level <- NULL
  expect_match(mysterycall_icc_sentence(obj), "95% bootstrap CI", fixed = TRUE)
})

# ---- 3/4. count power: NB variance, design effect direction -------------

pp <- function(...) suppressMessages(mysterycall_poisson_power(...))

test_that("NB variance matches a hand calculation", {
  z <- stats::qnorm(0.975) + stats::qnorm(0.8)
  hand <- ceiling(z^2 * (1 / 21 + 1 / 15.75 + 2 / 2) / log(0.75)^2)
  r <- pp(0.75, 21, theta = 2)
  expect_equal(r$n_per_arm, hand)
  expect_gt(r$n_per_arm, 100)
  expect_warning(p <- pp(0.75, 21), "overdispersed")
  expect_equal(p$n_per_arm, 11L)
  expect_silent(pp(0.75, 21, theta = 2))
})

test_that("n grows as theta shrinks and converges to Poisson as theta grows", {
  ns <- vapply(c(0.5, 2, 10, 1e9), function(t) pp(0.75, 21, theta = t)$n_per_arm, 1)
  expect_true(all(diff(ns) <= 0))
  expect_equal(ns[4], suppressWarnings(pp(0.75, 21))$n_per_arm)
})

test_that("within design shrinks n with icc; between design inflates it", {
  w0 <- pp(0.75, 21, theta = 2, icc = 0)$n_per_arm
  w5 <- pp(0.75, 21, theta = 2, icc = 0.5)
  expect_lt(w5$n_per_arm, w0)
  expect_equal(w5$design_effect, 0.5, tolerance = 0.01)
  b5 <- pp(0.75, 21, theta = 2, icc = 0.5, both_arms = FALSE, calls_per_cluster = 3)
  expect_equal(b5$design_effect, 2)
  expect_gt(b5$n_per_arm, w0)
  expect_equal(b5$design, "between")
  expect_equal(w5$design, "within")
})

test_that("paired design variance agrees with simulation of the paired contrast", {
  set.seed(5)
  rho <- 0.4
  v0 <- 1 / 21 + 1 / 2
  v1 <- 1 / 15.75 + 1 / 2
  z <- function(n) {
    a <- stats::rnorm(n)
    b <- rho * a + sqrt(1 - rho^2) * stats::rnorm(n)
    cbind(a * sqrt(v0), b * sqrt(v1))
  }
  x <- z(2e5)
  de_sim <- stats::var(x[, 1] - x[, 2]) / (v0 + v1)
  expect_equal(pp(0.75, 21, theta = 2, icc = rho)$design_effect, de_sim,
               tolerance = 0.02)
})

test_that("poisson_power rejects hostile inputs and contradictory designs", {
  expect_error(pp(0.75, 21, theta = 0), "theta")
  expect_error(pp(0.75, 21, theta = NA), "theta")
  expect_error(pp(0.75, 21, theta = "a"), "theta")
  expect_error(pp(0.75, 21, theta = 2, both_arms = NA), "both_arms")
  expect_error(pp(0.75, 21, theta = 2, design = "between"), "contradicts")
  expect_error(pp(0.75, 21, theta = 2, both_arms = FALSE, design = "within"),
               "contradicts")
})

# ---- 5. power_calc uses the design effect in power mode -----------------

pc <- function(...) suppressMessages(mysterycall_power_calc(...))

test_that("power mode uses n / design effect (hand calculation)", {
  z <- stats::qnorm(0.975)
  pv <- 0.7 * 0.3 + 0.6 * 0.4
  hand <- stats::pnorm(sqrt((300 / 1.6) * 0.01 / pv) - z)
  r <- pc(0.7, 0.6, n = 300, icc = 0.2, m = 4)
  expect_equal(r$power, hand)
  expect_lt(r$power, pc(0.7, 0.6, n = 300, icc = 0, m = 4)$power)
  w <- pc(0.7, 0.6, n = 300, icc = 0.2, design = "within")
  expect_equal(w$vif, 0.8)
  expect_gt(w$power, pc(0.7, 0.6, n = 300, icc = 0)$power)
})

test_that("power_calc agrees with pwr-style closed form at icc 0 and round-trips", {
  r <- pc(0.7, 0.5)
  back <- pc(0.7, 0.5, n = r$n_adjusted)
  expect_gte(back$power, 0.8)
  w <- pc(0.7, 0.5, icc = 0.3, design = "within")
  expect_lt(w$n_adjusted, r$n_adjusted)
  expect_gte(pc(0.7, 0.5, n = w$n_adjusted, icc = 0.3, design = "within")$power,
             0.8 - 0.01)
  expect_error(pc(0.7, 0.5, design = "sideways"))
})

# ---- 6. failed simulation fits ------------------------------------------

test_that("nb_power reports n_failed and computes power over successful fits", {
  skip_if_not_installed("glmmTMB")
  real_fit <- glmmTMB::glmmTMB
  calls <- 0L
  local_mocked_bindings(
    glmmTMB = function(...) {
      calls <<- calls + 1L
      if (calls %% 2L == 0L) stop("boom")
      real_fit(...)
    },
    .package = "glmmTMB"
  )
  # huge effect: every successful fit is significant, so power over
  # successes is 1 (counting failures as non-significant would give 0.5)
  # theta = 2 (was 50): near-Poisson draws leave some of the 10 non-erroring
  # fits non-converged, and those now count as failed too
  expect_warning(
    r <- mysterycall_nb_power(30, irr = 0.2, theta = 2, n_sim = 20, seed = 1),
    "fits failed"
  )
  expect_equal(r$n_failed, 10L)
  expect_equal(r$power, 1)
  out <- capture.output(print(r))
  expect_false(any(grepl("Physicians/group", out)))
  expect_true(any(grepl("10 failed", out)))
})
