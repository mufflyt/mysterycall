#' Simulate power for a negative binomial mixed model
#'
#' Estimates statistical power to detect a target incidence rate ratio (IRR)
#' in a two-group mystery-caller study using a multilevel negative binomial
#' model with physician random intercepts. Uses Monte Carlo simulation because
#' closed-form power formulas for NB GLMMs require unrealistic approximations.
#'
#' @param n_physicians Integer. Number of physicians (clusters) per group.
#' @param calls_per_physician Integer. Number of mystery calls per physician.
#'   Default `2L` (one Medicaid, one reference insurance).
#' @param irr Numeric. The IRR to detect (e.g. `0.75` means 25% fewer days for
#'   the intervention group). Must be positive.
#' @param theta Numeric. Negative binomial dispersion parameter. Higher values
#'   mean less overdispersion (Poisson is the limit as theta -> Inf). Use the
#'   `$theta` from a pilot `mysterycall_nb_model()` fit, or a literature-based
#'   estimate. Default `2.0` (moderate overdispersion typical of wait-time data).
#' @param baseline_mean Numeric. Expected mean wait days in the reference group.
#'   Default `21` (three weeks).
#' @param sigma_u Numeric. Standard deviation of the physician-level random
#'   intercept (on the log scale). Default `0.3` (typical for specialty scheduling).
#' @param alpha Numeric. Type I error rate. Default `0.05`.
#' @param n_sim Integer. Number of Monte Carlo simulations. Default `1000L`.
#'   Use at least `500` for stable estimates; `2000` for publication.
#' @param seed Integer or `NULL`. Random seed for reproducibility. Default `42L`.
#'
#' @return A list of class `mysterycall_nb_power` with elements:
#' \describe{
#'   \item{`power`}{Numeric. Estimated power (proportion of successful fits with p < alpha).}
#'   \item{`n_physicians`}{Integer. Physicians, each called under both insurances.}
#'   \item{`total_n`}{Integer. Total calls (n_physicians x calls_per_physician).}
#'   \item{`irr`}{Numeric. Target IRR.}
#'   \item{`theta`}{Numeric. Dispersion parameter used.}
#'   \item{`alpha`}{Numeric. Type I error rate used.}
#'   \item{`n_sim`}{Integer. Number of simulations run.}
#'   \item{`n_failed`}{Integer. Simulations whose glmmTMB fit failed, did not
#'     converge (optimizer code, non-positive-definite Hessian, non-finite or
#'     separation-sized standard error) or gave no p-value. They are excluded;
#'     a warning is issued above 5%.}
#'   \item{`n_valid`}{Integer. Converged fits, the denominator of `power`
#'     (`n_sim - n_failed`).}
#'   \item{`power_failures_as_nonrejections`}{Numeric. Rejections divided by
#'     `n_sim`: the unconditional power, counting every failed fit as a
#'     non-rejection. Report it beside `power` when `n_failed > 0`.}
#'   \item{`ci`}{Numeric vector length 2. 95% Wilson CI around the power estimate.}
#' }
#'
#' @section Choosing theta:
#' If you have pilot data, fit `mysterycall_nb_model()` and use `result$theta`.
#' Without pilot data, use `theta = 1` (high overdispersion, conservative) to
#' `theta = 5` (mild overdispersion). Smaller theta -> lower power -> larger required N.
#'
#' @family outcomes
#' @seealso [mysterycall_nb_model()] for fitting the NB model;
#'   [mysterycall_poisson_power()] for the Poisson power calculation.
#' @export
#'
#' @examples
#' # Detect a 25% reduction (IRR = 0.75) with 36 physicians per group
#' result <- mysterycall_nb_power(
#'   n_physicians = 36L,
#'   irr          = 0.75,
#'   theta        = 2.0,
#'   n_sim        = 200L   # use >= 1000 for real analyses
#' )
#' print(result)
mysterycall_nb_power <- function(n_physicians,
                                  calls_per_physician = 2L,
                                  irr                 = 0.75,
                                  theta               = 2.0,
                                  baseline_mean       = 21,
                                  sigma_u             = 0.3,
                                  alpha               = 0.05,
                                  n_sim               = 1000L,
                                  seed                = 42L) {

  if (!requireNamespace("glmmTMB", quietly = TRUE)) {
    stop("Package 'glmmTMB' is required. Install with: install.packages('glmmTMB')", call. = FALSE)
  }

  stopifnot(
    "`n_physicians` must be numeric and >= 2" = is.numeric(n_physicians) && n_physicians >= 2,
    "`irr` must be a positive number" = is.numeric(irr) && irr > 0,
    "`theta` must be a positive number" = is.numeric(theta) && theta > 0,
    "`baseline_mean` must be a positive number" = is.numeric(baseline_mean) && baseline_mean > 0,
    "`sigma_u` must be numeric and >= 0" = is.numeric(sigma_u) && sigma_u >= 0,
    "`alpha` must be a number in (0, 1)" = is.numeric(alpha) && alpha > 0 && alpha < 1,
    "`n_sim` must be numeric and >= 10" = is.numeric(n_sim) && n_sim >= 10
  )

  n_physicians        <- as.integer(n_physicians)
  calls_per_physician <- as.integer(calls_per_physician)
  n_sim               <- as.integer(n_sim)

  if (!is.null(seed)) withr::local_seed(seed)

  log_baseline  <- log(baseline_mean)
  log_irr       <- log(irr)
  sig_count     <- 0L
  n_ok          <- 0L
  n_total_calls <- n_physicians * calls_per_physician

  # PAIRED design: the same physicians are called under BOTH insurances. Each
  # physician's calls alternate insurance (default 2 -> one reference, one
  # treatment) and share ONE random intercept, so `ins` varies WITHIN physician.
  # (The old code drew two DISJOINT physician sets with one insurance each,
  # simulating a between-physician/unpaired design that overstates required N.)
  ins_pattern <- rep(c("ref", "trt"), length.out = calls_per_physician)
  ins_vec     <- rep(ins_pattern, times = n_physicians)
  phys_vec    <- rep(paste0("P", seq_len(n_physicians)), each = calls_per_physician)
  trt_offset  <- ifelse(ins_vec == "trt", log_irr, 0)

  for (i in seq_len(n_sim)) {
    u     <- stats::rnorm(n_physicians, 0, sigma_u)
    u_vec <- rep(u, each = calls_per_physician)

    mu <- exp(log_baseline + trt_offset + u_vec)
    y  <- stats::rnbinom(n_total_calls, mu = mu, size = theta)

    sim_data <- data.frame(
      y    = y,
      ins  = ins_vec,
      phys = phys_vec,
      stringsAsFactors = FALSE
    )

    fit <- tryCatch(
      suppressWarnings(suppressMessages(
        glmmTMB::glmmTMB(y ~ ins + (1 | phys),
                         data   = sim_data,
                         family = glmmTMB::nbinom2(link = "log"),
                         REML   = FALSE)
      )),
      error = function(e) NULL
    )

    # a fit that did not converge is a failed fit, same as one that errored
    if (!is.null(fit) && .mc_fit_ok(fit)$ok) {
      p_val <- tryCatch({
        coefs <- coef(summary(fit))$cond
        coefs["instrt", "Pr(>|z|)"]
      }, error = function(e) NA_real_)

      if (!is.na(p_val)) {
        n_ok <- n_ok + 1L
        if (p_val < alpha) sig_count <- sig_count + 1L
      }
    }
  }

  # Failed fits are excluded, not counted as non-significant (which biases
  # power down); power is over successful fits only.
  n_failed <- n_sim - n_ok
  if (n_failed > 0.05 * n_sim) {
    warning(sprintf(
      "%d of %d glmmTMB fits failed (%.1f%%); power is computed over the %d successful fits.",
      n_failed, n_sim, 100 * n_failed / n_sim, n_ok
    ), call. = FALSE)
  }
  power_est <- if (n_ok > 0L) sig_count / n_ok else NA_real_

  z95    <- stats::qnorm(0.975)
  denom  <- n_ok + z95^2
  centre <- (sig_count + z95^2 / 2) / denom
  half   <- z95 * sqrt(sig_count * (n_ok - sig_count) / max(n_ok, 1L) + z95^2 / 4) / denom
  ci     <- if (n_ok > 0L) pmax(0, pmin(1, c(centre - half, centre + half)))
            else c(NA_real_, NA_real_)

  structure(
    list(
      power        = power_est,
      n_physicians = n_physicians,
      total_n      = n_total_calls,
      irr          = irr,
      theta        = theta,
      alpha        = alpha,
      n_sim        = n_sim,
      n_failed     = n_failed,
      n_valid      = n_ok,
      # unconditional: failed fits counted as non-rejections
      power_failures_as_nonrejections = sig_count / n_sim,
      ci           = ci
    ),
    class = "mysterycall_nb_power"
  )
}

#' Print method for mysterycall_nb_power
#'
#' @param x A `mysterycall_nb_power` object.
#' @param ... Ignored.
#' @return `invisible(x)`.
#' @family outcomes
#' @export
print.mysterycall_nb_power <- function(x, ...) {
  cat(sprintf(
    "NB Power Analysis (paired, within-physician)\n  Physicians: %d  Total calls: %d  Target IRR: %.2f  theta: %.2f\n",
    x$n_physicians, x$total_n, x$irr, x$theta
  ))
  cat(sprintf(
    "  Estimated power: %.1f%%  (95%% CI: %.1f%% to %.1f%%)  [%d simulations, %d failed, alpha=%.3f]\n",
    x$power * 100, x$ci[1] * 100, x$ci[2] * 100, x$n_sim,
    if (is.null(x$n_failed)) 0L else x$n_failed, x$alpha
  ))
  if (!is.null(x$n_valid)) {
    cat(sprintf(
      "  Conditional on converged fits: %.1f%% of %d valid.  Failed fits as non-rejections: %.1f%% of %d simulated.\n",
      x$power * 100, x$n_valid, x$power_failures_as_nonrejections * 100, x$n_sim
    ))
  }
  invisible(x)
}
