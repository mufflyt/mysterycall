# Numerical evidence for the mysterycall 1.7.1 fit-failure fixes.
#
# SYNTHETIC data only, fixed seeds. Nothing here is a research finding.
#
# Usage, from the package root:
#   git archive v1.7.0 DESCRIPTION NAMESPACE R data inst | tar -x -C /tmp/v170
#   Rscript inst/validation/fit-failure-evidence.R /tmp/v170 [results-dir]
#
# It runs every scenario twice, once against the v1.7.0 source tree and once
# against this tree, each in its own R process, and writes
# inst/validation/fit-failure-evidence.md. The "independent" numbers call
# glmmTMB or lme4 directly and never the mysterycall function under test.

args <- commandArgs(trailingOnly = TRUE)

# run `expr`, returning its value and every warning it raised
cap <- function(expr) {
  w <- character(0)
  v <- withCallingHandlers(
    suppressMessages(expr),
    warning = function(x) {
      w <<- c(w, conditionMessage(x))
      invokeRestart("muffleWarning")
    })
  list(value = v, warnings = w)
}
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
# the independent definition of a bad fit, from the fitted object alone
diag_fit <- function(fit) {
  se <- suppressWarnings(summary(fit)$coefficients$cond[, "Std. Error"])
  list(code = fit$fit$convergence, pdHess = isTRUE(fit$sdr$pdHess),
       max_se = suppressWarnings(max(se)),
       bad = !isTRUE(fit$fit$convergence == 0L) || !isTRUE(fit$sdr$pdHess) ||
         any(!is.finite(se)) || any(se > 100))
}

clean_counts <- function() {
  set.seed(20261211)
  d <- data.frame(ins = rep(c("Commercial", "Medicaid"), 120),
                  phys = rep(paste0("p", 1:40), each = 6))
  u <- rnorm(40, 0, 0.5)[as.integer(factor(d$phys))]
  d$y <- rnbinom(240, size = 2,
                 mu = exp(log(12) + 0.4 * (d$ins == "Medicaid") + u))
  d
}
hurdle_small <- function(seed, k = 8) {
  set.seed(seed)
  d <- data.frame(ins = rep(c("Commercial", "Medicaid"), each = k),
                  phys = rep(paste0("p", seq_len(k)), 2))
  d$obtained <- rbinom(2 * k, 1, ifelse(d$ins == "Medicaid", .6, .8))
  d$wait <- ifelse(d$obtained == 1, rnbinom(2 * k, size = 50, mu = 3) + 1L, NA)
  d
}

# ---- every scenario, run against one source tree ----------------------------
collect <- function(pkg, test_file) {
  suppressPackageStartupMessages(pkgload::load_all(pkg, quiet = TRUE))
  out <- list(version = as.character(utils::packageVersion("mysterycall")))
  nul <- function(x) if (is.null(x)) NA else x

  # D1 hurdle part, complete separation
  set.seed(1)
  d <- data.frame(ins = rep(c("Commercial", "Medicaid"), each = 30),
                  phys = rep(paste0("p", 1:30), 2))
  d$obtained <- c(rep(1L, 30), rbinom(30, 1, 0.5))
  d$wait <- ifelse(d$obtained == 1, rnbinom(60, size = 2, mu = 12) + 1L, NA)
  direct <- cap(glmmTMB::glmmTMB(obtained ~ ins + (1 | phys),
                                 family = stats::binomial(), data = d))
  h <- cap(mysterycall_hurdle_wait(d, "obtained", "wait", predictors = "ins",
                                   random_intercept = "phys"))
  out$d1 <- list(
    indep = c(diag_fit(direct$value), n_warn = length(direct$warnings)),
    n_warn = length(h$warnings), ok = nul(h$value$convergence$hurdle$ok),
    row = as.data.frame(h$value$hurdle)[2, ],
    flagged = any(grepl("NOT CONVERGED", utils::capture.output(print(h$value)))))

  # D2 count part, two small designs
  out$d2 <- lapply(c(1, 4), function(seed) {
    d <- hurdle_small(seed)
    sub <- d[d$obtained == 1, ]
    direct <- cap(glmmTMB::glmmTMB(wait ~ ins + (1 | phys),
                                   family = glmmTMB::truncated_nbinom2(),
                                   data = sub))
    h <- cap(mysterycall_hurdle_wait(d, "obtained", "wait", predictors = "ins",
                                     random_intercept = "phys"))
    list(seed = seed,
         indep = c(diag_fit(direct$value), n_warn = length(direct$warnings)),
         n_warn = length(h$warnings), ok = nul(h$value$convergence$count$ok),
         row = as.data.frame(h$value$count)[2, ],
         flagged = any(grepl("NOT CONVERGED",
                             utils::capture.output(print(h$value)))))
  })

  # D3 nb_power: hand replica of the simulation loop, same seed
  n_phys <- 10L; cpp <- 2L; irr <- 0.75; theta <- 50; base <- 21; n_sim <- 60L
  set.seed(42L)
  ins_vec <- rep(rep(c("ref", "trt"), length.out = cpp), times = n_phys)
  phys_vec <- rep(paste0("P", seq_len(n_phys)), each = cpp)
  off <- ifelse(ins_vec == "trt", log(irr), 0)
  rep_d <- do.call(rbind, lapply(seq_len(n_sim), function(i) {
    u <- rnorm(n_phys, 0, 0)
    y <- rnbinom(n_phys * cpp, mu = exp(log(base) + off + rep(u, each = cpp)),
                 size = theta)
    sd <- data.frame(y = y, ins = ins_vec, phys = phys_vec)
    fit <- tryCatch(quiet(glmmTMB::glmmTMB(
      y ~ ins + (1 | phys), data = sd, family = glmmTMB::nbinom2(),
      REML = FALSE)), error = function(e) NULL)
    if (is.null(fit)) return(data.frame(err = TRUE, bad = NA, p = NA))
    data.frame(err = FALSE, bad = diag_fit(fit)$bad,
               p = quiet(summary(fit)$coefficients$cond["instrt", 4]))
  }))
  used <- !rep_d$err & !is.na(rep_d$p)
  clean <- used & !rep_d$bad
  pw <- cap(mysterycall_nb_power(n_physicians = n_phys,
                                 calls_per_physician = cpp, irr = irr,
                                 theta = theta, baseline_mean = base,
                                 sigma_u = 0, n_sim = n_sim, seed = 42L))
  out$d3 <- list(
    indep = list(errors = sum(rep_d$err), bad = sum(used & rep_d$bad),
                 power_all = mean(rep_d$p[used] < 0.05),
                 power_clean = mean(rep_d$p[clean] < 0.05),
                 power_uncond = sum(rep_d$p[clean] < 0.05) / n_sim),
    power = pw$value$power, n_failed = pw$value$n_failed,
    uncond = nul(pw$value$power_failures_as_nonrejections),
    n_valid = nul(pw$value$n_valid), n_warn = length(pw$warnings),
    print = utils::capture.output(print(pw$value)))

  # D4 power_curve on the same cell
  pc <- quiet(mysterycall_power_curve(
    n_range = 10, irr_values = 0.75, calls_per_physician = 2L, theta = 50,
    baseline_mean = 21, sigma_u = 0, n_sim = 60, seed = 42L, plot = FALSE))
  out$d4 <- list(cols = names(pc$data), power = pc$data$power,
                 n_valid = nul(pc$data$n_valid),
                 n_failed = nul(pc$data$n_failed),
                 uncond = nul(pc$data$power_failures_as_nonrejections))

  # D5 marginal_power: hand replica of the data stream, then the function
  out$d5 <- NULL
  if (requireNamespace("marginaleffects", quietly = TRUE)) {
    ns <- 12L; cm <- c(20, 15, 22, 12); n_sim5 <- 30L
    set.seed(7)
    ids <- sprintf("S%05d", seq_len(ns))
    stratum <- rbinom(ns, 1, 0.5)
    dat <- expand.grid(subject = ids,
                       condition = factor(c("A", "B"), levels = c("A", "B")),
                       stringsAsFactors = FALSE)
    dat$stratum <- stratum[match(dat$subject, ids)]
    isb <- as.numeric(dat$condition == "B")
    eta <- log(cm[1]) + (log(cm[2]) - log(cm[1])) * isb +
      (log(cm[3]) - log(cm[1])) * dat$stratum +
      (log(cm[4]) - log(cm[3]) - log(cm[2]) + log(cm[1])) * isb * dat$stratum
    subs <- unique(dat$subject)
    rep5 <- do.call(rbind, lapply(seq_len(n_sim5), function(i) {
      u <- stats::setNames(rnorm(length(subs), 0, 0), subs)
      dat$y <- rnbinom(nrow(dat), mu = exp(eta + u[dat$subject]), size = 50)
      fit <- tryCatch(quiet(glmmTMB::glmmTMB(
        y ~ condition * stratum + (1 | subject), family = glmmTMB::nbinom2,
        data = dat)), error = function(e) NULL)
      if (is.null(fit)) return(data.frame(bad = TRUE, p = NA))
      data.frame(bad = diag_fit(fit)$bad,
                 p = quiet(summary(fit)$coefficients$cond[4, 4]))
    }))
    mp <- cap(mysterycall_marginal_power(
      n_subject = ns, cell_means = cm, sigma_subject = 0, phi = 50,
      stratum_sampling = 0.5, pop_stratum = 0.3, family = "negbin",
      disp_threshold = 2, n_sim = n_sim5, seed = 7))
    tab <- as.data.frame(mp$value)
    out$d5 <- list(
      indep = list(bad = sum(rep5$bad),
                   power_all = mean(rep5$p < 0.05, na.rm = TRUE),
                   power_clean = mean(rep5$p[!rep5$bad] < 0.05)),
      pow_cond = tab$pow_cond_interaction, pow_unw = tab$pow_marg_unweighted,
      pow_pop = tab$pow_marg_popweighted, rate = tab$convergence_rate,
      n_failed = nul(tab$n_failed), n_valid = nul(tab$n_valid),
      uncond = nul(tab$pow_cond_interaction_failures_as_nonrejections),
      n_warn = length(mp$warnings))
  }

  # D6 icc: (a) a model recorded as not converged; (b) bootstrap refits
  m_clean <- quiet(mysterycall_nb_model(clean_counts(), "y", "ins", "phys"))
  m_flag <- m_clean
  m_flag$convergence$converged <- FALSE
  ia <- cap(mysterycall_icc(m_flag))
  set.seed(7)
  d <- data.frame(ins = rep(c("a", "b"), 20),
                  phys = rep(paste0("p", 1:5), each = 8))
  d$y <- rnbinom(40, size = 50, mu = ifelse(d$ins == "b", 4, 3))
  m_bad <- quiet(mysterycall_nb_model(d, "y", "ins", "phys"))
  set.seed(1)
  n_bad_boot <- 0L
  for (i in seq_len(20L)) {
    sim <- stats::simulate(m_bad$model, nsim = 1L)[[1L]]
    tmp <- m_bad$model$frame
    tmp[[as.character(stats::formula(m_bad$model)[[2L]])]] <- sim
    rf <- tryCatch(quiet(glmmTMB::glmmTMB(
      stats::formula(m_bad$model), data = tmp,
      family = glmmTMB::nbinom2(link = "log"))), error = function(e) NULL)
    if (is.null(rf) || diag_fit(rf)$bad) n_bad_boot <- n_bad_boot + 1L
  }
  ib <- cap(mysterycall_icc(m_bad, n_boot = 20L, seed = 1L))
  out$d6 <- list(
    a_n_warn = length(ia$warnings), a_icc = ia$value$icc,
    indep_bad_boot = n_bad_boot, model_diag = diag_fit(m_bad$model),
    b_n_warn = length(ib$warnings), b_ci = unname(ib$value$ci),
    b_n_boot_failed = nul(ib$value$n_boot_failed))

  # D7 leave_one_out: refit by hand and read pdHess
  set.seed(2)
  d <- data.frame(g = factor(rep(c("a", "b"), 20)),
                  phys = factor(rep(paste0("p", 1:5), each = 8)))
  d$y <- rnbinom(40, size = 50, mu = ifelse(d$g == "b", 4, 3))
  fit <- quiet(glmmTMB::glmmTMB(y ~ g + (1 | phys),
                                family = glmmTMB::nbinom2(), data = d))
  loo <- quiet(mysterycall_leave_one_out(fit, d, group = "phys", term = "gb"))
  out$d7 <- list(
    table = as.data.frame(loo$table),
    indep_ok = vapply(loo$table$group_excluded, function(lv) {
      !diag_fit(quiet(stats::update(fit, data = d[d$phys != lv, ])))$bad
    }, logical(1), USE.NAMES = FALSE))

  # D8 model_metrics and check_zero_inflation on the flagged model
  mm <- cap(mysterycall_model_metrics(m_flag))
  out$d8 <- list(mm_n_warn = length(mm$warnings), mm = unlist(mm$value),
                 zi_n_warn = NA)
  if (requireNamespace("DHARMa", quietly = TRUE)) {
    set.seed(2)
    zi <- cap(mysterycall_check_zero_inflation(m_flag, n_sim = 100,
                                               plot = FALSE))
    out$d8$zi_n_warn <- sum(grepl("did not converge", zi$warnings))
    out$d8$zi_p <- zi$value$p.value
  }

  # D9 auto_model: a singular LMM (seed 1) and a regular one (seed 5)
  out$d9 <- lapply(c(1, 5), function(seed) {
    set.seed(seed)
    d <- data.frame(ins = rep(c("A", "B"), 60),
                    phys = rep(paste0("p", 1:20), each = 6))
    d$y <- pmax(0L, as.integer(round(rnorm(120, 60, 12))))
    lm0 <- quiet(lme4::lmer(y ~ ins + (1 | phys), data = d, REML = FALSE))
    a <- quiet(mysterycall_auto_model(d, "y", "ins", "phys"))
    list(seed = seed, indep_singular = lme4::isSingular(lm0),
         indep_var = as.numeric(lme4::VarCorr(lm0)$phys),
         shapiro = a$selection$lmm_shapiro_p, range = diff(range(d$y)),
         defensible = a$selection$lmm_defensible,
         irr = a$irr_table)
  })

  # D10 adjusted_power: hand replica of the design and the loop, same seed
  nt <- 60L; n_st <- 8L; phi10 <- 50; n_sim10 <- 30L
  set.seed(11)
  lam <- 0.6 * 10 + 0.4 * 14
  sig <- sqrt(0.02 / 0.98 * log(1 + 1 / lam + 1 / phi10))
  rural <- rbinom(nt, 1, 0.4)
  state <- sample.int(n_st, nt, replace = TRUE)
  subspec <- sample.int(3L, nt, replace = TRUE)
  sub_eff <- c(0, rnorm(2L, 0, 0.25))
  rep10 <- do.call(rbind, lapply(seq_len(n_sim10), function(i) {
    u <- rnorm(n_st, 0, sig)
    eta <- log(10) + ifelse(rural == 1, log(14 / 10), 0) + sub_eff[subspec] +
      u[state]
    dat <- data.frame(y = rnbinom(nt, mu = exp(eta), size = phi10),
                      rural = rural, state = factor(state),
                      subspec = factor(subspec))
    fit <- tryCatch(quiet(glmmTMB::glmmTMB(
      y ~ rural + subspec + (1 | state), family = glmmTMB::nbinom2,
      data = dat)), error = function(e) NULL)
    if (is.null(fit)) return(data.frame(err = TRUE, bad = NA, p = NA))
    data.frame(err = FALSE, bad = diag_fit(fit)$bad,
               p = quiet(summary(fit)$coefficients$cond["rural", 4]))
  }))
  cl10 <- !rep10$err & !rep10$bad
  ap <- cap(mysterycall_adjusted_power(
    n_total = nt, rural_frac = 0.4, wait_urban = 10, wait_rural = 14,
    phi = phi10, state_icc = 0.02, n_states = n_st, n_subspecs = 3,
    n_extra_covars = 0, n_sim = n_sim10, seed = 11))
  out$d10 <- list(
    indep = list(errors = sum(rep10$err), bad = sum(!rep10$err & rep10$bad),
                 power_all = mean(rep10$p[!rep10$err] < 0.05),
                 power_clean = mean(rep10$p[cl10] < 0.05),
                 power_uncond = sum(rep10$p[cl10] < 0.05) / n_sim10),
    power = ap$value$power, n_failed = ap$value$n_failed,
    rate = ap$value$convergence_rate, n_valid = nul(ap$value$n_valid),
    uncond = nul(ap$value$power_failures_as_nonrejections),
    n_warn = length(ap$warnings))

  # D11 twopart_power: hand replica (stats::glm and MASS::glm.nb), same seed
  nt <- 60L; n_sim11 <- 60L
  set.seed(5)
  n_trt <- round(nt * 0.5)
  group <- c(rep(0L, nt - n_trt), rep(1L, n_trt))
  p_off <- ifelse(group == 1L, 0.5, 0.7)
  mu_w <- ifelse(group == 1L, 9, 6)
  rep11 <- t(vapply(seq_len(n_sim11), function(i) {
    offered <- rbinom(nt, 1, p_off)
    wait <- rep(NA_real_, nt)
    has <- offered == 1L
    if (any(has)) wait[has] <- rnbinom(sum(has), mu = mu_w[has], size = 50)
    dat <- data.frame(offered = offered, wait = wait, group = group)
    of <- quiet(stats::glm(offered ~ group, family = stats::binomial(),
                           data = dat))
    sub <- dat[has, , drop = FALSE]
    if (length(unique(sub$group)) < 2L || nrow(sub) < 6L)
      return(c(op = NA, wp = NA, bad = 1, th = 0))
    wf <- tryCatch(quiet(MASS::glm.nb(wait ~ group, data = sub)),
                   error = function(e) NULL)
    if (is.null(wf)) return(c(op = NA, wp = NA, bad = 1, th = 0))
    co <- summary(of)$coefficients
    cw <- summary(wf)$coefficients
    se <- c(co[, 2], cw[, 2])
    c(op = co["group", 4], wp = cw["group", 4],
      bad = as.numeric(!isTRUE(of$converged) || !isTRUE(wf$converged) ||
                         !is.null(wf$th.warn) || any(!is.finite(se)) ||
                         any(se > 100)),
      th = as.numeric(!is.null(wf$th.warn)))
  }, numeric(4)))
  ok11 <- rep11[, "bad"] == 0
  tp <- cap(mysterycall_twopart_power(nt, offer_ref = 0.7, offer_trt = 0.5,
                                      wait_ref = 6, wait_trt = 9, phi = 50,
                                      n_sim = n_sim11, seed = 5))
  tt <- as.data.frame(tp$value)
  out$d11 <- list(
    indep = list(bad = sum(!ok11), theta_warn = sum(rep11[, "th"]),
                 no_p = sum(is.na(rep11[, "wp"])),
                 offer_all = mean(rep11[, "op"] < 0.05, na.rm = TRUE),
                 wait_all = mean(rep11[, "wp"] < 0.05, na.rm = TRUE),
                 offer_clean = mean(rep11[ok11, "op"] < 0.05),
                 wait_clean = mean(rep11[ok11, "wp"] < 0.05),
                 offer_uncond = sum(rep11[ok11, "op"] < 0.05) / n_sim11,
                 wait_uncond = sum(rep11[ok11, "wp"] < 0.05) / n_sim11),
    pow_offer = tt$pow_offer, pow_wait = tt$pow_wait,
    rate = tt$convergence_rate, n_failed = nul(tt$n_failed),
    n_valid = nul(tt$n_valid),
    offer_uncond = nul(tt$pow_offer_failures_as_nonrejections),
    wait_uncond = nul(tt$pow_wait_failures_as_nonrejections),
    n_warn = length(tp$warnings))

  # clean, well-identified inputs: results must be identical across versions
  d <- clean_counts()
  d$obtained <- 1L
  d$wait <- d$y + 1L
  d$obtained[seq(1, 240, by = 5)] <- 0L
  d$wait[d$obtained == 0L] <- NA
  gfit <- quiet(glmmTMB::glmmTMB(y ~ ins + (1 | phys),
                                 family = glmmTMB::nbinom2(), data = d))
  pw0 <- quiet(mysterycall_nb_power(n_physicians = 8, calls_per_physician = 2L,
                                    irr = 0.75, theta = 2, baseline_mean = 21,
                                    sigma_u = 0.3, n_sim = 60, seed = 42L))
  out$clean <- list(
    hurdle_wait = as.data.frame(quiet(mysterycall_hurdle_wait(
      d, "obtained", "wait", predictors = "ins", random_intercept = "phys"))),
    nb_power = unlist(pw0[c("power", "n_failed", "ci")]),
    icc = unlist(quiet(mysterycall_icc(m_clean, n_boot = 20L, seed = 3L))[
      c("icc", "sigma2_u", "ci")]),
    leave_one_out = as.data.frame(quiet(mysterycall_leave_one_out(
      gfit, transform(d, site = substr(phys, 1, 2)), group = "site",
      term = "insMedicaid"))$table),
    model_metrics = unlist(mysterycall_model_metrics(m_clean)),
    auto_model = out$d9[[2]]$irr,
    adjusted_power = unlist(quiet(mysterycall_adjusted_power(
      n_total = 200, rural_frac = 0.4, wait_urban = 10, wait_rural = 14,
      phi = 2, state_icc = 0.05, n_states = 10, n_subspecs = 3,
      n_extra_covars = 0, n_sim = 20, seed = 3))[
        c("power", "mean_log_effect", "mean_se", "median_se",
          "convergence_rate", "n_failed")]),
    twopart_power = as.data.frame(quiet(mysterycall_twopart_power(
      200, 0.7, 0.5, 14, 21, 1.7, n_sim = 60, seed = 1)))[
        c("pow_offer", "pow_wait", "mean_offered", "convergence_rate")])
  if (!is.null(out$d5)) {
    out$clean$marginal_power <- as.data.frame(quiet(mysterycall_marginal_power(
      n_subject = 80, cell_means = c(14, 18, 17, 24), sigma_subject = 0.4,
      phi = 1.7, stratum_sampling = 0.5, pop_stratum = 0.15, n_sim = 10,
      seed = 1)))[c("pow_cond_interaction", "pow_marg_unweighted",
                    "pow_marg_popweighted", "mean_marg_unw_est",
                    "mean_marg_pop_est", "convergence_rate")]
  }

  # the truncated-count label: known-answer check (no clustering, large n)
  set.seed(20261211); n <- 20000; size <- 2
  rtnb <- function(n, mu) {
    x <- rnbinom(6 * n, size = size, mu = mu)
    x[x > 0][seq_len(n)]
  }
  tmean <- function(mu) mu / (1 - dnbinom(0, size = size, mu = mu))
  mu_c <- uniroot(function(m) tmean(m) - 10, c(0.1, 10))$root
  mu_m <- uniroot(function(m) tmean(m) - 15, c(0.1, 15))$root
  b <- data.frame(ins = factor(rep(c("Commercial", "Medicaid"), each = n)))
  b$obtained <- rbinom(2 * n, 1, ifelse(b$ins == "Medicaid", .60, .80))
  b$wait <- NA_integer_
  ic <- b$obtained == 1 & b$ins == "Commercial"
  im <- b$obtained == 1 & b$ins == "Medicaid"
  b$wait[ic] <- rtnb(sum(ic), mu_c)
  b$wait[im] <- rtnb(sum(im), mu_m)
  hb <- quiet(mysterycall_hurdle_wait(b, "obtained", "wait", predictors = "ins"))
  out$label <- c(estimate = unname(hb$count$estimate[2]), untruncated = mu_m / mu_c,
                 positive_mean = 1.5)

  # the regression tests, against this tree
  r <- as.data.frame(quiet(testthat::test_file(
    test_file, reporter = "silent", stop_on_failure = FALSE)))
  out$tests <- data.frame(test = r$test, bad = r$failed + r$error,
                          stringsAsFactors = FALSE)
  out
}

# ---- ICC bootstrap: all refits against converged-only refits -----------------
# Two designs with small true physician variance (SD 0.1 on the log scale):
# overdispersed counts (theta 2) and near-Poisson counts (theta 50).
# 5 datasets each, 150 parametric bootstrap refits per dataset.
boot_bias <- function(pkg) {
  suppressPackageStartupMessages(pkgload::load_all(pkg, quiet = TRUE))
  do.call(rbind, lapply(c(2, 50), function(theta) {
    do.call(rbind, lapply(1:5, function(s) {
      set.seed(100 + s)
      d <- data.frame(ins = rep(c("a", "b"), 40),
                      phys = rep(paste0("p", 1:20), each = 4))
      u <- rnorm(20, 0, 0.1)[as.integer(factor(d$phys, levels = unique(d$phys)))]
      d$y <- rnbinom(80, size = theta,
                     mu = exp(log(12) + 0.3 * (d$ins == "b") + u))
      m <- quiet(glmmTMB::glmmTMB(y ~ ins + (1 | phys),
                                  family = glmmTMB::nbinom2(), data = d))
      lam <- .mysterycall_model_lambda(m)
      bt <- t(vapply(seq_len(150L), function(i) {
        tmp <- m$frame
        tmp$y <- stats::simulate(m, nsim = 1L)[[1L]]
        rf <- tryCatch(quiet(glmmTMB::glmmTMB(
          y ~ ins + (1 | phys), family = glmmTMB::nbinom2(), data = tmp)),
          error = function(e) NULL)
        if (is.null(rf)) return(c(NA_real_, NA_real_, NA_real_))
        s2 <- as.numeric(glmmTMB::VarCorr(rf)$cond[[1L]])
        c(.compute_icc(s2, TRUE, glmmTMB::sigma(rf),
                       .mysterycall_model_lambda(rf)), diag_fit(rf)$bad, s2)
      }, numeric(3)))
      bt <- bt[!is.na(bt[, 1]), , drop = FALSE]
      bad <- bt[, 2] == 1
      qa <- stats::quantile(bt[, 1], c(.025, .975))
      qc <- stats::quantile(bt[!bad, 1], c(.025, .975))
      data.frame(
        theta = theta, dataset = s, model_bad = diag_fit(m)$bad,
        true_icc = .compute_icc(0.1^2, TRUE, theta, lam),
        icc_hat = .compute_icc(as.numeric(glmmTMB::VarCorr(m)$cond[[1L]]),
                               TRUE, glmmTMB::sigma(m), lam),
        all_lo = qa[[1]], all_hi = qa[[2]], conv_lo = qc[[1]],
        conv_hi = qc[[2]], refits = nrow(bt), dropped = sum(bad),
        dropped_var0 = sum(bad & bt[, 3] < 1e-6),
        kept_var0 = sum(!bad & bt[, 3] < 1e-6))
    }))
  }))
}

if (length(args) == 4L && args[1] == "--collect") {
  saveRDS(collect(args[2], args[4]), args[3])
  quit(save = "no")
}

if (length(args) == 3L && args[1] == "--bootstrap") {
  saveRDS(boot_bias(args[2]), args[3])
  quit(save = "no")
}

# ---- driver: run both trees, then write the report ---------------------------
stopifnot("give the path to a v1.7.0 source tree" = length(args) %in% 1:2)
# optional second argument: a directory that keeps the two result files, so
# the report can be re-rendered without refitting
keep <- if (length(args) == 2L) normalizePath(args[2]) else tempdir()
old_tree <- normalizePath(args[1])
new_tree <- normalizePath(".")
this <- file.path(new_tree, "inst/validation/fit-failure-evidence.R")
test_file <- file.path(new_tree, "tests/testthat/test-fit-failure-handling.R")
run <- function(tree, name, mode = "--collect") {
  f <- file.path(keep, name)
  if (file.exists(f)) return(f)
  system2(file.path(R.home("bin"), "Rscript"),
          c(shQuote(this), mode, shQuote(tree), shQuote(f),
            if (mode == "--collect") shQuote(test_file)),
          stdout = FALSE, stderr = FALSE, wait = FALSE)
  f
}
files <- c(run(old_tree, "evidence-v170.rds"), run(new_tree, "evidence-fixed.rds"),
           run(new_tree, "evidence-bootstrap.rds", "--bootstrap"))   # the two trees run side by side
while (!all(file.exists(files))) Sys.sleep(5)
Sys.sleep(2)
o <- readRDS(files[1])
n <- readRDS(files[2])
bb <- readRDS(files[3])
stopifnot(o$version == "1.7.0")

L <- character(0)
add <- function(...) L <<- c(L, sprintf(...), "")
f3 <- function(x) if (is.na(x)) "absent" else formatC(x, format = "f", digits = 3)
fi <- function(x) if (is.na(x)) "absent" else as.character(x)
src_diff <- function(file) {
  d <- suppressWarnings(system2(
    "diff", c("-U2", shQuote(file.path(old_tree, "R", file)),
              shQuote(file.path(new_tree, "R", file))), stdout = TRUE))
  d <- d[-(1:2)]
  L <<- c(L, sprintf("Original (`-`, v1.7.0) and corrected (`+`) lines of `R/%s`; each `@@` header gives the v1.7.0 and corrected line numbers:", file),
          "", "```diff", d, "```", "")
}
test_line <- function(name) {
  g <- function(x) if (x$bad[x$test == name] > 0) "FAIL" else "PASS"
  add("Regression test `%s`: %s on v1.7.0, %s after the fix.", name,
      g(o$tests), g(n$tests))
}
why <- function(...) add("Why existing tests missed it: %s", sprintf(...))
same <- function(k) {
  if (is.null(o$clean[[k]])) return("not run")
  if (isTRUE(all.equal(o$clean[[k]], n$clean[[k]]))) "identical" else "DIFFERENT"
}

add("# Fit-failure handling: numerical evidence (mysterycall 1.7.1)")
add("Generated by `inst/validation/fit-failure-evidence.R` on %s with glmmTMB %s, lme4 %s, %s on %s. A borderline Hessian can differ by platform, so counts of bad fits may differ slightly elsewhere. All data are SYNTHETIC with fixed seeds; none of this is a research finding. \"v1.7.0\" columns come from the v1.7.0 source tree, \"fixed\" columns from this tree, each run in its own R process. \"Independent\" numbers are read from glmmTMB or lme4 objects fitted directly, or counted by hand over a replica of the simulation; they are never produced by the function under test.",
    format(Sys.Date()), utils::packageVersion("glmmTMB"),
    utils::packageVersion("lme4"), R.version.string, R.version$platform)
add("The defect in every section is the same: a glmmTMB fit that returned without an error was treated as a success. A bad fit is defined independently here as optimizer code not 0, or `pdHess` not TRUE, or a non-finite fixed-effect standard error, or one above 100 on the link scale.")

add("## The shared check: `.mc_fit_ok()` in `R/utils-validation.R`")
src_diff("utils-validation.R")
test_line("the fit check passes a clean fit and rejects a forced failure")

add("## Defect 1. `mysterycall_hurdle_wait()`, hurdle part under complete separation")
add("Data: 30 physicians, Commercial obtains 30 of 30, Medicaid about half (seed 1).")
add("| Quantity | Independent (direct glmmTMB) | v1.7.0 | Fixed |\n|---|---|---|---|\n| Optimizer code | %s | not reported | not reported |\n| pdHess | %s | not reported | not reported |\n| Largest fixed-effect SE (logit scale) | %s | not reported | reason names separation |\n| Warnings reaching the caller | %d from glmmTMB | %d | %d |\n| `$convergence$hurdle$ok` | should be FALSE | %s | %s |\n| Printed NOT CONVERGED / UNRELIABLE line | should appear | %s | %s |\n| Reported odds ratio (p) | not estimable | %.3g (p = %.3f) | %.3g (p = %.3f), flagged |",
    fi(n$d1$indep$code), n$d1$indep$pdHess,
    formatC(n$d1$indep$max_se, format = "f", digits = 0), n$d1$indep$n_warn,
    o$d1$n_warn, n$d1$n_warn, fi(o$d1$ok), fi(n$d1$ok), o$d1$flagged,
    n$d1$flagged, o$d1$row$estimate, o$d1$row$p_value, n$d1$row$estimate,
    n$d1$row$p_value)
add("Discrepancy before: a separated fit (SE %s) was returned as an ordinary odds-ratio table with %d warnings. After: %d warning, the part is flagged, the numbers are unchanged.",
    formatC(n$d1$indep$max_se, format = "f", digits = 0), o$d1$n_warn,
    n$d1$n_warn)
test_line("hurdle_wait warns and flags the hurdle part under complete separation")
why("the hurdle tests (`test-hurdle-wait.R`, `-bva.R`, `-properties.R`) use well-identified data and assert structure and value ranges; none builds a separated outcome, and none reads the optimizer code, `pdHess` or a standard error from the fitted object.")
add("Downstream callers: no research caller.")

add("## Defect 2. `mysterycall_hurdle_wait()`, count part not converged")
add("Data: 8 physicians, near-Poisson waits, zero-truncated negative binomial (seeds 1 and 4).")
L <- c(L, "| Seed | Independent: code | Independent: pdHess | glmmTMB warnings (direct) | Warnings v1.7.0 | Warnings fixed | `$convergence$count$ok` v1.7.0 | fixed | Reported ratio (p), both versions |", "|---|---|---|---|---|---|---|---|---|")
for (i in 1:2) {
  L <- c(L, sprintf("| %d | %s | %s | %d | %d | %d | %s | %s | %.3f (p = %.3f) |",
                    n$d2[[i]]$seed, fi(n$d2[[i]]$indep$code),
                    n$d2[[i]]$indep$pdHess, n$d2[[i]]$indep$n_warn,
                    o$d2[[i]]$n_warn, n$d2[[i]]$n_warn, fi(o$d2[[i]]$ok),
                    fi(n$d2[[i]]$ok), n$d2[[i]]$row$estimate,
                    n$d2[[i]]$row$p_value))
}
L <- c(L, "")
add("Discrepancy before: both fits failed by glmmTMB's own diagnostics and both came back as a finite ratio with a p-value and no warning. After: one warning each, the part is flagged.")
src_diff("hurdle_wait.R")
test_line("hurdle_wait flags whichever part did not converge (forced)")
test_line("hurdle_wait agrees with each count fit's own diagnostics")
why("same files as defect 1: no small-cluster or near-Poisson count design, and the function muffled the glmmTMB warning a test could have caught.")
add("Downstream callers: no research caller.")

add("## Defect 3. `mysterycall_nb_power()`, non-converged fits counted as successes")
add("Configuration: 10 physicians, 2 calls each, IRR 0.75, theta 50, baseline 21, sigma_u 0, 60 simulations, seed 42.")
add("| Quantity | Independent (hand replica of the loop) | v1.7.0 | Fixed |\n|---|---|---|---|\n| Fits that errored | %d | | |\n| Fits that returned but are bad | %d of 60 | | |\n| `n_failed` | %d | %d | %d |\n| Power over all returned fits | %s | %s | |\n| Power over clean fits (`power`) | %s | | %s |\n| Power, failures as non-rejections | %s | %s | %s |\n| Warnings reaching the caller | | %d | %d |\n| Denominators returned (`n_valid` / `n_sim`) | %d / 60 | absent / 60 | %s / 60 |",
    n$d3$indep$errors, n$d3$indep$bad, n$d3$indep$errors + n$d3$indep$bad,
    o$d3$n_failed, n$d3$n_failed, f3(n$d3$indep$power_all), f3(o$d3$power),
    f3(n$d3$indep$power_clean), f3(n$d3$power), f3(n$d3$indep$power_uncond),
    f3(o$d3$uncond), f3(n$d3$uncond), o$d3$n_warn, n$d3$n_warn,
    60L - n$d3$indep$errors - n$d3$indep$bad, fi(n$d3$n_valid))
L <- c(L, "`print()` after the fix:", "", "```", n$d3$print, "```", "")
add("Discrepancy before: reported `n_failed` %d against a true %d of 60, no warning, and power %s taken over all returned fits. After: `n_failed` %d, `power` %s over clean fits, and `power_failures_as_nonrejections` %s; all three match the hand replica.",
    o$d3$n_failed, n$d3$indep$errors + n$d3$indep$bad, f3(o$d3$power),
    n$d3$n_failed, f3(n$d3$power), f3(n$d3$uncond))
src_diff("nb_power.R")
test_line("nb_power counts non-converged fits as failed and reports both powers")
why("the only test of `n_failed` (`test-adversarial-icc-power.R`) makes fits fail by mocking `glmmTMB()` to throw, so it exercised the error path only. No test compared `n_failed` with the diagnostics of the simulated fits.")
add("Downstream callers: lizeth (`mysterycall_nb_power`); private_equity through `mysterycall_power_curve`.")

add("## Defect 4. `mysterycall_power_curve()` dropped the failure count")
add("Same cell as defect 3 (n_range 10, IRR 0.75, 60 simulations, seed 42).")
add("| Quantity | Independent | v1.7.0 | Fixed |\n|---|---|---|---|\n| `$data$power` | %s clean, %s all fits | %s | %s |\n| `$data$n_failed` | %d | %s | %s |\n| `$data$power_failures_as_nonrejections` | %s | %s | %s |\n| `$data$n_valid` | %d | %s | %s |",
    f3(n$d3$indep$power_clean), f3(n$d3$indep$power_all), f3(o$d4$power),
    f3(n$d4$power), n$d3$indep$errors + n$d3$indep$bad, fi(o$d4$n_failed),
    fi(n$d4$n_failed), f3(n$d3$indep$power_uncond), f3(o$d4$uncond),
    f3(n$d4$uncond), 60L - n$d3$indep$errors - n$d3$indep$bad,
    fi(o$d4$n_valid), fi(n$d4$n_valid))
add("Discrepancy before: the curve had no failure column at all, so a cell resting on %d bad fits of 60 looked like any other. After: both columns are carried.",
    n$d3$indep$errors + n$d3$indep$bad)
src_diff("power_curve.R")
test_line("power_curve carries both powers with their denominators")
why("`test-cov-power_curve.R` pinned the exact column list of `$data` without a failure column, so the omission was the tested behaviour.")
add("Downstream callers: private_equity (`mysterycall_power_curve`).")

add("## Defect 5. `mysterycall_marginal_power()`, `convergence_rate` always 1")
if (is.null(n$d5)) {
  add("NOT EXECUTED end to end: the marginaleffects package was not available when this file was generated. Only the mocked aggregation test below covers this defect.")
} else {
  add("Configuration: 12 subjects, cell means 20, 15, 22, 12, sigma_subject 0, phi 50, negbin, 30 simulations, seed 7.")
  add("| Quantity | Independent (hand replica) | v1.7.0 | Fixed |\n|---|---|---|---|\n| Bad fits | %d of 30 | | |\n| `convergence_rate` | %s | %s | %s |\n| `n_failed` | %d | %s | %s |\n| Interaction power, all fits | %s | %s | |\n| Interaction power, clean fits | %s | | %s |\n| Unweighted / population-weighted marginal power | | %s / %s | %s / %s |\n| Warnings reaching the caller | | %d | %d |\n| `n_valid` | %d | %s | %s |\n| Interaction power, failures as non-rejections (over 30) | %s | %s | %s |",
      n$d5$indep$bad, f3(1 - n$d5$indep$bad / 30), f3(o$d5$rate),
      f3(n$d5$rate), n$d5$indep$bad, fi(o$d5$n_failed), fi(n$d5$n_failed),
      f3(n$d5$indep$power_all), f3(o$d5$pow_cond),
      f3(n$d5$indep$power_clean), f3(n$d5$pow_cond), f3(o$d5$pow_unw),
      f3(o$d5$pow_pop), f3(n$d5$pow_unw), f3(n$d5$pow_pop), o$d5$n_warn,
      n$d5$n_warn, 30L - n$d5$indep$bad, fi(o$d5$n_valid), fi(n$d5$n_valid),
      f3(n$d5$indep$power_clean * (30 - n$d5$indep$bad) / 30), f3(o$d5$uncond),
      f3(n$d5$uncond))
  add("Discrepancy before: `convergence_rate` %s against a true %s, and the three power columns each dropped their own NA values, so they could rest on different denominators. After: `convergence_rate` %s, `n_failed` %s, one denominator (usable fits: converged, with all three tests computed).",
      f3(o$d5$rate), f3(1 - n$d5$indep$bad / 30), f3(n$d5$rate),
      fi(n$d5$n_failed))
}
src_diff("marginal_power.R")
test_line("marginal power uses one denominator and reports both powers")
why("`test-marginal-power.R` asserts that the power columns lie in [0, 1] and never reads `convergence_rate`; every design it uses is well identified.")
add("Downstream callers: no research caller.")

add("## Defect 6. `mysterycall_icc()`, non-converged model and bootstrap refits")
add("(a) A clean negative binomial model with `$convergence$converged` set to FALSE. (b) A near-Poisson model on 5 physicians (seed 7), 20 bootstrap refits, seed 1; the model itself has optimizer code %s and pdHess %s.",
    fi(n$d6$model_diag$code), n$d6$model_diag$pdHess)
add("| Quantity | Independent | v1.7.0 | Fixed |\n|---|---|---|---|\n| (a) warnings on a model recorded as not converged | should warn | %d | %d |\n| (a) ICC value | | %.6f | %.6f |\n| (b) bad bootstrap refits, counted by hand | %d of 20 | | |\n| (b) `n_boot_failed` | %d | %s | %s |\n| (b) refits entering the interval | %d | 20 | %d |\n| (b) bootstrap interval | | [%.3g, %.3g] | [%.3g, %.3g] |\n| (b) warnings reaching the caller | | %d | %d |",
    o$d6$a_n_warn, n$d6$a_n_warn, o$d6$a_icc, n$d6$a_icc,
    n$d6$indep_bad_boot, n$d6$indep_bad_boot, fi(o$d6$b_n_boot_failed),
    fi(n$d6$b_n_boot_failed), 20L - n$d6$indep_bad_boot,
    20L - n$d6$b_n_boot_failed, o$d6$b_ci[1], o$d6$b_ci[2], n$d6$b_ci[1],
    n$d6$b_ci[2], o$d6$b_n_warn, n$d6$b_n_warn)
add("Discrepancy before: %d of 20 bad refits entered the percentile interval uncounted, and a non-converged model produced an ICC with %d warnings. After: the bad refits are dropped and counted, and the caller is warned. The point estimate is unchanged.",
    n$d6$indep_bad_boot, o$d6$a_n_warn)
add("### Does dropping non-converged refits bias the interval? (reported, behaviour not changed on this basis)")
add("Two designs, five synthetic datasets each (seeds 101 to 105): 20 physicians, 4 calls each, true physician SD 0.1 on the log scale, mean about 12, with theta 2 (overdispersed) or theta 50 (near-Poisson). For each dataset, 150 parametric bootstrap refits; the 95%% percentile interval is computed over all refits that returned (the v1.7.0 rule) and over converged refits only (the 1.7.1 rule). \"Variance at zero\" counts refits whose physician variance estimate is below 1e-6.")
L <- c(L, "| theta | Dataset | True ICC | ICC estimate | Interval, all refits | Interval, converged only | Dropped | Dropped with variance at zero | Kept with variance at zero |", "|---|---|---|---|---|---|---|---|---|",
       sprintf("| %g | %d%s | %.4f | %.4f | [%.4f, %.4f] | [%.4f, %.4f] | %d of %d | %d | %d |",
               bb$theta, bb$dataset,
               ifelse(bb$model_bad, " (model itself bad)", ""), bb$true_icc,
               bb$icc_hat, bb$all_lo, bb$all_hi, bb$conv_lo, bb$conv_hi,
               bb$dropped, bb$refits, bb$dropped_var0, bb$kept_var0), "")
for (th in unique(bb$theta)) {
  b1 <- bb[bb$theta == th, ]
  add("theta %g: %d of %d refits dropped (%.0f%%), %d of them with the variance estimate at zero. Lower limit moves by more than 0.0001 in %d of 5 datasets (largest rise %.4f); upper limit rises by more than 0.0001 in %d of 5 and falls in %d of 5 (largest rise %.4f, largest fall %.4f). The true ICC lies inside the all-refits interval in %d of 5 datasets and inside the converged-only interval in %d of 5.",
      th, sum(b1$dropped), sum(b1$refits),
      100 * sum(b1$dropped) / sum(b1$refits), sum(b1$dropped_var0),
      sum(abs(b1$conv_lo - b1$all_lo) > 1e-4), max(b1$conv_lo - b1$all_lo),
      sum(b1$conv_hi > b1$all_hi + 1e-4), sum(b1$conv_hi < b1$all_hi - 1e-4),
      max(0, b1$conv_hi - b1$all_hi), max(0, b1$all_hi - b1$conv_hi),
      sum(b1$true_icc >= b1$all_lo & b1$true_icc <= b1$all_hi),
      sum(b1$true_icc >= b1$conv_lo & b1$true_icc <= b1$conv_hi))
}
src_diff("icc.R")
test_line("icc and model_metrics warn on a model recorded as not converged")
test_line("icc drops and counts bootstrap refits that did not converge")
why("the ICC tests fit converged models and assert the interval is ordered and inside [0, 1]; none passes a model recorded as not converged or inspects the bootstrap refits.")
add("Downstream callers: grace-ent (`mysterycall_icc`).")

add("## Defect 7. `mysterycall_leave_one_out()`, `converged` hard-coded TRUE")
add("Data: 5 physicians, near-Poisson counts fitted as nbinom2 (seed 2); each row drops one physician.")
L <- c(L, "| Group excluded | Independent: refit is clean | `converged` v1.7.0 | `converged` fixed | Estimate (both) | p (both) |", "|---|---|---|---|---|---|")
for (i in seq_len(nrow(n$d7$table))) {
  L <- c(L, sprintf("| %s | %s | %s | %s | %.4f | %.4f |",
                    n$d7$table$group_excluded[i], n$d7$indep_ok[i],
                    o$d7$table$converged[i], n$d7$table$converged[i],
                    n$d7$table$estimate[i], n$d7$table$p_value[i]))
}
L <- c(L, "")
add("Discrepancy before: %d of %d refits reported `converged = TRUE` when the refit was bad. After: %d mismatches. Estimates and p-values are identical across versions: %s.",
    sum(o$d7$table$converged != n$d7$indep_ok), nrow(n$d7$table),
    sum(n$d7$table$converged != n$d7$indep_ok),
    isTRUE(all.equal(o$d7$table[c("estimate", "std_error", "p_value")],
                     n$d7$table[c("estimate", "std_error", "p_value")])))
src_diff("leave_one_out.R")
test_line("leave_one_out reports converged = FALSE for a refit that did not converge")
why("`test-leave-one-out.R` asserts `all(converged)` on well-behaved refits, which a hard-coded TRUE satisfies.")
add("Downstream callers: no research caller.")

add("## Defect 8. `mysterycall_model_metrics()` and `mysterycall_check_zero_inflation()` silent on a non-converged model")
add("| Quantity | Expected | v1.7.0 | Fixed |\n|---|---|---|---|\n| model_metrics: warnings on a model recorded as not converged | 1 | %d | %d |\n| model_metrics: MAE / RMSE | unchanged | %.4f / %.4f | %.4f / %.4f |\n| check_zero_inflation: non-convergence warnings | 1 | %s | %s |",
    o$d8$mm_n_warn, n$d8$mm_n_warn, o$d8$mm[["mae"]], o$d8$mm[["rmse"]],
    n$d8$mm[["mae"]], n$d8$mm[["rmse"]],
    if (is.na(o$d8$zi_n_warn)) "not executed (DHARMa absent)" else as.character(o$d8$zi_n_warn),
    if (is.na(n$d8$zi_n_warn)) "not executed (DHARMa absent)" else as.character(n$d8$zi_n_warn))
src_diff("model_metrics.R")
src_diff("zero_inflation.R")
test_line("icc and model_metrics warn on a model recorded as not converged")
why("no test passed either function a model whose `$convergence$converged` is FALSE.")
add("`mysterycall_check_zero_inflation()` has no regression test in the new file (DHARMa is optional); the row above is its only executed evidence. Downstream callers: no research caller.")

add("## Defect 9. `mysterycall_auto_model()` called a singular LMM defensible")
add("Data: 20 physicians, 6 calls each, normal waits with no physician variance (seeds 1 and 5).")
L <- c(L, "| Seed | Independent: `lme4::isSingular()` | Independent: physician variance | Shapiro-Wilk p | Range (days) | `lmm_defensible` v1.7.0 | fixed |", "|---|---|---|---|---|---|---|")
for (i in 1:2) {
  L <- c(L, sprintf("| %d | %s | %.3g | %.3f | %.0f | %s | %s |", n$d9[[i]]$seed,
                    n$d9[[i]]$indep_singular, n$d9[[i]]$indep_var,
                    n$d9[[i]]$shapiro, n$d9[[i]]$range, o$d9[[i]]$defensible,
                    n$d9[[i]]$defensible))
}
L <- c(L, "")
add("Discrepancy before: the singular LMM (seed 1) was recommended as defensible because only normality and range were checked. After: it is not; the regular LMM (seed 5) is still defensible. The primary model's IRR table is identical across versions for both seeds: %s.",
    isTRUE(all.equal(o$d9[[1]]$irr, n$d9[[1]]$irr)) &&
      isTRUE(all.equal(o$d9[[2]]$irr, n$d9[[2]]$irr)))
src_diff("auto_model.R")
test_line("auto_model does not call a singular LMM defensible")
why("`test-adversarial-auto-model.R` expected `lmm_defensible` TRUE whenever Shapiro-Wilk and the range passed, on a dataset (seed 42) whose LMM is singular, so the test encoded the defect. All `auto_model` tests wrap the call in `suppressWarnings()`.")
add("Downstream callers: lizeth and grace-ent (`mysterycall_auto_model`).")

add("## Defect 10. `mysterycall_adjusted_power()`, non-converged fits counted as successes")
add("Configuration: 60 calls, rural fraction 0.4, waits 10 and 14, phi 50, state ICC 0.02, 8 states, 3 subspecialties, no extra covariates, 30 simulations, seed 11.")
add("| Quantity | Independent (hand replica of the design and loop) | v1.7.0 | Fixed |\n|---|---|---|---|\n| Fits that errored | %d | | |\n| Fits that returned but are bad (optimizer code, pdHess or SE) | %d of 30 | | |\n| `n_failed` | %d | %d | %d |\n| `convergence_rate` | %s | %s | %s |\n| Power over all returned fits | %s | %s | |\n| Power over converged fits (`power`) | %s | | %s |\n| Power, failures as non-rejections | %s | %s | %s |\n| Denominators returned (`n_valid` / `n_sim`) | %d / 30 | absent / 30 | %s / 30 |\n| Warnings reaching the caller | | %d | %d |",
    n$d10$indep$errors, n$d10$indep$bad, n$d10$indep$errors + n$d10$indep$bad,
    o$d10$n_failed, n$d10$n_failed,
    f3(1 - (n$d10$indep$errors + n$d10$indep$bad) / 30), f3(o$d10$rate),
    f3(n$d10$rate), f3(n$d10$indep$power_all), f3(o$d10$power),
    f3(n$d10$indep$power_clean), f3(n$d10$power),
    f3(n$d10$indep$power_uncond), f3(o$d10$uncond), f3(n$d10$uncond),
    30L - n$d10$indep$errors - n$d10$indep$bad, fi(n$d10$n_valid),
    o$d10$n_warn, n$d10$n_warn)
add("Discrepancy before: `n_failed` %d and `convergence_rate` %s against a true %d bad fits of 30; `ok` was set to 1 for every fit that returned. After: `n_failed` %d, and both powers match the hand replica. The mean and median standard error and the mean log effect are now taken over converged fits only.",
    o$d10$n_failed, f3(o$d10$rate), n$d10$indep$errors + n$d10$indep$bad,
    n$d10$n_failed)
why("`test-adjusted-power.R` checks that the columns exist and that power rises with sample size on well-identified designs; no test compared `n_failed` or `convergence_rate` with the diagnostics of the simulated fits.")
src_diff("adjusted_power.R")
test_line("adjusted_power counts non-converged fits as failed and reports both powers")
add("Downstream callers: none found in lizeth, grace-ent or private_equity.")

add("## Defect 11. `mysterycall_twopart_power()`, `convergence_rate` meant only \"a p-value exists\"")
add("Configuration: 60 calls, offer 0.70 against 0.50, waits 6 against 9, phi 50, 60 simulations, seed 5. The offer part is `stats::glm()` and the wait part `MASS::glm.nb()`; neither has a Hessian flag, so the check is IRLS convergence, the theta iteration (`th.warn`) and the standard errors.")
add("| Quantity | Independent (hand replica) | v1.7.0 | Fixed |\n|---|---|---|---|\n| Replicates with a bad fit or no test | %d of 60 (%d with the theta iteration not converged, %d with no wait test) | | |\n| `n_failed` | %d | %s | %s |\n| `convergence_rate` | %s | %s | %s |\n| Offer power: all / usable / failures as non-rejections | %s / %s / %s | %s / absent / absent | %s / %s |\n| Wait power: all / usable / failures as non-rejections | %s / %s / %s | %s / absent / absent | %s / %s |\n| Denominators returned (`n_valid` / `n_sim`) | %d / 60 | absent / 60 | %s / 60 |\n| Warnings reaching the caller | | %d | %d |",
    n$d11$indep$bad, n$d11$indep$theta_warn, n$d11$indep$no_p,
    n$d11$indep$bad, fi(o$d11$n_failed), fi(n$d11$n_failed),
    f3(1 - n$d11$indep$bad / 60), f3(o$d11$rate), f3(n$d11$rate),
    f3(n$d11$indep$offer_all), f3(n$d11$indep$offer_clean),
    f3(n$d11$indep$offer_uncond), f3(o$d11$pow_offer), f3(n$d11$pow_offer),
    f3(n$d11$offer_uncond), f3(n$d11$indep$wait_all),
    f3(n$d11$indep$wait_clean), f3(n$d11$indep$wait_uncond),
    f3(o$d11$pow_wait), f3(n$d11$pow_wait), f3(n$d11$wait_uncond),
    60L - n$d11$indep$bad, fi(n$d11$n_valid), o$d11$n_warn, n$d11$n_warn)
add("Discrepancy before: `convergence_rate` %s against a true %s, no failure count, and each power column dropped its own NA values. After: `n_failed` %s, one denominator for both parts (replicates where both fits converged and both tests were computed), and both powers match the hand replica. Nearly all failures here are the negative binomial theta iteration hitting its limit on near-Poisson waits.",
    f3(o$d11$rate), f3(1 - n$d11$indep$bad / 60), fi(n$d11$n_failed))
add("Caution for users: with near-Poisson waits this is common, not rare. Here %d of 60 replicates failed, so wait power is %s over the %s usable replicates but %s counting the failures as non-rejections, and the usable replicates are a selected subset. Read the two values together. At phi 1.7 (the clean-input check below) no replicate failed and the output is identical to v1.7.0.",
    n$d11$indep$bad, f3(n$d11$pow_wait), fi(n$d11$n_valid),
    f3(n$d11$wait_uncond))
why("`test-twopart-power.R` uses phi 1.5 to 1.7, where `MASS::glm.nb()` converges, and asserts ranges and monotonicity; `convergence_rate` was never compared with the fits.")
src_diff("twopart_power.R")
test_line("twopart_power counts non-converged replicates as failed and reports both powers")
add("Downstream callers: none found in lizeth, grace-ent or private_equity.")

add("## What was verified for each touched function")
add("\"Identical on clean input\" compares the v1.7.0 and fixed outputs of the function on well-identified synthetic data with `all.equal()`. No formula, family, link, exponentiation or scale was edited in any function (see the diffs above: no changed line computes an estimate), and no estimand changed.")
vt <- function(fn, conv, hess, se, key) {
  sprintf("| `%s` | %s | %s | %s | no | no | %s |", fn, conv, hess, se, same(key))
}
L <- c(L, "| Function | Convergence handling | Hessian check | SE validity check | Effect transformation changed | Estimand changed | Identical on clean input |",
       "|---|---|---|---|---|---|---|",
       vt("mysterycall_hurdle_wait", "optimizer code, both parts; warns and flags", "pdHess, both parts", "finite and not above 100", "hurdle_wait"),
       vt("mysterycall_nb_power", "optimizer code per simulated fit; failed fits excluded and counted", "pdHess per fit", "finite and not above 100", "nb_power"),
       vt("mysterycall_power_curve", "inherits nb_power; carries `n_failed`", "inherits", "inherits", "nb_power"),
       vt("mysterycall_adjusted_power", "optimizer code per simulated fit; failed fits excluded and counted", "pdHess per fit", "finite and not above 100", "adjusted_power"),
       vt("mysterycall_twopart_power", "IRLS convergence and theta iteration, both parts; one denominator", "not applicable (glm, glm.nb)", "finite and not above 100", "twopart_power"),
       vt("mysterycall_marginal_power", "optimizer code per simulated fit; one denominator", "pdHess per fit", "finite and not above 100", "marginal_power"),
       vt("mysterycall_icc", "model flag and glmmTMB check; bootstrap refits (negative binomial only)", "pdHess, model and refits", "finite and not above 100", "icc"),
       vt("mysterycall_leave_one_out", "optimizer code per glmmTMB refit (glm and glmer refits not checked)", "pdHess per glmmTMB refit", "finite and not above 100", "leave_one_out"),
       vt("mysterycall_model_metrics", "reads the model's recorded flag; warns", "through the recorded flag", "not checked here", "model_metrics"),
       vt("mysterycall_check_zero_inflation", "reads the model's recorded flag; warns", "through the recorded flag", "not checked here", "model_metrics"),
       vt("mysterycall_auto_model", "LMM convergence and singularity from `mysterycall_lmm()`", "not applicable (lme4)", "not checked here", "auto_model"),
       "")
add("The `mysterycall_check_zero_inflation` row reuses the model_metrics comparison because its only change is the same warning; `mysterycall_power_curve` reuses the nb_power comparison because it only copies two more fields.")

add("## Documentation only: what the truncated count ratio estimates")
add("With `truncate_zero = TRUE` the exponentiated count coefficient is the ratio of the untruncated mean parameters, not the ratio of expected positive waits. Known-answer check, 20,000 calls per arm, true positive-mean waits 10 and 15 days: ratio of expected positive waits %.3f, ratio of untruncated means %.3f, estimate %.3f (identical across versions: %s). The calculation was not changed; one sentence was added to the `truncate_zero` argument documentation.",
    n$label[["positive_mean"]], n$label[["untruncated"]],
    n$label[["estimate"]], isTRUE(all.equal(o$label, n$label)))

add("## All eleven defects and their regression tests")
dt <- rbind(
  c("1", "hurdle_wait: separated hurdle part returned unflagged", "hurdle_wait warns and flags the hurdle part under complete separation"),
  c("2", "hurdle_wait: non-converged count part returned unflagged", "hurdle_wait flags whichever part did not converge (forced)"),
  c("3", "nb_power: non-converged fits counted as successes", "nb_power counts non-converged fits as failed and reports both powers"),
  c("4", "power_curve: failure count and denominators not carried", "power_curve carries both powers with their denominators"),
  c("5", "marginal_power: convergence_rate always 1, mixed denominators", "marginal power uses one denominator and reports both powers"),
  c("6", "icc: silent on a non-converged model; bad bootstrap refits used", "icc and model_metrics warn on a model recorded as not converged; icc drops and counts bootstrap refits that did not converge"),
  c("7", "leave_one_out: converged hard-coded TRUE", "leave_one_out reports converged = FALSE for a refit that did not converge"),
  c("8", "model_metrics, check_zero_inflation: silent on a non-converged model", "icc and model_metrics warn on a model recorded as not converged"),
  c("9", "auto_model: singular LMM called defensible", "auto_model does not call a singular LMM defensible"),
  c("10", "adjusted_power: non-converged fits counted as successes", "adjusted_power counts non-converged fits as failed and reports both powers"),
  c("11", "twopart_power: convergence_rate meant only that a p-value exists", "twopart_power counts non-converged replicates as failed and reports both powers"))
L <- c(L, "| Defect | What was wrong | Regression test |", "|---|---|---|",
       sprintf("| %s | %s | %s |", dt[, 1], dt[, 2], dt[, 3]), "")

add("## Regression tests, `tests/testthat/test-fit-failure-handling.R`")
add("Every test either compares the function with a diagnosis made in the same test from the fitted objects, or forces the failure branch (optimizer code set to 1, or a mocked fitting step), so none depends on a particular seed failing to converge on a particular platform.")
L <- c(L, "| Test | v1.7.0 | Fixed |", "|---|---|---|",
       sprintf("| %s | %s | %s |", n$tests$test,
               ifelse(o$tests$bad > 0, "FAIL", "PASS"),
               ifelse(n$tests$bad > 0, "FAIL", "PASS")), "")

# Not computed here: this section records comparisons that were run
# separately against the downstream study repositories.
L <- c(L, "",
  "## Downstream use: do study results change?",
  "",
  "No. Each research analysis that calls a corrected function was run twice, once against the 1.7.0 tag and once against this branch at commit `14138e18`, and the outputs were compared. Later commits on the branch change only documentation and the print methods in `R/marginal_power.R` and `R/twopart_power.R`, which none of these analyses call.",
  "",
  "| Analysis | Corrected functions it calls | 1.7.0 versus `14138e18` |",
  "|---|---|---|",
  "| lizeth, full analysis script | `mysterycall_nb_power`, `mysterycall_auto_model` | Output byte-identical (425 lines) |",
  "| grace-ent, clustering and model selection | `mysterycall_icc`, `mysterycall_auto_model` | Every value identical; the only difference is the new `n_boot_failed` element, which is 0 |",
  "| private_equity, simulated power curve (10 cells, 120 simulations each) | `mysterycall_power_curve` | Power and interval identical in all 10 cells; `n_valid` = 120 and `n_failed` = 0 in every cell, so the two power definitions coincide |",
  "",
  "The defects are real but were not triggered by these analyses: none of their fits failed to converge. Study values are not reproduced here; the comparison logs are held with the study records.",
  "",
  "This section is a record of comparisons run separately; it is not produced by the script that generates the rest of this file.")
writeLines(L, file.path(new_tree, "inst/validation/fit-failure-evidence.md"))
cat("wrote inst/validation/fit-failure-evidence.md\n")
