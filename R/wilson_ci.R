#' Wilson score confidence interval for a binomial proportion
#'
#' Vectorized Wilson score interval (no continuity correction). Unlike the
#' Wald interval it stays inside `[0, 1]` and keeps sensible coverage at
#' proportions near 0 or 1 and at small `n`, which is the usual situation for
#' per-stratum acceptance rates in a mystery-caller study.
#'
#' `x` and `n` are recycled to a common length (each must have length 1 or
#' the common length). A row with `n = 0` has no defined proportion and is
#' returned with `proportion`, `lower` and `upper` all `NA` rather than raising
#' an error, so a table of strata can include empty cells. An `NA` in `x` or
#' `n` likewise gives an `NA` row. Values are not rounded; the bounds are
#' exactly 0 when `x = 0` and exactly 1 when `x = n`.
#'
#' @param x Number of successes. Whole, non-negative numbers; `NA` allowed.
#' @param n Number of trials. Whole, non-negative numbers, each `>= x`; `NA`
#'   allowed.
#' @param conf_level Confidence level, a single number strictly between 0 and
#'   1. Default `0.95`.
#'
#' @return A data frame with one row per element and columns `x`, `n`,
#'   `proportion` (`x / n`), `lower` and `upper`.
#' @examples
#' mysterycall_wilson_ci(c(0, 12, 40), c(10, 40, 40))
#' mysterycall_wilson_ci(0, 0)   # empty cell -> NA row
#' @seealso [mysterycall_bootstrap_ci()] for resampling intervals.
#' @export
mysterycall_wilson_ci <- function(x, n, conf_level = 0.95) {
  checkmate::assert_integerish(x, lower = 0, any.missing = TRUE)
  checkmate::assert_integerish(n, lower = 0, any.missing = TRUE)
  checkmate::assert_number(conf_level, lower = 0, upper = 1, finite = TRUE)
  if (conf_level <= 0 || conf_level >= 1) {
    stop("`conf_level` must be strictly between 0 and 1.", call. = FALSE)
  }
  len <- max(length(x), length(n))
  if (min(length(x), length(n)) == 0L) len <- 0L
  if (!length(x) %in% c(1L, len) || !length(n) %in% c(1L, len)) {
    stop("`x` and `n` must have the same length, or one of them length 1.",
         call. = FALSE)
  }
  x <- rep_len(as.numeric(x), len)
  n <- rep_len(as.numeric(n), len)
  if (any(x > n, na.rm = TRUE)) {
    stop("`x` must not exceed `n` (elements ",
         paste(which(x > n), collapse = ", "), ").", call. = FALSE)
  }

  z <- stats::qnorm(1 - (1 - conf_level) / 2)
  ok <- !is.na(x) & !is.na(n) & n > 0
  phat <- ifelse(ok, x / n, NA_real_)
  lower <- upper <- rep(NA_real_, len)
  if (any(ok)) {
    p <- phat[ok]; m <- n[ok]
    denom <- 1 + z^2 / m
    centre <- (p + z^2 / (2 * m)) / denom
    half <- (z * sqrt(p * (1 - p) / m + z^2 / (4 * m^2))) / denom
    # The closed form leaves ~1e-17 of rounding at x = 0 and x = n, where the
    # exact bounds are 0 and 1.
    lower[ok] <- ifelse(x[ok] == 0, 0, pmax(0, centre - half))
    upper[ok] <- ifelse(x[ok] == m, 1, pmin(1, centre + half))
  }
  data.frame(x = x, n = n, proportion = phat, lower = lower, upper = upper)
}
