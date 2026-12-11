# A fit that returns without an error is not necessarily a usable fit.
# Every dataset here is SYNTHETIC, built from a fixed seed. Each test fails on
# mysterycall 1.7.0, where "did not throw" was treated as success.
#
# Whether a borderline fit converges can differ by platform, so no test relies
# on a particular seed failing. Each one either
#   (a) compares the function with a diagnosis made in the same test, on the
#       same platform, straight from the fitted objects, or
#   (b) forces the failure branch deterministically (a fit whose optimizer
#       code is set to 1, or a mocked fitting step).

quiet <- function(expr) suppressMessages(suppressWarnings(expr))

catch_warnings <- function(expr) {
  w <- character(0)
  v <- withCallingHandlers(
    suppressMessages(expr),
    warning = function(x) {
      w <<- c(w, conditionMessage(x))
      invokeRestart("muffleWarning")
    })
  list(value = v, warnings = w)
}

# the diagnosis, written independently of the package's own check
hand_bad <- function(fit) {
  se <- suppressWarnings(summary(fit)$coefficients$cond[, "Std. Error"])
  !isTRUE(fit$fit$convergence == 0L) || !isTRUE(fit$sdr$pdHess) ||
    any(!is.finite(se)) || any(se > 100)
}

# Wrap glmmTMB::glmmTMB for the rest of the calling test: every fit is passed
# through unchanged except that `force(i)` can mark the i-th fit as not
# converged (optimizer code 1; estimates and p-values stay finite). The
# returned environment logs each fit's hand diagnosis and the p-value of its
# second fixed effect.
record_glmmTMB <- function(force = function(i) FALSE, env = parent.frame()) {
  real <- glmmTMB::glmmTMB
  log <- new.env()
  log$bad <- logical(0)
  log$p <- numeric(0)
  local_mocked_bindings(
    glmmTMB = function(...) {
      fit <- real(...)
      i <- length(log$bad) + 1L
      if (force(i)) fit$fit$convergence <- 1L
      log$bad[i] <- hand_bad(fit)
      log$p[i] <- suppressWarnings(summary(fit)$coefficients$cond[2, 4])
      fit
    },
    .package = "glmmTMB", .env = env
  )
  log
}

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

clean_hurdle <- function() {
  d <- clean_counts()
  d$obtained <- 1L
  d$wait <- d$y + 1L
  d$obtained[seq(1, 240, by = 5)] <- 0L
  d$wait[d$obtained == 0L] <- NA
  d
}

test_that("the fit check passes a clean fit and rejects a forced failure", {
  skip_if_not_installed("glmmTMB")
  d <- clean_counts()
  fit <- glmmTMB::glmmTMB(y ~ ins + (1 | phys), family = glmmTMB::nbinom2(),
                          data = d)
  res <- .mc_fit_ok(fit)
  expect_identical(res$ok, !hand_bad(fit))
  expect_true(res$ok)
  expect_identical(res$reason, "")

  # deterministic failures: no optimizer involved
  bad_hess <- fit
  bad_hess$sdr$pdHess <- FALSE
  expect_false(.mc_fit_ok(bad_hess)$ok)
  expect_match(.mc_fit_ok(bad_hess)$reason, "Hessian")
  bad_code <- fit
  bad_code$fit$convergence <- 1L
  expect_false(.mc_fit_ok(bad_code)$ok)
  expect_match(.mc_fit_ok(bad_code)$reason, "optimizer code 1")

  # glm fits have no Hessian flag: IRLS convergence and the SEs are checked
  g <- stats::glm(y ~ ins, family = stats::poisson(), data = d)
  expect_true(.mc_fit_ok(g)$ok)
  g$converged <- FALSE
  expect_false(.mc_fit_ok(g)$ok)

  # a well-behaved hurdle analysis stays silent with both parts ok
  expect_no_warning(
    h <- mysterycall_hurdle_wait(clean_hurdle(), "obtained", "wait",
                                 predictors = "ins", random_intercept = "phys"))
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

  r <- catch_warnings(
    mysterycall_hurdle_wait(d, "obtained", "wait", predictors = "ins",
                            random_intercept = "phys"))
  h <- r$value
  # separation is structural (one arm has no failures), not an optimizer
  # accident: the direct diagnosis must find it on every platform
  expect_true(hand_bad(h$hurdle_model))
  expect_true(any(grepl("hurdle part", r$warnings)))
  expect_false(h$convergence$hurdle$ok)
  expect_identical(h$convergence$count$ok, !hand_bad(h$count_model))
  expect_s3_class(h, "mysterycall_hurdle_wait")
  expect_true(any(grepl("NOT CONVERGED / UNRELIABLE", capture.output(print(h)))))
})

test_that("hurdle_wait flags whichever part did not converge (forced)", {
  skip_if_not_installed("glmmTMB")
  d <- clean_hurdle()
  # the hurdle fit is the first glmmTMB call, the count fit the second
  for (part in c("hurdle", "count")) {
    local({
      log <- record_glmmTMB(force = function(i) i == match(part, c("hurdle", "count")))
      r <- catch_warnings(
        mysterycall_hurdle_wait(d, "obtained", "wait", predictors = "ins",
                                random_intercept = "phys"))
      h <- r$value
      other <- setdiff(c("hurdle", "count"), part)
      expect_identical(log$bad[match(part, c("hurdle", "count"))], TRUE)
      expect_true(any(grepl(paste(part, "part"), r$warnings)))
      expect_false(h$convergence[[part]]$ok)
      expect_match(h$convergence[[part]]$reason, "optimizer code 1")
      expect_identical(h$convergence[[other]]$ok,
                       !log$bad[match(other, c("hurdle", "count"))])
      expect_identical(
        sum(grepl("NOT CONVERGED / UNRELIABLE", capture.output(print(h)))),
        sum(log$bad))
    })
  }
})

test_that("hurdle_wait agrees with each count fit's own diagnostics", {
  skip_if_not_installed("glmmTMB")
  # small near-Poisson designs whose count fit is borderline; whatever the
  # platform decides, the flag, the warning and the print line must follow it
  for (seed in c(1, 4)) {
    r <- catch_warnings(
      mysterycall_hurdle_wait(hurdle_small(seed), "obtained", "wait",
                              predictors = "ins", random_intercept = "phys"))
    h <- r$value
    bad <- hand_bad(h$count_model)
    expect_identical(any(grepl("count part", r$warnings)), bad)
    expect_identical(isFALSE(h$convergence$count$ok), bad)
  }
})

test_that("nb_power counts non-converged fits as failed and reports both powers", {
  skip_if_not_installed("glmmTMB")
  # near-Poisson counts, no physician variance (fits fail on their own on
  # some platforms), plus every fifth fit forced to optimizer code 1
  n_sim <- 40L
  log <- record_glmmTMB(force = function(i) i %% 5L == 0L)
  r <- catch_warnings(
    mysterycall_nb_power(n_physicians = 10, calls_per_physician = 2L,
                         irr = 0.75, theta = 50, baseline_mean = 21,
                         sigma_u = 0, n_sim = n_sim, seed = 42L))
  res <- r$value
  n_valid <- sum(!log$bad)            # fits that errored never reach the log
  n_reject <- sum(log$p[!log$bad] < 0.05)
  expect_gte(n_sim - n_valid, 8L)     # the 8 forced failures at least
  expect_identical(res$n_failed, n_sim - n_valid)
  expect_identical(res$n_valid, n_valid)
  expect_equal(res$power, n_reject / n_valid)
  expect_equal(res$power_failures_as_nonrejections, n_reject / n_sim)
  expect_true(any(grepl("fits failed", r$warnings)))
  out <- paste(capture.output(print(res)), collapse = "\n")
  expect_match(out, sprintf("of %d valid", n_valid))
  expect_match(out, sprintf("of %d simulated", n_sim))
})

test_that("power_curve carries both powers with their denominators", {
  skip_if_not_installed("glmmTMB")
  skip_if_not_installed("ggplot2")
  log <- record_glmmTMB(force = function(i) i %% 4L == 0L)
  pc <- quiet(mysterycall_power_curve(
    n_range = 10, irr_values = 0.75, calls_per_physician = 2L, theta = 50,
    baseline_mean = 21, sigma_u = 0, n_sim = 20, seed = 42L, plot = FALSE))
  n_valid <- sum(!log$bad)
  n_reject <- sum(log$p[!log$bad] < 0.05)
  expect_gte(20L - n_valid, 5L)
  expect_identical(pc$data$n_failed, 20L - n_valid)
  expect_identical(pc$data$n_valid, n_valid)
  expect_identical(pc$data$n_sim, 20L)
  expect_equal(pc$data$power, n_reject / n_valid)
  expect_equal(pc$data$power_failures_as_nonrejections, n_reject / 20)
})

test_that("adjusted_power counts non-converged fits as failed and reports both powers", {
  skip_if_not_installed("glmmTMB")
  n_sim <- 30L
  log <- record_glmmTMB(force = function(i) i %% 5L == 0L)
  r <- catch_warnings(
    mysterycall_adjusted_power(n_total = 60, rural_frac = 0.4, wait_urban = 10,
                               wait_rural = 14, phi = 50, state_icc = 0.02,
                               n_states = 8, n_subspecs = 3, n_extra_covars = 0,
                               n_sim = n_sim, seed = 11))
  res <- r$value
  n_valid <- sum(!log$bad)
  n_reject <- sum(log$p[!log$bad] < 0.05)   # second fixed effect is `rural`
  expect_gte(n_sim - n_valid, 6L)
  expect_identical(res$n_failed, n_sim - n_valid)
  expect_identical(res$n_valid, n_valid)
  expect_identical(res$n_sim, n_sim)
  expect_equal(res$power, n_reject / n_valid)
  expect_equal(res$power_failures_as_nonrejections, n_reject / n_sim)
  expect_equal(res$convergence_rate, n_valid / n_sim)
  expect_true(any(grepl("fits failed", r$warnings)))
})

test_that("twopart_power counts non-converged replicates as failed and reports both powers", {
  skip_if_not_installed("MASS")
  n_total <- 60L; n_sim <- 40L; phi <- 50; seed <- 5L
  force <- function(k) k %% 4L == 0L
  real_nb <- MASS::glm.nb

  # hand replica of the simulation loop, same seed, with the same forcing
  replica <- withr::with_seed(seed, {
    n_trt <- round(n_total * 0.5)
    group <- c(rep(0L, n_total - n_trt), rep(1L, n_trt))
    p_off <- ifelse(group == 1L, 0.5, 0.7)
    mu_w <- ifelse(group == 1L, 9, 6)
    k <- 0L
    t(vapply(seq_len(n_sim), function(i) {
      offered <- rbinom(n_total, 1, p_off)
      wait <- rep(NA_real_, n_total)
      has <- offered == 1L
      if (any(has)) wait[has] <- rnbinom(sum(has), mu = mu_w[has], size = phi)
      dat <- data.frame(offered = offered, wait = wait, group = group)
      of <- suppressWarnings(stats::glm(offered ~ group,
                                        family = stats::binomial(), data = dat))
      sub <- dat[has, , drop = FALSE]
      if (length(unique(sub$group)) < 2L || nrow(sub) < 6L) return(c(NA, NA, 1))
      wf <- tryCatch(suppressWarnings(real_nb(wait ~ group, data = sub)),
                     error = function(e) NULL)
      if (is.null(wf)) return(c(NA, NA, 1))
      k <<- k + 1L
      co <- summary(of)$coefficients
      cw <- summary(wf)$coefficients
      se <- c(co[, "Std. Error"], cw[, "Std. Error"])
      bad <- force(k) || !isTRUE(of$converged) || !isTRUE(wf$converged) ||
        !is.null(wf$th.warn) || any(!is.finite(se)) || any(se > 100)
      c(co["group", 4], cw["group", 4], bad)
    }, numeric(3)))
  })
  ok <- replica[, 3] == 0
  expect_gte(sum(!ok), 1L)

  calls <- 0L
  local_mocked_bindings(
    glm.nb = function(formula, data, ...) {
      fit <- real_nb(formula, data = data, ...)
      calls <<- calls + 1L
      if (force(calls)) fit$converged <- FALSE
      fit
    },
    .package = "MASS"
  )
  r <- catch_warnings(
    mysterycall_twopart_power(n_total, offer_ref = 0.7, offer_trt = 0.5,
                              wait_ref = 6, wait_trt = 9, phi = phi,
                              n_sim = n_sim, seed = seed))
  tab <- r$value$table
  expect_gte(calls %/% 4L, 1L)                   # the forced branch ran
  expect_identical(as.integer(tab$n_failed), sum(!ok))
  expect_identical(as.integer(tab$n_valid), sum(ok))
  expect_equal(tab$pow_offer, sum(replica[ok, 1] < 0.05) / sum(ok))
  expect_equal(tab$pow_wait, sum(replica[ok, 2] < 0.05) / sum(ok))
  expect_equal(tab$pow_offer_failures_as_nonrejections,
               sum(replica[ok, 1] < 0.05) / n_sim)
  expect_equal(tab$pow_wait_failures_as_nonrejections,
               sum(replica[ok, 2] < 0.05) / n_sim)
  expect_equal(tab$convergence_rate, sum(ok) / n_sim)
  expect_true(any(grepl("replicates failed", r$warnings)))
})

test_that("marginal power uses one denominator and reports both powers", {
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
  expect_identical(row$n_valid, 6L)
  expect_equal(row$convergence_rate, 0.6)
  expect_equal(row$pow_cond_interaction, 0)   # was 0.4 with the bad fits in
  expect_equal(row$pow_marg_unweighted, 1)
  expect_equal(row$pow_cond_interaction_failures_as_nonrejections, 0)
  expect_equal(row$pow_marg_unweighted_failures_as_nonrejections, 0.6)
  expect_equal(row$pow_marg_popweighted_failures_as_nonrejections, 0.6)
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
  # refits run in group order; the second is forced to optimizer code 1 and
  # the others are judged by their own diagnostics
  log <- record_glmmTMB(force = function(i) i == 2L)
  loo <- quiet(mysterycall_leave_one_out(fit, d, group = "phys", term = "gb"))
  expect_length(log$bad, 5L)
  expect_true(log$bad[2])
  expect_identical(loo$table$converged, !log$bad)
  # the bad refit still has a finite p-value, which is why the flag matters
  expect_true(all(is.finite(loo$table$p_value[log$bad])))
})

test_that("icc and model_metrics warn on a model recorded as not converged", {
  skip_if_not_installed("glmmTMB")
  m <- quiet(mysterycall_nb_model(clean_counts(), "y", "ins", "phys"))
  skip_if(hand_bad(m$model), "the clean model did not converge on this platform")
  expect_no_warning(icc_ok <- mysterycall_icc(m))
  expect_identical(icc_ok$n_boot_failed, 0L)
  expect_no_warning(mysterycall_model_metrics(m))

  m$convergence$converged <- FALSE
  expect_warning(mysterycall_icc(m), "did not converge")
  expect_warning(mysterycall_model_metrics(m), "did not converge")
})

test_that("icc drops and counts bootstrap refits that did not converge", {
  skip_if_not_installed("glmmTMB")
  m <- quiet(mysterycall_nb_model(clean_counts(), "y", "ins", "phys"))
  # the first 5 of 15 refits are forced to optimizer code 1
  log <- record_glmmTMB(force = function(i) i <= 5L)
  icc <- quiet(mysterycall_icc(m, n_boot = 15L, seed = 1L))
  expect_gte(sum(log$bad), 5L)
  expect_identical(icc$n_boot_failed, 15L - sum(!log$bad))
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
  # whatever lme4 decides on this platform, the verdict must follow it
  for (seed in c(1, 5)) {
    d <- make(seed)
    a <- quiet(mysterycall_auto_model(d, "y", "ins", "phys"))
    cv <- a$selection$lmm$convergence
    expect_identical(
      a$selection$lmm_defensible,
      a$selection$lmm_shapiro_p >= 0.05 && diff(range(d$y)) >= 30 &&
        isTRUE(cv$converged) && !isTRUE(cv$singular))
  }
  # deterministic: the same LMM, reported as singular
  d <- make(5)
  real_lmm <- mysterycall_lmm
  local_mocked_bindings(mysterycall_lmm = function(...) {
    res <- real_lmm(...)
    res$convergence$singular <- TRUE
    res
  })
  a <- quiet(mysterycall_auto_model(d, "y", "ins", "phys"))
  expect_gte(a$selection$lmm_shapiro_p, 0.05)
  expect_false(a$selection$lmm_defensible)
  expect_match(a$selection$lmm_recommendation, "singular")
})
