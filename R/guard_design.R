#' Is a two-arm comparison paired, independent, or mixed?
#'
#' Mystery-caller studies often call the same physician (or practice) under
#' every insurance arm. Those calls are paired, and an independent-samples
#' test (Welch t, chi-square, Fisher, Kruskal-Wallis, two-proportion z) treats
#' them as if they came from different physicians, which misstates the
#' standard error. This function reads the design off the data instead of
#' trusting the analyst to remember it.
#'
#' @param data A data frame, one row per call.
#' @param unit_col Character. Column identifying the unit that can be called
#'   more than once (physician NPI, practice ID).
#' @param arm_col Character. Column holding the arm (for example insurance).
#'
#' @return A list with `design` (`"paired"` when every unit appears in two or
#'   more arms, `"independent"` when every unit appears in exactly one arm,
#'   `"mixed"` otherwise), `n_units`, `n_multi_arm_units`,
#'   `n_single_arm_units`, `n_rows`, and `arms`. Rows with a missing unit or
#'   arm are not counted.
#'
#' @seealso [mysterycall_paired_acceptance_mcnemar()],
#'   [mysterycall_within_unit_difference()],
#'   [mysterycall_paired_wait_within_practice()] for paired analyses.
#' @export
#'
#' @examples
#' d <- data.frame(npi = rep(c("a", "b", "c"), each = 2),
#'                 insurance = rep(c("Medicaid", "BCBS"), 3))
#' mysterycall_check_design(d, "npi", "insurance")$design   # "paired"
mysterycall_check_design <- function(data, unit_col, arm_col) {
  checkmate::assert_data_frame(data)
  checkmate::assert_string(unit_col)
  checkmate::assert_string(arm_col)
  checkmate::assert_names(names(data), must.include = c(unit_col, arm_col))
  u <- as.character(data[[unit_col]]); a <- as.character(data[[arm_col]])
  ok <- !is.na(u) & nzchar(trimws(u)) & !is.na(a)
  n_arms <- tapply(a[ok], u[ok], function(v) length(unique(v)))
  n_multi <- sum(n_arms >= 2L); n_single <- sum(n_arms == 1L)
  design <- if (!length(n_arms)) "independent"
    else if (n_single == 0L) "paired"
    else if (n_multi == 0L) "independent"
    else "mixed"
  list(design = design, n_units = length(n_arms), n_multi_arm_units = n_multi,
       n_single_arm_units = n_single, n_rows = sum(ok),
       arms = sort(unique(a[ok])))
}

# Called by between-arm comparison helpers that run an independent-samples
# test. With a unit column, a paired or mixed design is an error.
.mc_refuse_paired <- function(data, unit_col, arm_col, fn, alternative) {
  if (is.null(unit_col)) return(invisible(NULL))
  d <- mysterycall_check_design(data, unit_col, arm_col)
  if (d$design != "independent") {
    stop(sprintf(paste0(
      "%s() runs an independent-samples test, but the design is %s: %d of %d ",
      "unit(s) in '%s' appear in more than one '%s' arm. Treating paired calls as ",
      "independent misstates the standard error. Use %s instead."),
      fn, d$design, d$n_multi_arm_units, d$n_units, unit_col, arm_col, alternative),
      call. = FALSE)
  }
  invisible(d)
}
