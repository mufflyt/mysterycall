#' Fit a Poisson GLMER for mystery caller wait-time analysis
#'
#' Runs a multilevel Poisson regression (`lme4::glmer`) appropriate for
#' mystery caller studies where the same physician may be called multiple
#' times (e.g. with different insurance types). The physician identifier is
#' modelled as a random intercept, which accounts for correlation within
#' physicians. Fixed-effect results are returned as incidence rate ratios
#' (IRR) with Wald confidence intervals.
#'
#' @name mysterycall_poisson_model
NULL

#' Format Model P-Value for Display
#'
#' @param p Numeric p-value.
#'
#' @return Formatted character string (e.g., "< 0.001").
#' @family outcomes
#' @keywords internal
.fmt_model_pval <- function(p) {
  .mc_format_p(p)
}


#' Fit a Poisson GLMER and return IRR table
#'
#' @param data A data frame containing all model columns. Rows with `NA` in
#'   any model column are dropped before fitting; the count is reported.
#' @param outcome Character scalar naming the count-outcome column (e.g.
#'   `"business_days_until_appointment"`). Must be non-negative numeric.
#' @param predictors Character vector of fixed-effect predictor column names.
#'   Factor and character columns are used as-is; their reference level is
#'   the first level alphabetically (or the first `levels()` for factors).
#' @param random_intercept Character scalar naming the grouping column for
#'   the random intercept (e.g. `"name"` for physician). A `(1 | column)`
#'   term is added to the formula automatically.
#' @param conf_level Confidence level for Wald CIs. Default `0.95`.
#' @param nAGQ Integer passed to [lme4::glmer()]. `0` (default) uses the
#'   fastest approximation; `1` uses the Laplace approximation; values `> 1`
#'   use adaptive Gauss-Hermite quadrature (slower, more accurate for small
#'   cluster sizes).
#' @param strict_counts Logical flag, default `FALSE`. When `TRUE`, a
#'   fractional `outcome` is an error instead of a warning. A count of days
#'   is integer-valued by construction, so a fractional value is usually a
#'   data error; elapsed time measured in days may legitimately carry
#'   decimals, in which case a count distribution is the wrong model for it.
#'   Values are never rounded or truncated under either setting.
#' @param offset_col Optional character scalar naming a numeric column to use
#'   as a log-offset (e.g. log(exposure time)). When supplied, the term
#'   `offset(log(offset_col))` is appended to the fixed-effects formula.
#' @param ... Additional arguments forwarded to [lme4::glmer()].
#'
#' @return A list of class `mysterycall_poisson_model` containing:
#' \describe{
#'   \item{`model`}{`glmerMod`. The fitted multilevel Poisson model.}
#'   \item{`irr_table`}{`tibble`. One row per fixed-effect term with
#'     columns: `term` (character), `estimate` (numeric, log scale),
#'     `se` (numeric), `z_value` (numeric), `p_value` (numeric),
#'     `p_value_fmt` (character, formatted), `irr` (numeric, incidence
#'     rate ratio), `ci_lower` (numeric), `ci_upper` (numeric).}
#'   \item{`random_effects`}{`data.frame` from [lme4::VarCorr()].
#'     Describes random-intercept variance and standard deviation.}
#'   \item{`factor_refs`}{`list` (named). Reference levels for each
#'     character/factor predictor.}
#'   \item{`formula`}{`formula`. The formula passed to [lme4::glmer()].}
#'   \item{`n`}{`integer`. Number of complete-case rows used for fitting.}
#'   \item{`n_dropped`}{`integer`. Rows excluded due to missing values.}
#'   \item{`n_clusters`}{`integer`. Number of unique values of
#'     `random_intercept`.}
#'   \item{`overdispersion`}{`numeric`. Pearson chi-square / residual df.
#'     Values substantially above 1 (common threshold: 2) suggest
#'     overdispersion; consider a negative binomial model.}
#'   \item{`convergence`}{`list`. Elements: `converged` (logical),
#'     `singular` (logical), `messages` (character vector).}
#'   \item{`aic`}{`numeric`. Akaike Information Criterion.}
#'   \item{`bic`}{`numeric`. Bayesian Information Criterion.}
#' }
#'
#' @section Interpreting IRRs:
#' An IRR of 1.40 for `insurance_typeMedicaid` means physicians contacted
#' with Medicaid insurance had, on average, 40% longer wait times than the
#' reference insurance group. Compute as `exp(estimate)` with Wald CI
#' `exp(estimate +/- z * se)`.
#'
#' @section Overdispersion:
#' Poisson assumes mean = variance. If `overdispersion` is substantially
#' greater than 1 (a common threshold is 2), the standard errors will be
#' underestimated. Consider fitting a negative binomial model or using
#' quasi-Poisson standard errors for inference.
#'
#' @importFrom stats poisson as.formula complete.cases qnorm AIC BIC residuals
#' @importFrom tibble tibble
#' @family outcomes
#' @seealso [mysterycall_wait_time_summary()], [mysterycall_table1()],
#'   [mysterycall_create_formula()]
#' @export
#'
#' @examplesIf requireNamespace("lme4", quietly = TRUE)
#' set.seed(1978)
#' df <- data.frame(
#'   wait_days = rpois(40, lambda = 18),
#'   insurance = rep(c("Medicaid", "BCBS"), each = 20),
#'   gender    = sample(c("Male", "Female"), 40, replace = TRUE),
#'   physician = rep(paste0("Dr_", 1:8), each = 5),
#'   stringsAsFactors = FALSE
#' )
#' result <- mysterycall_poisson_model(
#'   df,
#'   outcome          = "wait_days",
#'   predictors       = c("insurance", "gender"),
#'   random_intercept = "physician"
#' )
#' result$irr_table
mysterycall_poisson_model <- function(data,
                                      outcome,
                                      predictors,
                                      random_intercept,
                                      conf_level = 0.95,
                                      nAGQ       = 0L,
                                      offset_col = NULL,
                                      strict_counts = FALSE,
                                      ...) {

  # -- Require lme4 -------------------------------------------------------------
  if (!requireNamespace("lme4", quietly = TRUE)) {
    stop(
      "Package 'lme4' is required",
      call. = FALSE
    )
  }

  if (missing(outcome)) {
    stop("`outcome` is required: supply the name of the outcome column.", call. = FALSE)
  }
  if (missing(predictors)) {
    stop("`predictors` is required: supply the predictor column name(s).", call. = FALSE)
  }
  if (missing(random_intercept)) {
    stop("`random_intercept` is required: supply the grouping column for the random intercept.", call. = FALSE)
  }

  # -- Validate inputs -----------------------------------------------------------
  validate_dataframe(data, name = "data", allow_zero_rows = FALSE)
  validate_required_columns(data, outcome,          name = "data")
  validate_required_columns(data, predictors,       name = "data")
  validate_required_columns(data, random_intercept, name = "data")
  .mc_guard_cluster_id(data, random_intercept)

  if (!is.character(outcome) || length(outcome) != 1L) {
    stop("`outcome` must be a single column name.", call. = FALSE)
  }
  if (!is.numeric(data[[outcome]])) {
    stop(sprintf("`%s` must be numeric (count of days).", outcome), call. = FALSE)
  }
  validate_outcome_finite(data[[outcome]], outcome)
  if (any(data[[outcome]] < 0, na.rm = TRUE)) {
    stop(sprintf("`%s` contains negative values; Poisson requires counts >= 0.", outcome),
         call. = FALSE)
  }
  warn_non_integer_counts(data[[outcome]], outcome, strict = strict_counts)
  if (!is.character(random_intercept) || length(random_intercept) != 1L) {
    stop("`random_intercept` must be a single column name.", call. = FALSE)
  }
  if (!is.numeric(conf_level) || length(conf_level) != 1L ||
      conf_level <= 0 || conf_level >= 1) {
    stop("`conf_level` must be a single number strictly between 0 and 1.", call. = FALSE)
  }
  if (!is.null(offset_col)) {
    validate_required_columns(data, offset_col, name = "data")
    if (!is.numeric(data[[offset_col]])) {
      stop(sprintf("`%s` (offset_col) must be numeric.", offset_col), call. = FALSE)
    }
    # NaN is checked on the supplied column, because complete.cases() cannot
    # tell it from NA and an invalid exposure would otherwise be swept into
    # the missing-data count. Positivity is checked on the cohort below, so
    # that a row excluded for an unrelated reason cannot abort the analysis.
    validate_log_offset(data[[offset_col]], offset_col,
                        check_positive = FALSE)
  }

  # `subset` and `na.action` would let the engine fit a different cohort than
  # the one reported, which assert_model_cohort() then refuses. Refuse them
  # by name instead, with a message that says what to do.
  .mc_reject_cohort_altering_args(list(...), "mysterycall_poisson_model")

  # Decompose any interaction/formula terms to actual column names for complete-case filtering
  decomposed_predictors <- unique(unlist(lapply(predictors, function(term) {
    if (grepl("[:\\*\\+\\|\\(\\)]", term)) {
      tryCatch(all.vars(stats::as.formula(paste("~", term))), error = function(e) term)
    } else {
      term
    }
  })))
  model_cols <- unique(c(outcome, decomposed_predictors, random_intercept, offset_col))
  n_before   <- nrow(data)
  cc_mask    <- stats::complete.cases(data[, model_cols, drop = FALSE])
  data_cc    <- data[cc_mask, , drop = FALSE]
  n_dropped  <- n_before - nrow(data_cc)

  if (n_dropped > 0L) {
    message(sprintf(
      "%d row(s) with missing values excluded (%.1f%% of data).",
      n_dropped, n_dropped / n_before * 100
    ))
  }
  if (!nrow(data_cc)) {
    stop("No complete cases remain after removing rows with missing values.", call. = FALSE)
  }

  n_zeros <- sum(data_cc[[outcome]] == 0L, na.rm = TRUE)
  if (n_zeros > 0L) {
    message(sprintf(
      "%d row(s) have %s = 0 (same-day appointments). Poisson handles zeros; verify these are intentional.",
      n_zeros, outcome
    ))
  }

  # -- Degrees-of-freedom check ------------------------------------------------
  est_df <- 1L  # intercept
  for (.pred in predictors) {
    .x <- data_cc[[.pred]]
    if (is.factor(.x) || is.character(.x)) {
      est_df <- est_df + length(unique(.x[!is.na(.x)])) - 1L
    } else {
      est_df <- est_df + 1L
    }
  }
  epv <- nrow(data_cc) / est_df
  if (epv < 5) {
    warning(sprintf(
      "Very low events-per-variable ratio: %d observations / %d model parameters = %.1f obs/param. Model estimates will be unreliable. Remove predictors or collect more data.",
      nrow(data_cc), est_df, epv
    ), call. = FALSE)
  } else if (epv < 10) {
    warning(sprintf(
      "Low events-per-variable ratio: %d observations / %d model parameters = %.1f obs/param. Convention recommends >=10 per parameter. Consider removing low-priority predictors.",
      nrow(data_cc), est_df, epv
    ), call. = FALSE)
  }

  if (!is.null(offset_col)) {
    validate_log_offset(data_cc[[offset_col]], offset_col,
                        row_ids = which(cc_mask))
  }

  # -- Reference levels for factor/character predictors -------------------------
  factor_refs <- Filter(Negate(is.null), lapply(
    setNames(predictors, predictors),
    function(pred) {
      x <- data_cc[[pred]]
      if (is.factor(x))    return(levels(x)[[1L]])
      if (is.character(x)) return(sort(unique(x[!is.na(x)]), method = "radix")[[1L]])
      NULL
    }
  ))

  # -- Build formula -------------------------------------------------------------
  fixed_part  <- paste(predictors, collapse = " + ")
  random_part <- sprintf("(1 | %s)", random_intercept)
  offset_part <- if (!is.null(offset_col)) {
    sprintf(" + offset(log(%s))", offset_col)
  } else {
    ""
  }

  formula_str   <- sprintf("%s ~ %s + %s%s",
                           outcome, fixed_part, random_part, offset_part)
  model_formula <- stats::as.formula(formula_str)

  message(sprintf("Fitting Poisson GLMER: %s", deparse(model_formula)))

  # -- Fit -----------------------------------------------------------------------
  warnings_captured <- character(0L)

  model <- tryCatch(
    withCallingHandlers(
      lme4::glmer(
        formula = model_formula,
        data    = data_cc,
        family  = stats::poisson(link = "log"),
        nAGQ    = nAGQ,
        ...
      ),
      warning = function(w) {
        warnings_captured <<- c(warnings_captured, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    ),
    error = function(e) {
      stop(sprintf("glmer() failed to fit: %s", e$message), call. = FALSE)
    }
  )

  # The engine applies its own na.action, so confirm it used the cohort we
  # filtered rather than silently estimating on fewer rows.
  assert_model_cohort(model, nrow(data_cc), "mysterycall_poisson_model")

  # -- Convergence / singularity -------------------------------------------------
  # `converged` reports the optimizer only. A warning about something else --
  # a non-integer outcome, say -- is a data problem, not an optimizer
  # failure, and previously any warning at all set this flag to FALSE.
  # Singularity is reported separately in `$singular`, and every captured
  # warning is kept in `$fit_warnings`.
  # lme4 writes "boundary (singular) fit" into this same slot, so the
  # messages are filtered on the convergence pattern rather than merely
  # tested for emptiness: a singular fit whose optimizer returned code 0 has
  # converged, and singularity is reported in `$singular` instead.
  conv_msgs    <- model@optinfo$conv$lme4$messages
  fit_warnings <- summarise_fit_warnings(warnings_captured)
  conv_pattern <- .mc_conv_warning_pattern()
  conv_warn    <- grepl(conv_pattern, fit_warnings, ignore.case = TRUE)
  conv_msg_bad <- grepl(conv_pattern, conv_msgs, ignore.case = TRUE)

  # The optimizer code is consulted directly as well as its warning text: a
  # user-supplied optimizer via control = glmerControl(optimizer = ) could
  # set a non-zero code without emitting a warning.
  opt_code    <- model@optinfo$conv$opt
  opt_ok      <- is.null(opt_code) || isTRUE(opt_code == 0L)
  is_singular <- lme4::isSingular(model)
  converged   <- opt_ok && !any(conv_msg_bad) && !any(conv_warn)

  if (!converged) {
    all_msgs <- c(conv_msgs[conv_msg_bad], fit_warnings[conv_warn])
    message(sprintf(
      "Convergence issues detected:\n  %s\nConsider simplifying predictors or using nAGQ = 1.",
      paste(all_msgs, collapse = "\n  ")
    ))
  }
  if (length(fit_warnings[!conv_warn])) {
    message(sprintf(
      "Fitting warning(s) unrelated to convergence:\n  %s",
      paste(fit_warnings[!conv_warn], collapse = "\n  ")
    ))
  }
  if (is_singular) {
    message(
      "Singular fit: random-intercept variance is ~0. The physician-level random effect explains little variation."
    )
  }

  # -- IRR table -----------------------------------------------------------------
  z_crit <- stats::qnorm(1 - (1 - conf_level) / 2)
  fe     <- as.data.frame(coef(summary(model)))

  irr_table <- tibble::tibble(
    term        = rownames(fe),
    estimate    = fe$Estimate,
    se          = fe[["Std. Error"]],
    z_value     = fe[["z value"]],
    p_value     = fe[["Pr(>|z|)"]],
    p_value_fmt = .fmt_model_pval(fe[["Pr(>|z|)"]]),
    irr         = exp(fe$Estimate),
    ci_lower    = exp(fe$Estimate - z_crit * fe[["Std. Error"]]),
    ci_upper    = exp(fe$Estimate + z_crit * fe[["Std. Error"]])
  )

  # -- Random effects and overdispersion -----------------------------------------
  re_df <- as.data.frame(lme4::VarCorr(model))

  pearson_resid  <- stats::residuals(model, type = "pearson")
  n_pearson_na   <- sum(!is.finite(pearson_resid))
  pearson_chisq  <- sum(pearson_resid^2, na.rm = TRUE)
  n_fixed        <- length(lme4::fixef(model))
  df_resid       <- nrow(data_cc) - n_fixed
  df_used        <- max(df_resid, 1L)

  # If no residual could be computed, na.rm = TRUE would sum to zero and the
  # object would report a dispersion of exactly 0 -- read as extreme
  # underdispersion. Report it as unknown instead.
  overdispersion <- .mc_dispersion_ratio(
    pearson_chisq, df_used, n_pearson_na, length(pearson_resid)
  )
  if (n_pearson_na > 0L) {
    message(sprintf(
      "%d of %d Pearson residual(s) are not finite; the dispersion statistic is unreliable.",
      n_pearson_na, length(pearson_resid)
    ))
  }

  dispersion_details <- .mc_dispersion_details(
    method        = "Pearson chi-square / (n - p_fixed)",
    formula       = paste0("sum(residuals(model, type = 'pearson')^2) / ",
                           "(n - length(lme4::fixef(model)))"),
    pearson_chisq = pearson_chisq,
    df            = df_used,
    n             = nrow(data_cc),
    n_parameters  = n_fixed,
    n_pearson_na  = n_pearson_na,
    df_engine     = tryCatch(
      as.numeric(stats::df.residual(model)),
      error = function(e) NA_real_
    )
  )

  if (!is.na(overdispersion) &&
      overdispersion > mysterycall_overdispersion_threshold()) {
    warning(sprintf(
      "Overdispersion detected (phi = %.2f > %.2f). Standard errors may be underestimated. Consider a negative binomial model.",
      overdispersion, mysterycall_overdispersion_threshold()
    ), call. = FALSE)
  }

  n_clusters <- lme4::ngrps(model)[[random_intercept]]

  message(sprintf(
    "Model fitted: n=%d, physicians=%d, AIC=%.1f, overdispersion=%.2f",
    nrow(data_cc), n_clusters, AIC(model), overdispersion
  ))

  structure(
    list(
      model          = model,
      irr_table      = irr_table,
      random_effects = re_df,
      factor_refs    = factor_refs,
      formula        = model_formula,
      conf_level     = conf_level,
      n              = nrow(data_cc),
      n_dropped      = n_dropped,
      n_clusters     = n_clusters,
      overdispersion = overdispersion,
      dispersion_details = dispersion_details,
      fit_warnings   = fit_warnings,
      convergence    = list(
        converged = converged,
        singular  = is_singular,
        messages  = c(conv_msgs, fit_warnings)
      ),
      aic = AIC(model),
      bic = BIC(model)
    ),
    class = "mysterycall_poisson_model"
  )
}

#' Print method for mysterycall_poisson_model objects
#'
#' Displays a formatted console summary of the fitted model: sample size,
#' number of physicians, AIC/BIC, any convergence warnings, reference levels
#' for each factor, and a fixed-effects table with incidence rate ratios (IRR),
#' Wald 95% CIs, and p-values.
#'
#' @param x A `mysterycall_poisson_model` object.
#' @param digits Integer. Decimal places for coefficient display. Default `3`.
#' @param ... Ignored.
#' @return `invisible(x)` (the original model list, returned silently so
#'   the print method can be used in pipes without printing twice).
#' @seealso [mysterycall_poisson_model()] which produces this object;
#'   [mysterycall_irr_plot()] to visualize the same IRR estimates.
#' @family outcomes
#' @export
#' @examples
#' \donttest{
#' fake <- structure(list(
#'   n = 120L, n_clusters = 40L, aic = 234.5, bic = 245.1,
#'   n_dropped = 0L,
#'   convergence = list(converged = TRUE, singular = FALSE),
#'   overdispersion = 1.1,
#'   factor_refs = list(),
#'   irr_table = data.frame(
#'     term = "scenarioB", irr = 1.5, ci_lower = 1.1, ci_upper = 2.0,
#'     p_value_fmt = "0.009", se = 0.15, z_value = 2.6, p_value = 0.009,
#'     stringsAsFactors = FALSE
#'   ),
#'   random_effects = data.frame(
#'     grp = "practice", vcov = 0.05, sdcor = 0.22,
#'     stringsAsFactors = FALSE
#'   )
#' ), class = "mysterycall_poisson_model")
#' print(fake)
#' }
print.mysterycall_poisson_model <- function(x, digits = 3, ...) {
  cat(sprintf(
    "Poisson GLMER  n = %d  physicians = %d  AIC = %.1f  BIC = %.1f\n",
    x$n, x$n_clusters, x$aic, x$bic
  ))
  if (x$n_dropped > 0L) {
    cat(sprintf("  (%d row(s) excluded for missing values)\n", x$n_dropped))
  }

  flags <- character(0L)
  if (!x$convergence$converged) flags <- c(flags, "convergence warnings")
  if (x$convergence$singular)   flags <- c(flags, "singular fit")
  if (x$overdispersion > mysterycall_overdispersion_threshold())
    flags <- c(flags, sprintf("overdispersion phi=%.2f", x$overdispersion))
  if (length(flags)) cat(sprintf("  Warning: %s\n", paste(flags, collapse = "; ")))

  if (length(x$factor_refs)) {
    refs <- paste(sprintf("%s='%s'", names(x$factor_refs), unlist(x$factor_refs)),
                  collapse = ", ")
    cat(sprintf("  Reference levels: %s\n", refs))
  }

  cat("\nFixed effects (IRR with Wald CI):\n")
  tbl <- x$irr_table[, c("term", "irr", "ci_lower", "ci_upper", "p_value_fmt")]
  tbl$irr      <- round(tbl$irr,      digits)
  tbl$ci_lower <- round(tbl$ci_lower, digits)
  tbl$ci_upper <- round(tbl$ci_upper, digits)
  print(as.data.frame(tbl))

  re <- x$random_effects[x$random_effects$grp != "Residual", , drop = FALSE]
  if (nrow(re)) {
    cat(sprintf("\nRandom intercept (%s):  variance = %.4f  SD = %.4f\n",
                re$grp[[1L]], re$vcov[[1L]], re$sdcor[[1L]]))
  }

  invisible(x)
}


#' Tidy method for mysterycall_poisson_model objects
#'
#' Returns a broom-compatible tibble of fixed-effect incidence rate ratios
#' (IRR) with Wald 95% CIs and p-values. Column names follow broom
#' conventions so the result integrates with tidy workflows.
#'
#' @param x A `mysterycall_poisson_model` object returned by
#'   [mysterycall_poisson_model()].
#' @param ... Ignored; present for S3 consistency.
#'
#' @return A [tibble::tibble()] with one row per fixed-effect term and columns:
#' \describe{
#'   \item{`term`}{Coefficient name.}
#'   \item{`estimate`}{IRR (incidence rate ratio) on the exponentiated scale.}
#'   \item{`std.error`}{Standard error of the *log*-IRR.}
#'   \item{`statistic`}{z-statistic.}
#'   \item{`p.value`}{Two-tailed Wald p-value.}
#'   \item{`conf.low`}{Lower bound of 95% Wald CI for IRR.}
#'   \item{`conf.high`}{Upper bound of 95% Wald CI for IRR.}
#' }
#'
#' @family outcomes
#' @method tidy mysterycall_poisson_model
#' @export
#' @examples
#' \donttest{
#' fake_fit <- structure(
#'   list(irr_table = data.frame(
#'     term = "scenarioB", irr = 1.5, se = 0.15,
#'     z_value = 2.6, p_value = 0.009,
#'     ci_lower = 1.1, ci_upper = 2.0,
#'     stringsAsFactors = FALSE
#'   )),
#'   class = "mysterycall_poisson_model"
#' )
#' generics::tidy(fake_fit)
#' }
tidy.mysterycall_poisson_model <- function(x, ...) {
  tbl <- x$irr_table
  tibble::tibble(
    term      = tbl$term,
    estimate  = tbl$irr,
    std.error = tbl$se,
    statistic = tbl$z_value,
    p.value   = tbl$p_value,
    conf.low  = tbl$ci_lower,
    conf.high = tbl$ci_upper
  )
}
