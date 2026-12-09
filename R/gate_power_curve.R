#' Refuse a power-curve table that is not internally consistent
#'
#' A power-curve table lists, per scenario, a number of matched pairs (or
#' sites), the physicians they imply, the calls those physicians receive, and
#' the simulated power. The counts are meant to multiply together, and power is
#' a probability. A row where they do not is a row where someone edited one
#' column (typically the pair count, to explore a new grid) without
#' regenerating the others, or where a simulation fit failed silently and left
#' `NA` or `NaN` behind. Either way the table would print a power figure for a
#' design nobody simulated.
#'
#' The gate errors (`"GATE FAILED (power curve)"`) when any row has:
#' * power that is missing, not finite, or outside `[0, 1]`;
#' * a pair, physician or call count that is missing, not finite, or negative;
#' * physicians not equal to `per_unit` times pairs;
#' * calls not equal to `arms` times physicians.
#'
#' It does not decide which denominator is scientifically right for a
#' scenario (all planned calls, or only those expected to reach a scheduler);
#' that is an estimand choice made by the caller. It only checks that the
#' denominator a row claims is the one its own columns imply.
#'
#' @param df Data frame, one row per scenario.
#' @param pairs_col,physicians_col,calls_col,power_col Column names.
#'   Defaults `"pairs"`, `"physicians"`, `"calls"`, `"power"`.
#' @param per_unit Physicians per pair (or per sampling unit). Default `2` for
#'   a matched-pair design with one physician in each arm.
#' @param arms Calls per physician, usually one per insurance arm. Default
#'   `2`.
#' @param tol Absolute tolerance for the count identities. Default `1e-8`.
#'
#' @return `df`, invisibly, when every row passes; otherwise an error naming
#'   the failing rows.
#' @export
#'
#' @examples
#' curve <- data.frame(pairs = c(100, 150, 200),
#'                     physicians = c(200, 300, 400),
#'                     calls = c(400, 600, 800),
#'                     power = c(0.52, 0.71, 0.84))
#' mysterycall_gate_power_curve(curve)
#'
#' curve$pairs[2] <- 175   # grid edited, derived columns not regenerated
#' try(mysterycall_gate_power_curve(curve))
mysterycall_gate_power_curve <- function(df, pairs_col = "pairs",
                                         physicians_col = "physicians",
                                         calls_col = "calls", power_col = "power",
                                         per_unit = 2, arms = 2, tol = 1e-8) {
  checkmate::assert_data_frame(df, min.rows = 1L)
  for (a in c(pairs_col, physicians_col, calls_col, power_col)) checkmate::assert_string(a)
  checkmate::assert_number(per_unit, lower = 1, finite = TRUE)
  checkmate::assert_number(arms, lower = 1, finite = TRUE)
  checkmate::assert_number(tol, lower = 0, finite = TRUE)
  need <- c(pairs_col, physicians_col, calls_col, power_col)
  miss <- setdiff(need, names(df))
  if (length(miss)) .mc_gate_fail("power curve", "missing column(s): ", paste(miss, collapse = ", "))

  num <- function(col) {
    v <- df[[col]]
    if (is.factor(v)) v <- as.character(v)
    suppressWarnings(as.numeric(v))
  }
  rows <- function(i) paste(utils::head(i, 10L), collapse = ", ")

  p <- num(power_col)
  bad <- which(!is.finite(p))
  if (length(bad)) {
    .mc_gate_fail("power curve", sprintf(
      "%d row(s) have missing or non-finite %s; row(s): %s. A silently failed fit looks ",
      length(bad), power_col, rows(bad)), "like a missing value here, not an error.")
  }
  bad <- which(p < 0 | p > 1)
  if (length(bad)) {
    .mc_gate_fail("power curve", sprintf("%d row(s) have %s outside [0, 1]; row(s): %s",
                                         length(bad), power_col, rows(bad)))
  }

  pairs <- num(pairs_col); phys <- num(physicians_col); calls <- num(calls_col)
  for (nm in c(pairs_col, physicians_col, calls_col)) {
    v <- num(nm)
    bad <- which(!is.finite(v) | v < 0)
    if (length(bad)) {
      .mc_gate_fail("power curve", sprintf(
        "%d row(s) have a missing, non-finite, or negative %s; row(s): %s",
        length(bad), nm, rows(bad)))
    }
  }
  bad <- which(abs(phys - per_unit * pairs) > tol)
  if (length(bad)) {
    .mc_gate_fail("power curve", sprintf("%d row(s): %s != %s x %s; row(s): %s",
                                         length(bad), physicians_col, format(per_unit),
                                         pairs_col, rows(bad)))
  }
  bad <- which(abs(calls - arms * phys) > tol)
  if (length(bad)) {
    .mc_gate_fail("power curve", sprintf("%d row(s): %s != %s x %s; row(s): %s",
                                         length(bad), calls_col, format(arms),
                                         physicians_col, rows(bad)))
  }
  invisible(df)
}
