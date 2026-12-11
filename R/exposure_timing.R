#' Check that exposure preceded the call in an exposure study
#'
#' In an exposure study (for example private-equity acquisition) a unit counts
#' as exposed only if it was exposed when it was called. This audits each unit:
#' an exposed unit must have an exposure date on or before its first call, and
#' a control unit must not have an exposure date on or before its last call
#' (that unit was already exposed when called and is a misclassified control).
#' Missing call dates are also flagged.
#'
#' @param data A data frame, one row per call.
#' @param unit_col Character. Unit identifier column (for example NPI).
#' @param arm_col Character. Arm column.
#' @param exposed_value The value of `arm_col` that marks exposed units.
#' @param exposure_date_col,call_date_col Character. Date columns (Date or
#'   year-month-day character). A control unit may have a missing exposure date.
#'
#' @return Invisibly, a data frame with one row per unit: `unit`, `exposed`,
#'   `exposure_date`, `first_call`, `last_call`, `problem` (`NA` when the unit
#'   passes). Errors, listing the units, when any unit fails.
#' @examples
#' d <- data.frame(npi = c("a", "b"), pe = c(1, 0),
#'                 acquired = as.Date(c("2025-01-01", NA)),
#'                 called = as.Date(c("2025-06-01", "2025-06-02")))
#' mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called")
#' @export
mysterycall_check_exposure_timing <- function(data, unit_col, arm_col, exposed_value,
                                              exposure_date_col, call_date_col) {
  checkmate::assert_data_frame(data, min.rows = 1)
  checkmate::assert_names(names(data),
                          must.include = c(unit_col, arm_col, exposure_date_col, call_date_col))
  checkmate::assert_atomic(exposed_value, len = 1, any.missing = FALSE)
  if (anyNA(data[[unit_col]])) stop("`", unit_col, "` has missing values.", call. = FALSE)
  if (anyNA(data[[arm_col]])) stop("`", arm_col, "` has missing values.", call. = FALSE)
  exp_date <- as.Date(data[[exposure_date_col]])
  call_date <- as.Date(data[[call_date_col]])
  exposed <- as.character(data[[arm_col]]) == as.character(exposed_value)
  units <- split(seq_len(nrow(data)), as.character(data[[unit_col]]))
  rows <- lapply(names(units), function(u) {
    i <- units[[u]]
    if (length(unique(exposed[i])) > 1L) {
      return(data.frame(unit = u, exposed = NA, exposure_date = as.Date(NA),
                        first_call = as.Date(NA), last_call = as.Date(NA),
                        problem = "unit appears in both arms"))
    }
    e <- unique(exp_date[i])
    is_exp <- exposed[i][1]
    first <- suppressWarnings(min(call_date[i], na.rm = TRUE))
    last <- suppressWarnings(max(call_date[i], na.rm = TRUE))
    problem <- if (length(e) > 1L) {
      "more than one exposure date"
    } else if (anyNA(call_date[i])) {
      "missing call date"
    } else if (is_exp && is.na(e)) {
      "exposed unit has no exposure date"
    } else if (is_exp && e > first) {
      "exposed unit exposed after its call"
    } else if (!is_exp && !is.na(e) && e <= last) {
      "control unit exposed on or before its call"
    } else {
      NA_character_
    }
    data.frame(unit = u, exposed = is_exp, exposure_date = e[1],
               first_call = first, last_call = last, problem = problem)
  })
  audit <- do.call(rbind, rows)
  bad <- audit[!is.na(audit$problem), , drop = FALSE]
  if (nrow(bad) > 0L) {
    stop(nrow(bad), " unit(s) fail the exposure-timing check:\n",
         paste0("  ", bad$unit, ": ", bad$problem, collapse = "\n"), call. = FALSE)
  }
  invisible(audit)
}
