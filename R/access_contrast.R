#' Paired contrast in cumulative appointment access by a horizon
#'
#' Kaplan-Meier cumulative probability of an offered appointment by `horizon`
#' in each of two arms, their difference (second arm minus first), and a
#' percentile CI from resampling matched pairs with replacement. A call with
#' no offer is censored at its follow-up time; an offer after the horizon is
#' not counted as access by the horizon. Neither is ever turned into an event.
#'
#' @param data A data frame, one row per call.
#' @param time_col Character. Non-negative time to offer or censoring.
#' @param event_col Character. Logical or 0/1: was an appointment offered.
#' @param arm_col Character. Arm column with exactly two values; the first
#'   factor level (or first sorted value) is the reference arm.
#' @param pair_col Character. Matched-pair identifier, the resampling unit.
#' @param horizon Positive number, in `horizon_unit`.
#' @param horizon_unit Must be stated: `"business_days"` or `"calendar_days"`.
#'   It is not converted; it records what `time_col` and `horizon` measure.
#' @param B Integer. Pair-bootstrap replicates.
#' @param seed Optional integer. Seeds the bootstrap locally; the caller's RNG
#'   state is left unchanged.
#'
#' @return A one-row data frame: `arm1`, `arm2`, `access_arm1`, `access_arm2`,
#'   `difference`, `conf_low`, `conf_high`, `horizon`, `horizon_unit`,
#'   `n_pairs`, `B`, `n_boot_ok`.
#' @examples
#' set.seed(2)
#' d <- data.frame(pair = rep(1:30, each = 2), arm = rep(c("ctrl", "pe"), 30))
#' d$days <- rpois(60, ifelse(d$arm == "pe", 25, 15))
#' d$offered <- rbinom(60, 1, 0.8)
#' mysterycall_access_contrast(d, "days", "offered", "arm", "pair", horizon = 20,
#'                             horizon_unit = "business_days", B = 200, seed = 1)
#' @export
mysterycall_access_contrast <- function(data, time_col, event_col, arm_col, pair_col,
                                        horizon,
                                        horizon_unit = c("business_days", "calendar_days"),
                                        B = 1000, seed = NULL) {
  if (missing(horizon_unit)) {
    stop("State `horizon_unit` (\"business_days\" or \"calendar_days\").", call. = FALSE)
  }
  horizon_unit <- match.arg(horizon_unit)
  checkmate::assert_data_frame(data, min.rows = 2)
  checkmate::assert_names(names(data), must.include = c(time_col, event_col, arm_col, pair_col))
  checkmate::assert_number(horizon, lower = 0, finite = TRUE)
  checkmate::assert_count(B)
  checkmate::assert_int(seed, null.ok = TRUE)
  time <- data[[time_col]]
  ev <- data[[event_col]]
  if (!is.numeric(time) || anyNA(time) || any(time < 0)) {
    stop("`", time_col, "` must be numeric, non-negative and complete.", call. = FALSE)
  }
  if (is.numeric(ev) && all(ev %in% c(0, 1))) ev <- ev == 1
  if (!is.logical(ev) || anyNA(ev)) stop("`", event_col, "` must be logical or 0/1 with no NA.", call. = FALSE)
  arm <- data[[arm_col]]
  lev <- if (is.factor(arm)) levels(droplevels(arm)) else sort(unique(as.character(arm)))
  if (anyNA(arm) || length(lev) != 2L) stop("`", arm_col, "` must have exactly two values and no NA.", call. = FALSE)
  arm <- as.character(arm)
  pair <- as.character(data[[pair_col]])
  if (anyNA(pair)) stop("`", pair_col, "` has missing values.", call. = FALSE)

  est <- function(i) {
    a <- vapply(lev, function(l) {
      j <- i[arm[i] == l]
      if (length(j) == 0L) NA_real_ else .mc_km_access(time[j], ev[j], horizon)
    }, numeric(1))
    c(a, a[2] - a[1])
  }
  point <- est(seq_len(nrow(data)))
  pairs <- unique(pair)
  boot <- numeric(0)
  if (B > 0L) {
    if (!is.null(seed)) withr::local_seed(seed)
    idx <- split(seq_len(nrow(data)), pair)
    boot <- vapply(seq_len(B), function(b) {
      est(unlist(idx[sample(pairs, length(pairs), replace = TRUE)], use.names = FALSE))[3]
    }, numeric(1))
  }
  ok <- boot[is.finite(boot)]
  q <- if (length(ok) >= 2L) stats::quantile(ok, c(0.025, 0.975), names = FALSE) else c(NA_real_, NA_real_)
  data.frame(arm1 = lev[1], arm2 = lev[2], access_arm1 = point[1], access_arm2 = point[2],
             difference = point[3], conf_low = q[1], conf_high = q[2], horizon = horizon,
             horizon_unit = horizon_unit, n_pairs = length(pairs), B = B, n_boot_ok = length(ok),
             row.names = NULL)
}

# Kaplan-Meier 1 - S(horizon). Censored records stay at risk at their own time (events first).
.mc_km_access <- function(time, event, horizon) {
  ts <- sort(unique(time[event & time <= horizon]))
  s <- 1
  for (t in ts) s <- s * (1 - sum(event & time == t) / sum(time >= t))
  1 - s
}
