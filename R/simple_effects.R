#' Simple effects with a multiplicity adjustment across the whole family
#'
#' Contrasts the levels of `specs` within each level of `by` (for example,
#' Medicaid versus commercial within each clinical scenario) and adjusts the
#' P values across **all** of those contrasts together.
#'
#' `emmeans::contrast(..., by = "scenario", adjust = "bonferroni")` adjusts
#' within each `by` group. When each group holds a single contrast, the
#' multiplier is 1 and nothing is adjusted, although the output still reads
#' "Bonferroni". This function always adjusts over the full family and reports
#' the raw and adjusted P values side by side, so a label cannot claim an
#' adjustment that did not happen.
#'
#' @param model A fitted model supported by emmeans (for example glmmTMB).
#' @param specs Character. The factor whose levels are contrasted.
#' @param by Character. The factor within whose levels the contrasts are made.
#' @param adjust Character. Any method accepted by [stats::p.adjust()].
#' @param type Passed to emmeans; `"response"` gives ratios for log-link models.
#' @param method Contrast method passed to [emmeans::contrast()].
#'
#' @return A data frame with one row per contrast: `by` level, `contrast`,
#'   `estimate` (a ratio when `type = "response"` on a log or logit link),
#'   `lower_ci`/`upper_ci` (unadjusted 95%), `lower_ci_adj`/`upper_ci_adj`
#'   (adjusted for the family), `p_raw`, `p_adjusted`, `family_size`, `adjust`.
#'
#' @examples
#' \dontrun{
#' fit <- glmmTMB::glmmTMB(days ~ insurance * scenario + (1 | npi),
#'                         data = calls, family = glmmTMB::nbinom2)
#' mysterycall_simple_effects(fit, specs = "insurance", by = "scenario")
#' }
#' @family modeling
#' @export
mysterycall_simple_effects <- function(model, specs, by, adjust = "bonferroni",
                                       type = "response", method = "revpairwise") {
  if (!requireNamespace("emmeans", quietly = TRUE))
    stop("mysterycall_simple_effects() needs the emmeans package.", call. = FALSE)
  checkmate::assert_string(specs)
  checkmate::assert_string(by)
  adjust <- match.arg(adjust, stats::p.adjust.methods)

  emm <- emmeans::emmeans(model, specs = specs, by = by)
  ct  <- emmeans::contrast(emm, method = method, adjust = "none")
  raw <- as.data.frame(summary(ct, infer = c(TRUE, TRUE), type = type, adjust = "none"))
  # by = NULL makes emmeans treat every by-group's contrast as one family.
  fam <- as.data.frame(summary(ct, by = NULL, infer = c(TRUE, TRUE), type = type,
                               adjust = adjust))

  est <- intersect(c("ratio", "odds.ratio", "estimate"), names(raw))[1]
  lo  <- intersect(c("lower.CL", "asymp.LCL"), names(raw))[1]
  hi  <- intersect(c("upper.CL", "asymp.UCL"), names(raw))[1]
  n   <- nrow(raw)
  out <- data.frame(
    by           = as.character(raw[[by]]),
    contrast     = as.character(raw$contrast),
    estimate     = raw[[est]],
    lower_ci     = raw[[lo]],
    upper_ci     = raw[[hi]],
    lower_ci_adj = fam[[lo]],
    upper_ci_adj = fam[[hi]],
    p_raw        = raw$p.value,
    p_adjusted   = stats::p.adjust(raw$p.value, method = adjust, n = n),
    family_size  = n,
    adjust       = adjust,
    stringsAsFactors = FALSE
  )
  names(out)[1] <- by
  out
}
