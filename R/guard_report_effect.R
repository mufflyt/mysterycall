#' Report one model effect, with every number taken from the fitted model
#'
#' Effect sizes typed into a manuscript by hand drift from the model that
#' produced them (an IRR typed as 0.336 when the model says 0.376), and a
#' confidence interval assembled from a different standard error, or from
#' `exp(SE)`, is simply wrong. This function takes the fitted model and a term
#' name, and nothing else numeric: the estimate, standard error, Wald
#' confidence interval and p-value all come from the same coefficient table.
#'
#' @param model A fitted `glm` (including `MASS::glm.nb`), `lme4` `glmerMod`
#'   or `lmerMod`, or `glmmTMB` model, or a package model object that holds
#'   one in `$model` (for example [mysterycall_nb_model()]). Numbers are
#'   refused.
#' @param term Character. A coefficient name. An exact match is used when
#'   there is one; otherwise a single coefficient starting with `term` (for
#'   example `"insurance"` for `"insuranceMedicaid"`). No match, or more than
#'   one partial match, is an error.
#' @param exponentiate Logical. Report `exp(estimate)` and the exponentiated
#'   interval bounds. The standard error is always reported on the link scale,
#'   never exponentiated. An identity-link model cannot be exponentiated.
#' @param conf_level Confidence level for the Wald interval. Default `0.95`.
#' @param digits Decimal places in `text`. Default `2`.
#' @param label Effect label in `text`. Default `NULL` picks `"IRR"` for log
#'   links, `"OR"` for logit links, and `"Estimate"` otherwise.
#' @param more,less Words for an exponentiated effect above or below 1 in
#'   `relative`. Defaults `"longer"` and `"shorter"` suit wait times.
#'
#' @return A one-row data frame with `term`, `label`, `estimate`, `std_error`
#'   (link scale), `conf_low`, `conf_high`, `p_value`, `conf_level`, `text`
#'   (for example `"IRR 1.46 (95% CI 1.21 to 1.76)"`) and `relative` (for
#'   example `"46% longer"`; `NA` when not exponentiated). For `lmerMod`,
#'   which reports no p-value, `p_value` is the two-sided normal (Wald) p.
#'
#' @export
#'
#' @examples
#' d <- data.frame(y = c(2, 3, 6, 8, 1, 9, 4, 7),
#'                 arm = rep(c("BCBS", "Medicaid"), 4))
#' fit <- glm(y ~ arm, family = poisson(), data = d)
#' mysterycall_report_effect(fit, "armMedicaid")$text
mysterycall_report_effect <- function(model, term, exponentiate = TRUE,
                                      conf_level = 0.95, digits = 2L,
                                      label = NULL, more = "longer",
                                      less = "shorter") {
  if (is.numeric(model) || is.character(model))
    stop("`model` must be a fitted model object, not typed numbers.", call. = FALSE)
  if (is.list(model) && !is.null(model$model) && !inherits(model, c("glm", "glmmTMB")))
    model <- model$model
  checkmate::assert_string(term, min.chars = 1L)
  checkmate::assert_flag(exponentiate)
  checkmate::assert_number(conf_level, lower = 0.5, upper = 0.999)
  checkmate::assert_count(digits)
  checkmate::assert_string(label, null.ok = TRUE)

  if (inherits(model, "glmmTMB")) {
    tab <- summary(model)$coefficients$cond
    fam <- stats::family(model)
  } else if (inherits(model, c("glm", "merMod"))) {
    tab <- stats::coef(summary(model))
    fam <- if (inherits(model, "lmerMod")) stats::gaussian() else stats::family(model)
  } else {
    stop("Unsupported model class: ", paste(class(model), collapse = "/"),
         ". Supply a glm, lme4 or glmmTMB fit.", call. = FALSE)
  }

  nm <- rownames(tab)
  hit <- if (term %in% nm) term else nm[startsWith(nm, term)]
  if (!length(hit))
    stop(sprintf("Term '%s' is not in the model. Coefficients: %s.", term,
                 paste(nm, collapse = ", ")), call. = FALSE)
  if (length(hit) > 1L)
    stop(sprintf("Term '%s' matches several coefficients (%s); name one exactly.",
                 term, paste(hit, collapse = ", ")), call. = FALSE)

  est <- unname(tab[hit, 1L]); se <- unname(tab[hit, 2L])
  p <- if (ncol(tab) >= 4L) unname(tab[hit, 4L]) else 2 * stats::pnorm(-abs(est / se))
  z <- stats::qnorm(1 - (1 - conf_level) / 2)
  lo <- est - z * se; hi <- est + z * se

  link <- fam$link
  if (exponentiate && identical(link, "identity"))
    stop("The model uses an identity link; exponentiating its coefficient is not ",
         "a ratio. Use exponentiate = FALSE.", call. = FALSE)
  if (is.null(label)) {
    label <- if (!exponentiate) "Estimate"
      else if (identical(link, "log")) "IRR"
      else if (identical(link, "logit")) "OR"
      else "Ratio"
  }
  if (exponentiate) { est <- exp(est); lo <- exp(lo); hi <- exp(hi) }

  f <- function(v) formatC(v, format = "f", digits = digits)
  text <- sprintf("%s %s (%s%% CI %s to %s)", label, f(est),
                  formatC(100 * conf_level, format = "fg"), f(lo), f(hi))
  relative <- if (exponentiate) {
    pct <- round(100 * (est - 1))
    sprintf("%d%% %s", as.integer(abs(pct)), if (pct >= 0) more else less)
  } else NA_character_

  data.frame(term = hit, label = label, estimate = est, std_error = se,
             conf_low = lo, conf_high = hi, p_value = p, conf_level = conf_level,
             text = text, relative = relative, stringsAsFactors = FALSE)
}
