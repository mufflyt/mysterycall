#' Test overdispersion in a fitted count model
#'
#' Computes the Pearson chi-square dispersion statistic (phi = chi-sq /
#' residual df) for any fitted count model and returns a plain-language
#' interpretation.  The calculation mirrors the `overdisp_fun()` approach
#' used in the mystery-caller Rmd analyses: Pearson residuals are squared
#' and summed, divided by the residual degrees of freedom, and tested against
#' a chi-square distribution.
#'
#' This is the standalone export of the overdispersion check that
#' [mysterycall_poisson_model()] performs internally.  Use it to diagnose
#' any fitted count model *after* fitting --- including negative binomial
#' models, where phi near 1.0 confirms that the dispersion was adequately
#' absorbed.
#'
#' @param model A fitted model object.  Supported classes:
#'   \describe{
#'     \item{`glmerMod`}{From [lme4::glmer()].}
#'     \item{`glm`}{From [stats::glm()].}
#'     \item{`negbin`}{From [MASS::glm.nb()].}
#'   }
#'   Any object that responds to [residuals()] with `type = "pearson"` and
#'   to [df.residual()] is also accepted.
#' @param phi_thresholds Named numeric vector.  Boundaries used to assign the
#'   verbal interpretation category.  Must have names `"mild"`, `"moderate"`,
#'   and `"severe"` and must satisfy
#'   `mild < moderate < severe`.  Default:
#'   `c(mild = 1.2, moderate = 1.5, severe = 2.0)`.
#' @param digits Integer.  Number of decimal places for phi and the p-value
#'   in formatted output.  Default `3L`.
#' @param unit_id Optional, binomial GLMs only. A vector with one value per
#'   observation (or the name of a column in the model frame or the model's
#'   data) identifying the unit each row belongs to (e.g. physician). When a
#'   unit has more than one row, residuals are summed within unit and the
#'   dispersion is computed across units (df = units minus coefficients), which
#'   detects between-unit extra-binomial variation that row-level residuals
#'   miss.
#'
#' @return A list of class `"mysterycall_overdispersion_test"` with elements:
#' \describe{
#'   \item{`phi`}{Numeric. Pearson dispersion ratio (chi-sq / df).}
#'   \item{`pearson_chisq`}{Numeric. Raw Pearson chi-square statistic.}
#'   \item{`df`}{Integer. Residual degrees of freedom.}
#'   \item{`p_value`}{Numeric. P-value from
#'     `pchisq(pearson_chisq, df, lower.tail = FALSE)`.}
#'   \item{`p_fmt`}{Character. Formatted p-value (e.g. `"< 0.001"`).}
#'   \item{`interpretation`}{Character. One-sentence verbal category.}
#'   \item{`recommendation`}{Character. One-sentence action sentence.}
#'   \item{`sentence`}{Character. Combined summary sentence suitable for
#'     inline reporting.}
#' }
#'
#' @section Interpretation thresholds:
#' \describe{
#'   \item{phi < 1.0}{Underdispersion --- the model may overfit.}
#'   \item{1.0 <= phi < 1.2}{No significant overdispersion.}
#'   \item{1.2 <= phi < 1.5}{Mild overdispersion.}
#'   \item{1.5 <= phi < 2.0}{Moderate overdispersion.}
#'   \item{phi >= 2.0}{Severe overdispersion.}
#' }
#'
#' @section Binomial GLMs:
#' For a binomial [stats::glm()] fitted to grouped counts
#' (`cbind(successes, failures)` or proportions with `weights`), phi is the
#' Pearson chi-square over residual df, and values above 1 indicate
#' extra-binomial variation (standard errors too small). The recommendation is
#' `family = quasibinomial()` or a random intercept for the clustering unit.
#' For ungrouped 0/1 data the row-level statistic is not informative, so
#' `category` is `"not_identifiable"` unless `unit_id` is supplied, in which
#' case the unit-level aggregated statistic is used. The extra element
#' `binomial` records `grouped`, `n_units` and `n_repeated_units`.
#'
#' @section Mixed-effects caveat:
#' For mixed-effects models (`glmmTMB`, `merMod`), [df.residual()] counts only
#' the fixed-effect parameters and ignores the effective degrees of freedom
#' consumed by the random effects, so phi is an **approximation** rather than an
#' exact dispersion ratio. The verbal interpretation accounts for this by
#' treating low residual phi as expected for negative-binomial and mixed models
#' (dispersion absorbed by the NB variance or random intercepts) rather than as
#' overfitting. For a formal simulation-based check on a GLMM, prefer
#' `DHARMa::testDispersion()`.
#'
#' @family outcomes
#' @seealso [mysterycall_poisson_model()], [mysterycall_nb_model()],
#'   [mysterycall_check_zero_inflation()]
#' @importFrom stats residuals df.residual pchisq
#' @export
#'
#' @examples
#' ## Poisson GLM on count data ------------------------------------------------
#' set.seed(42)
#' n   <- 200
#' dat <- data.frame(
#'   y   = rpois(n, lambda = exp(0.5 + 0.3 * rnorm(n))),
#'   x1  = rnorm(n),
#'   grp = sample(c("A", "B"), n, replace = TRUE)
#' )
#' fit <- glm(y ~ x1 + grp, data = dat, family = poisson())
#' result <- mysterycall_overdispersion_test(fit)
#' print(result)
#'
#' ## Gaussian GLM (non-count, shows underdispersion path) ---------------------
#' fit2 <- glm(mpg ~ wt + cyl, data = mtcars, family = gaussian())
#' mysterycall_overdispersion_test(fit2)
mysterycall_overdispersion_test <- function(
    model,
    phi_thresholds = c(mild = 1.2, moderate = 1.5, severe = 2.0),
    digits = 3L,
    unit_id = NULL
) {

  # ---- validate phi_thresholds -----------------------------------------------
  if (!is.numeric(phi_thresholds) ||
      !all(c("mild", "moderate", "severe") %in% names(phi_thresholds))) {
    stop(
      "`phi_thresholds` must be a named numeric vector with names ",
      "'mild', 'moderate', and 'severe'.",
      call. = FALSE
    )
  }
  mild_t     <- phi_thresholds[["mild"]]
  moderate_t <- phi_thresholds[["moderate"]]
  severe_t   <- phi_thresholds[["severe"]]
  if (!(mild_t < moderate_t && moderate_t < severe_t)) {
    stop(
      "`phi_thresholds` values must satisfy mild < moderate < severe.",
      call. = FALSE
    )
  }

  digits <- as.integer(digits)
  if (is.na(digits) || digits < 0L) {
    stop("`digits` must be a non-negative integer.", call. = FALSE)
  }

  # ---- extract Pearson residuals and residual df -----------------------------
  rp <- tryCatch(
    residuals(model, type = "pearson"),
    error = function(e) {
      stop(
        "Could not extract Pearson residuals from `model`. ",
        "The object must support residuals(model, type = 'pearson'). ",
        "Original error: ", conditionMessage(e),
        call. = FALSE
      )
    }
  )

  rdf <- tryCatch(
    df.residual(model),
    error = function(e) {
      stop(
        "Could not extract residual df from `model`. ",
        "The object must support df.residual(). ",
        "Original error: ", conditionMessage(e),
        call. = FALSE
      )
    }
  )

  if (is.null(rdf) || is.na(rdf) || rdf <= 0) {
    stop(
      "Residual degrees of freedom are zero or missing. ",
      "Cannot compute a dispersion statistic.",
      call. = FALSE
    )
  }

  # ---- core statistics -------------------------------------------------------
  pearson_chisq <- sum(rp^2, na.rm = TRUE)
  phi           <- pearson_chisq / rdf
  p_value       <- pchisq(pearson_chisq, df = rdf, lower.tail = FALSE)

  is_binom <- inherits(model, "glm") &&
    identical(stats::family(model)$family, "binomial")
  binom <- NULL
  if (is_binom) {
    binom <- .mc_binomial_dispersion(model, unit_id)
    if (!is.null(binom$chisq)) {
      pearson_chisq <- binom$chisq
      rdf           <- binom$df
      phi           <- pearson_chisq / rdf
      p_value       <- pchisq(pearson_chisq, df = rdf, lower.tail = FALSE)
    }
  }

  # ---- formatted p-value -----------------------------------------------------
  p_fmt <- .mc_format_p(p_value, digits = digits)

  phi_fmt <- sprintf(paste0("%.", digits, "f"), phi)

  # ---- verbal interpretation -------------------------------------------------
  if (is_binom) {
    txt <- .mc_binomial_dispersion_text(phi, phi_fmt, p_fmt, binom,
                                        mild_t, moderate_t, severe_t)
    interpretation <- txt$interpretation
    recommendation <- txt$recommendation
    category       <- txt$category
  } else if (phi < 1.0) {
    # Detect if the model is Negative Binomial or mixed-effects (GLMM)
    is_nb <- inherits(model, "mysterycall_nb_model") ||
             (inherits(model, "glmmTMB") && grepl("nbinom", tryCatch(stats::family(model)$family, error = function(e) ""))) ||
             inherits(model, "negbin")
    is_mixed <- inherits(model, c("glmmTMB", "merMod", "lmerMod", "glmerMod"))

    if (is_nb) {
      interpretation <- sprintf(
        "Low residual dispersion detected (phi=%s). This is normal for Negative Binomial models where overdispersion has been successfully absorbed.",
        phi_fmt
      )
      recommendation <- "No action required; the Negative Binomial model successfully resolved dispersion."
    } else if (is_mixed) {
      interpretation <- sprintf(
        "Low residual dispersion detected (phi=%s). This is a common artifact in mixed-effects models as random intercepts absorb variance.",
        phi_fmt
      )
      recommendation <- "No action required; verify model fit using AIC comparisons, but residual underdispersion is expected in GLMMs."
    } else {
      interpretation <- sprintf(
        "Underdispersion detected (phi=%s). Model may overfit.",
        phi_fmt
      )
      recommendation <- paste(
        "Inspect the model for unnecessary predictors or",
        "consider a quasi-Poisson specification."
      )
    }
    category <- "underdispersion"

  } else if (phi < mild_t) {
    interpretation <- sprintf(
      "No significant overdispersion (phi=%s, p=%s).",
      phi_fmt, p_fmt
    )
    recommendation <- "No action required; the Poisson model appears adequate."
    category <- "none"

  } else if (phi < moderate_t) {
    interpretation <- sprintf(
      "Mild overdispersion (phi=%s), below the negative-binomial switch threshold.",
      phi_fmt
    )
    recommendation <- paste(
      "The Poisson model is likely adequate; monitor diagnostics.",
      "Switch to mysterycall_nb_model() only if phi reaches the moderate band."
    )
    category <- "mild"

  } else if (phi < severe_t) {
    interpretation <- sprintf(
      "Moderate overdispersion (phi=%s). Consider negative binomial or zero-inflated model.",
      phi_fmt
    )
    recommendation <- paste(
      "Fit a negative binomial model (mysterycall_nb_model()) or a",
      "zero-inflated model; check for excess zeros with",
      "mysterycall_check_zero_inflation()."
    )
    category <- "moderate"

  } else {
    interpretation <- sprintf(
      "Severe overdispersion (phi=%s). Negative binomial or zero-inflated model strongly recommended.",
      phi_fmt
    )
    recommendation <- paste(
      "Switch to a negative binomial or zero-inflated negative binomial",
      "model immediately; Poisson standard errors are severely underestimated."
    )
    category <- "severe"
  }

  # ---- combined sentence -----------------------------------------------------
  # sentence = header statistics + interpretation; recommendation follows
  # separately in the print method so it is not duplicated.
  sentence <- sprintf(
    "Pearson dispersion phi=%s (chi-sq=%s, df=%d, p=%s): %s",
    phi_fmt,
    sprintf("%.0f", round(pearson_chisq)),
    as.integer(round(rdf)),
    p_fmt,
    interpretation
  )

  # ---- return ----------------------------------------------------------------
  structure(
    list(
      phi           = phi,
      pearson_chisq = pearson_chisq,
      df            = as.integer(round(rdf)),
      p_value       = p_value,
      p_fmt         = p_fmt,
      interpretation = interpretation,
      recommendation = recommendation,
      sentence      = sentence,
      category      = category,
      binomial      = binom
    ),
    class = "mysterycall_overdispersion_test"
  )
}


#' Print method for mysterycall_overdispersion_test
#'
#' @param x A `mysterycall_overdispersion_test` object.
#' @param ... Ignored.
#'
#' @return Invisibly returns `x`.
#' @export
print.mysterycall_overdispersion_test <- function(x, ...) {
  cat(x$sentence, "\n")
  cat(x$recommendation, "\n")
  invisible(x)
}

# Binomial-specific dispersion pieces. Returns grouped (any trials > 1),
# unit counts, and (when unit_id has repeats) a unit-aggregated Pearson
# chi-square and df; chisq NULL means keep the row-level statistic.
.mc_binomial_dispersion <- function(model, unit_id) {
  n_trials <- model$prior.weights
  grouped  <- any(n_trials > 1)
  out <- list(grouped = grouped, n_units = NA_integer_,
              n_repeated_units = NA_integer_, chisq = NULL, df = NULL)
  if (is.null(unit_id)) return(out)
  if (is.character(unit_id) && length(unit_id) == 1L) {
    mf <- stats::model.frame(model)
    src <- if (unit_id %in% names(mf)) mf else model$data
    if (is.null(src) || !unit_id %in% names(src))
      stop("`unit_id` column '", unit_id, "' not found in the model data.",
           call. = FALSE)
    unit_id <- src[[unit_id]]
  }
  mu <- stats::fitted(model)
  if (length(unit_id) != length(mu))
    stop("`unit_id` must have one value per observation used in the fit (",
         length(mu), "), not ", length(unit_id), ".", call. = FALSE)
  if (anyNA(unit_id)) stop("`unit_id` must not contain NA.", call. = FALSE)
  tab <- table(unit_id)
  out$n_units <- length(tab)
  out$n_repeated_units <- sum(tab > 1L)
  if (out$n_repeated_units == 0L) return(out)
  # raw count residual and binomial variance per row, summed within unit
  r <- (model$y - mu) * n_trials
  v <- n_trials * mu * (1 - mu)
  rs <- tapply(r, unit_id, sum)
  vs <- tapply(v, unit_id, sum)
  df <- length(rs) - sum(!is.na(stats::coef(model)))
  if (df <= 0)
    stop("Too few units for a unit-level dispersion statistic ",
         "(units must exceed the number of coefficients).", call. = FALSE)
  out$chisq <- sum(rs^2 / vs)
  out$df <- df
  out
}

.mc_binomial_dispersion_text <- function(phi, phi_fmt, p_fmt, binom,
                                         mild_t, moderate_t, severe_t) {
  fix <- paste(
    "Refit with family = quasibinomial() to inflate standard errors, or add",
    "a random intercept for the clustering unit (lme4::glmer(... + (1 | unit),",
    "family = binomial))."
  )
  if (!binom$grouped && is.null(binom$chisq)) {
    return(list(
      category = "not_identifiable",
      interpretation = sprintf(paste(
        "Dispersion is not identifiable from ungrouped 0/1 data (row-level",
        "phi=%s is not informative)."), phi_fmt),
      recommendation = paste(
        "Supply `unit_id` (e.g. physician) to test for between-unit",
        "extra-binomial variation, or aggregate to cbind(successes, failures).")
    ))
  }
  if (phi < mild_t) {
    list(category = if (phi < 1) "underdispersion" else "none",
         interpretation = sprintf(
           "No meaningful extra-binomial variation (phi=%s, p=%s).",
           phi_fmt, p_fmt),
         recommendation = "No action required; the binomial model appears adequate.")
  } else if (phi < moderate_t) {
    list(category = "mild",
         interpretation = sprintf("Mild extra-binomial variation (phi=%s).", phi_fmt),
         recommendation = paste("The binomial model is likely adequate; monitor.",
                                "If in doubt:", fix))
  } else {
    list(category = if (phi < severe_t) "moderate" else "severe",
         interpretation = sprintf(paste(
           "%s extra-binomial variation (phi=%s); binomial standard errors",
           "are too small."), if (phi < severe_t) "Moderate" else "Severe",
           phi_fmt),
         recommendation = fix)
  }
}
