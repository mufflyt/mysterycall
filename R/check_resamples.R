#' Check that enough bootstrap or simulation replicates succeeded
#'
#' Resampling loops usually skip replicates whose model fails to fit. A
#' percentile interval built from the survivors describes only the resamples
#' where the model happened to converge, so a low success rate should be seen
#' before the interval is reported. This refuses impossible counts and warns
#' (or, with `strict = TRUE`, errors) when the share of successful replicates
#' is below `min_fraction`.
#'
#' @param n_requested Number of replicates attempted: one whole number `>= 1`.
#' @param n_success Number that succeeded: one whole number between 0 and
#'   `n_requested`.
#' @param min_fraction Lowest acceptable success fraction, in `[0, 1]`.
#'   Default `0.8`.
#' @param strict If `TRUE`, a low success fraction is an error instead of a
#'   warning. Default `FALSE`.
#'
#' @return Invisibly, the success fraction `n_success / n_requested`.
#' @examples
#' mysterycall_check_resamples(2000, 1985)
#' try(mysterycall_check_resamples(2000, 900, strict = TRUE))
#' @seealso [mysterycall_bootstrap_ci()], [mysterycall_cluster_resample()].
#' @export
mysterycall_check_resamples <- function(n_requested, n_success,
                                        min_fraction = 0.8, strict = FALSE) {
  checkmate::assert_count(n_requested, positive = TRUE)
  checkmate::assert_count(n_success)
  checkmate::assert_number(min_fraction, lower = 0, upper = 1)
  checkmate::assert_flag(strict)
  if (n_success > n_requested) {
    stop(sprintf("`n_success` (%s) exceeds `n_requested` (%s).",
                 format(n_success), format(n_requested)), call. = FALSE)
  }
  frac <- n_success / n_requested
  if (frac < min_fraction) {
    msg <- sprintf(paste0("Only %s of %s resamples succeeded (%.1f%%, below the ",
                          "%.1f%% minimum); an interval from the survivors may ",
                          "not describe the full sampling distribution."),
                   format(n_success), format(n_requested), 100 * frac,
                   100 * min_fraction)
    if (strict) stop(msg, call. = FALSE) else warning(msg, call. = FALSE)
  }
  invisible(frac)
}
