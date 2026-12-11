# A fit that glmmTMB returns without an error is not necessarily a usable fit.
# Every dataset here is SYNTHETIC, built from a fixed seed. Each test fails on
# mysterycall 1.7.0, where "did not throw" was treated as success.

quiet <- function(expr) suppressMessages(suppressWarnings(expr))

# small paired design with a hurdle (obtained) and a wait among the obtained
hurdle_small <- function(seed, k = 8) {
  set.seed(seed)
  d <- data.frame(ins = rep(c("Commercial", "Medicaid"), each = k),
                  phys = rep(paste0("p", seq_len(k)), 2))
  d$obtained <- rbinom(2 * k, 1, ifelse(d$ins == "Medicaid", .6, .8))
  d$wait <- ifelse(d$obtained == 1, rnbinom(2 * k, size = 50, mu = 3) + 1L, NA)
  d
}

# well-identified clustered counts: 40 physicians, 6 calls each
clean_counts <- function() {
  set.seed(20261211)
  d <- data.frame(ins = rep(c("Commercial", "Medicaid"), 120),
                  phys = rep(paste0("p", 1:40), each = 6))
  u <- rnorm(40, 0, 0.5)[as.integer(factor(d$phys))]
  d$y <- rnbinom(240, size = 2, mu = exp(log(12) + 0.4 * (d$ins == "Medicaid") + u))
  d
}

test_that("the fit check passes a clean, well-identified fit", {
  skip_if_not_installed("glmmTMB")
  d <- clean_counts()
  fit <- glmmTMB::glmmTMB(y ~ ins + (1 | phys), family = glmmTMB::nbinom2(),
                          data = d)
  res <- .mc_fit_ok(fit)
  expect_true(res$ok)
  expect_identical(res$reason, "")

  # and a well-behaved hurdle analysis stays silent with both parts ok
  d$obtained <- 1L
  d$wait <- d$y + 1L
  d$obtained[seq(1, 240, by = 5)] <- 0L
  d$wait[d$obtained == 0L] <- NA
  expect_no_warning(
    h <- mysterycall_hurdle_wait(d, "obtained", "wait", predictors = "ins",
                                 random_intercept = "phys"))
  expect_true(h$convergence$hurdle$ok)
  expect_true(h$convergence$count$ok)
  expect_no_match(paste(capture.output(print(h)), collapse = "\n"),
                  "NOT CONVERGED")
})

test_that("hurdle_wait warns and flags the hurdle part under complete separation", {
  skip_if_not_installed("glmmTMB")
  set.seed(1)
  d <- data.frame(ins = rep(c("Commercial", "Medicaid"), each = 30),
                  phys = rep(paste0("p", 1:30), 2))
  d$obtained <- c(rep(1L, 30), rbinom(30, 1, 0.5))   # Commercial: 30 of 30
  d$wait <- ifelse(d$obtained == 1, rnbinom(60, size = 2, mu = 12) + 1L, NA)

  expect_warning(
    h <- mysterycall_hurdle_wait(d, "obtained", "wait", predictors = "ins",
                                 random_intercept = "phys"),
    "hurdle part")
  expect_false(h$convergence$hurdle$ok)
  expect_match(h$convergence$hurdle$reason, "separation")
  expect_true(h$convergence$count$ok)
  # still returns the object, and print says which part is unreliable
  expect_s3_class(h, "mysterycall_hurdle_wait")
  out <- capture.output(print(h))
  expect_length(grep("NOT CONVERGED / UNRELIABLE", out), 1L)
})

test_that("hurdle_wait warns when the count part did not converge", {
  skip_if_not_installed("glmmTMB")
  # On the development machine seed 1 gives a non-positive-definite Hessian
  # and seed 4 optimizer code 1. A borderline Hessian can differ by platform,
  # so each design is judged against what its own fitted object records.
  n_bad <- 0L
  for (seed in c(1, 4)) {
    d <- hurdle_small(seed)
    w <- character(0)
    h <- withCallingHandlers(
      mysterycall_hurdle_wait(d, "obtained", "wait", predictors = "ins",
                              random_intercept = "phys"),
      warning = function(x) {
        w <<- c(w, conditionMessage(x))
        invokeRestart("muffleWarning")
      })
    bad <- !isTRUE(h$count_model$fit$convergence == 0L) ||
      !isTRUE(h$count_model$sdr$pdHess)
    n_bad <- n_bad + bad
    expect_identical(any(grepl("count part", w)), bad)
    expect_identical(isFALSE(h$convergence$count$ok), bad)
    expect_identical(
      any(grepl("NOT CONVERGED / UNRELIABLE", capture.output(print(h)))), bad)
  }
  expect_gt(n_bad, 0L)
})

test_that("nb_power counts non-converged simulated fits as failed", {
  skip_if_not_installed("glmmTMB")
  # near-Poisson counts, no physician variance: many fits have a
  # non-positive-definite Hessian yet return a finite p-value
  expect_warning(
    res <- mysterycall_nb_power(n_physicians = 10, calls_per_physician = 2L,
                                irr = 0.75, theta = 50, baseline_mean = 21,
                                sigma_u = 0, n_sim = 60, seed = 42L),
    "fits failed")
  expect_gt(res$n_failed, 0L)
  n_ok <- res$n_sim - res$n_failed
  # both operating characteristics, from the same rejection count
  expect_equal(res$power_failures_as_nonrejections * res$n_sim,
               res$power * n_ok)
  expect_lt(res$power_failures_as_nonrejections, res$power)
})

test_that("power_curve carries n_failed and the unconditional power into $data", {
  skip_if_not_installed("glmmTMB")
  skip_if_not_installed("ggplot2")
  pc <- quiet(mysterycall_power_curve(
    n_range = 10, irr_values = 0.75, calls_per_physician = 2L, theta = 50,
    baseline_mean = 21, sigma_u = 0, n_sim = 20, seed = 42L, plot = FALSE))
  expect_true(all(c("n_failed", "power_failures_as_nonrejections") %in%
                    names(pc$data)))
  expect_gt(pc$data$n_failed, 0L)
})

test_that("marginal power uses one denominator, the usable fits", {
  # the fitting step is mocked so the aggregation is tested exactly:
  # 4 of 10 replicates did not converge and carry tiny p-values
  i <- 0L
  local_mocked_bindings(.mc_marginal_one = function(...) {
    i <<- i + 1L
    bad <- i <= 4L
    list(cond_p = if (bad) 1e-6 else 0.5, unw_p = 0.01, pop_p = 0.01,
         unw_est = if (bad) 1000 else 2, pop_est = if (bad) 1000 else 3,
         converged = !bad, family = "negbin")
  })
  expect_warning(
    row <- .mc_marginal_at_n(
      n_subject = 10, fix = NULL, int_term = "x", sigma_subject = 0.3, phi = 2,
      stratum_sampling = 0.5, pop_stratum = 0.3, condition_levels = c("A", "B"),
      family = "negbin", disp_threshold = 1.5, alpha = 0.05, n_sim = 10),
    "4 of 10")
  expect_identical(row$n_failed, 4)
  expect_equal(row$convergence_rate, 0.6)
  expect_equal(row$pow_cond_interaction, 0)   # was 0.4 with the bad fits in
  expect_equal(row$pow_marg_unweighted, 1)
  expect_equal(row$mean_marg_unw_est, 2)
  expect_equal(row$mean_marg_pop_est, 3)
})

test_that("leave_one_out reports converged = FALSE for a refit that did not converge", {
  skip_if_not_installed("glmmTMB")
  set.seed(2)
  d <- data.frame(g = factor(rep(c("a", "b"), 20)),
                  phys = factor(rep(paste0("p", 1:5), each = 8)))
  d$y <- rnbinom(40, size = 50, mu = ifelse(d$g == "b", 4, 3))
  fit <- quiet(glmmTMB::glmmTMB(y ~ g + (1 | phys),
                                family = glmmTMB::nbinom2(), data = d))
  loo <- quiet(mysterycall_leave_one_out(fit, d, group = "phys", term = "gb"))

  # the truth, refit by hand: was the Hessian positive definite?
  pd <- vapply(loo$table$group_excluded, function(lv) {
    rf <- quiet(stats::update(fit, data = d[d$phys != lv, , drop = FALSE]))
    isTRUE(rf$sdr$pdHess) && isTRUE(rf$fit$convergence == 0L)
  }, logical(1), USE.NAMES = FALSE)
  expect_false(all(pd))            # this dataset has a bad refit ...
  expect_true(any(pd))             # ... and good ones
  expect_identical(loo$table$converged, pd)
  # the bad refit still has a finite p-value, which is why the flag matters
  expect_true(all(is.finite(loo$table$p_value[!pd])))
})

test_that("icc and model_metrics warn on a model recorded as not converged", {
  skip_if_not_installed("glmmTMB")
  m <- mysterycall_nb_model(clean_counts(), "y", "ins", "phys")
  expect_true(m$convergence$converged)
  expect_no_warning(icc_ok <- mysterycall_icc(m))
  expect_identical(icc_ok$n_boot_failed, 0L)
  expect_no_warning(mysterycall_model_metrics(m))

  m$convergence$converged <- FALSE
  expect_warning(mysterycall_icc(m), "did not converge")
  expect_warning(mysterycall_model_metrics(m), "did not converge")
})

test_that("icc drops and counts bootstrap refits that did not converge", {
  skip_if_not_installed("glmmTMB")
  set.seed(7)
  d <- data.frame(ins = rep(c("a", "b"), 20),
                  phys = rep(paste0("p", 1:5), each = 8))
  d$y <- rnbinom(40, size = 50, mu = ifelse(d$ins == "b", 4, 3))
  m <- quiet(mysterycall_nb_model(d, "y", "ins", "phys"))
  icc <- quiet(mysterycall_icc(m, n_boot = 20L, seed = 1L))
  expect_gt(icc$n_boot_failed, 0L)
  expect_lte(icc$n_boot_failed, 20L)
  expect_null(attributes(icc$ci)$n_failed)
})

test_that("auto_model does not call a singular LMM defensible", {
  skip_if_not_installed("glmmTMB")
  skip_if_not_installed("lme4")
  make <- function(seed) {
    set.seed(seed)
    d <- data.frame(ins = rep(c("A", "B"), 60),
                    phys = rep(paste0("p", 1:20), each = 6))
    d$y <- pmax(0L, as.integer(round(rnorm(120, 60, 12))))
    d
  }
  # seed 1: normal residuals, wide range, but a singular LMM
  a <- quiet(mysterycall_auto_model(make(1), "y", "ins", "phys"))
  expect_true(a$selection$lmm$convergence$singular)
  expect_gte(a$selection$lmm_shapiro_p, 0.05)
  expect_false(a$selection$lmm_defensible)
  expect_match(a$selection$lmm_recommendation, "singular")
  # seed 5: same design, non-singular LMM, still defensible
  b <- quiet(mysterycall_auto_model(make(5), "y", "ins", "phys"))
  expect_false(b$selection$lmm$convergence$singular)
  expect_true(b$selection$lmm_defensible)
})
