#' Scan predictors for outcome leakage
#'
#' Flags predictors that duplicate or deterministically encode a binary
#' outcome. A model given such a predictor reports near-perfect fit, which
#' reads as success. Four patterns are checked, on rows where the outcome is
#' observed:
#'
#' * `"copy_of_outcome"`: the predictor takes exactly two observed values and
#'   is the outcome up to recoding (including its complement, or `"Yes"`/`"No"`
#'   for `1`/`0`).
#' * `"missingness_encodes_outcome"`: the predictor is missing exactly when the
#'   outcome is one class, for example `appointment_date` recorded only when
#'   an appointment was obtained.
#' * `"perfect_separation"`: every observed level of a categorical predictor
#'   falls in one outcome class (at least one level must hold two or more rows,
#'   so a unique-per-row id is not reported), or a numeric predictor has a
#'   threshold with every event on one side.
#'
#' A predictor is only judged when at least `min_n` rows have both values
#' observed and both outcome classes occur. Perfect separation in a small
#' cohort can be chance rather than leakage, and no comparison of columns can
#' tell whether a predictor was measured after the outcome: treat every row
#' as something to check, not proof.
#'
#' @param data A data frame.
#' @param outcome Name of the binary outcome column: logical, numeric 0/1, or
#'   a factor or character with exactly two observed values (the second
#'   sorted value, or second factor level, is the event).
#' @param predictors Character vector of predictor columns. `NULL` scans every
#'   column except `outcome`.
#' @param min_n Fewest rows with both values observed for a predictor to be
#'   judged. Default `10`.
#'
#' @return A data frame with columns `variable` and `reason`, one row per
#'   finding (zero rows when nothing is flagged).
#' @examples
#' d <- data.frame(
#'   got_appt  = rep(c(1, 0), 10),
#'   appt_date = rep(c("2026-01-05", NA), 10),
#'   insurance = rep(c("Medicaid", "Medicaid", "Private", "Private"), 5)
#' )
#' mysterycall_leakage_scan(d, "got_appt")
#' @seealso [mysterycall_logistic_model()], which runs this scan.
#' @export
mysterycall_leakage_scan <- function(data, outcome, predictors = NULL, min_n = 10L) {
  checkmate::assert_data_frame(data)
  checkmate::assert_string(outcome)
  checkmate::assert_choice(outcome, names(data))
  checkmate::assert_character(predictors, any.missing = FALSE, null.ok = TRUE)
  checkmate::assert_count(min_n, positive = TRUE)
  if (is.null(predictors)) predictors <- setdiff(names(data), outcome)
  checkmate::assert_subset(predictors, names(data))
  predictors <- setdiff(predictors, outcome)

  y <- .mc_binary_outcome(data[[outcome]], outcome)
  found <- list()
  add <- function(v, r) found[[length(found) + 1L]] <<- c(v, r)

  for (v in predictors) {
    x <- data[[v]]
    if (is.list(x)) next
    obs_y <- !is.na(y)
    yy <- y[obs_y]
    xx <- x[obs_y]
    if (length(unique(yy)) < 2L) next

    miss <- is.na(xx)
    if (sum(obs_y) >= min_n && any(miss) && !all(miss) &&
        (all(miss == (yy == 1L)) || all(miss == (yy == 0L)))) {
      add(v, "missingness_encodes_outcome")
    }

    both <- !miss
    if (sum(both) < min_n) next
    xb <- xx[both]
    yb <- yy[both]
    if (length(unique(yb)) < 2L) next

    key <- as.character(xb)
    pure <- all(tapply(yb, key, function(z) length(unique(z)) == 1L))
    if (pure && length(unique(key)) == 2L) {
      add(v, "copy_of_outcome")
    } else if (is.numeric(xb) && !is.factor(xb)) {
      lo <- xb[yb == 0L]; hi <- xb[yb == 1L]
      if (max(lo) < min(hi) || max(hi) < min(lo)) add(v, "perfect_separation")
    } else if (pure && any(table(key) >= 2L)) {
      add(v, "perfect_separation")
    }
  }
  if (!length(found)) {
    return(data.frame(variable = character(0), reason = character(0)))
  }
  m <- do.call(rbind, found)
  data.frame(variable = m[, 1], reason = m[, 2], row.names = NULL)
}

# 0/1 integer version of a binary outcome; errors when it is not binary.
.mc_binary_outcome <- function(y, name) {
  if (is.logical(y)) return(as.integer(y))
  if (is.numeric(y) && !is.factor(y)) {
    if (!all(y[!is.na(y)] %in% c(0, 1))) {
      stop(sprintf("Outcome `%s` must be binary (0/1, logical, or two values).", name),
           call. = FALSE)
    }
    return(as.integer(y))
  }
  lv <- if (is.factor(y)) levels(droplevels(y)) else sort(unique(as.character(y[!is.na(y)])))
  if (length(lv) > 2L) {
    stop(sprintf("Outcome `%s` must be binary (0/1, logical, or two values).", name),
         call. = FALSE)
  }
  as.integer(match(as.character(y), lv)) - 1L
}

# Warn (never error) when a model's binary outcome may be leaked by a predictor.
.mc_warn_leakage <- function(data, outcome, predictors, fn) {
  y <- data[[outcome]]
  vals <- unique(y[!is.na(y)])
  if (!(is.logical(y) || (is.numeric(y) && all(vals %in% c(0, 1))))) return(invisible(NULL))
  preds <- intersect(predictors, names(data))
  found <- mysterycall_leakage_scan(data, outcome, preds)
  if (nrow(found)) {
    warning(sprintf(paste0("%s: possible outcome leakage in %s. Check when each was ",
                           "measured relative to `%s`; set leakage_check = FALSE to ",
                           "silence after checking."),
                    fn, paste0("`", found$variable, "` (", found$reason, ")", collapse = ", "),
                    outcome), call. = FALSE)
  }
  invisible(found)
}
