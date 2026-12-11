#' Keep one primary call per unit and design cell
#'
#' Reduces a call log with repeat attempts to one row per `unit` x `cell`
#' (for example physician x insurance scenario) without losing cells whose
#' attempts all failed. With `rule = "first_valid"` a cell with at least one
#' valid (completed) call keeps its first valid call; a cell whose attempts
#' all failed keeps its first attempt, flagged `.failed_only = TRUE`. That row
#' is the cell's outcome ("not reached") and must stay in the analysis:
#' dropping failed-only cells removes exactly the units that were hardest to
#' reach and, in a paired design, silently unpairs the other arm. With
#' `rule = "first"` every cell keeps its first attempt whatever its validity.
#'
#' "First" means smallest `order_col` (ties and `order_col = NULL` fall back
#' to row order). Output rows follow the first appearance of each unit x cell
#' in `data`.
#'
#' @param data A data frame of call attempts.
#' @param unit Name of the unit id column (for example `"npi"`). No `NA`.
#' @param cell Name of the design-cell column (for example `"insurance"`).
#'   No `NA`.
#' @param valid_col Name of a logical column, `TRUE` for a valid (completed)
#'   call. No `NA`: decide whether an unknown call counts before calling.
#' @param order_col Optional name of a column giving attempt order (a date,
#'   time or attempt number). No `NA`.
#' @param rule `"first_valid"` (default) or `"first"`.
#'
#' @return The selected rows of `data` with row names reset and two added
#'   columns: `.n_attempts` (integer, attempts in the cell) and `.failed_only`
#'   (logical, `TRUE` when no attempt in the cell was valid). Never fewer rows
#'   than distinct unit x cell pairs.
#' @examples
#' calls <- data.frame(
#'   npi       = c(1, 1, 1, 2, 2),
#'   insurance = c("Medicaid", "Medicaid", "Private", "Medicaid", "Private"),
#'   attempt   = c(1, 2, 1, 1, 1),
#'   completed = c(FALSE, TRUE, TRUE, FALSE, TRUE)
#' )
#' mysterycall_select_primary_call(calls, "npi", "insurance", "completed",
#'                                 order_col = "attempt")
#' @export
mysterycall_select_primary_call <- function(data, unit, cell, valid_col,
                                            order_col = NULL,
                                            rule = c("first_valid", "first")) {
  rule <- match.arg(rule)
  checkmate::assert_data_frame(data)
  for (arg in list(unit, cell, valid_col)) checkmate::assert_string(arg)
  checkmate::assert_string(order_col, null.ok = TRUE)
  cols <- c(unit, cell, valid_col, order_col)
  checkmate::assert_subset(cols, names(data))
  for (col in cols) {
    if (anyNA(data[[col]])) {
      stop(sprintf("Column `%s` has %d NA value(s); resolve them before selecting calls.",
                   col, sum(is.na(data[[col]]))), call. = FALSE)
    }
  }
  valid <- data[[valid_col]]
  if (!is.logical(valid)) stop(sprintf("`%s` must be logical.", valid_col), call. = FALSE)
  if (".n_attempts" %in% names(data) || ".failed_only" %in% names(data)) {
    stop("`data` already has a `.n_attempts` or `.failed_only` column.", call. = FALSE)
  }
  n <- nrow(data)
  if (n == 0L) {
    out <- data
    out$.n_attempts <- integer(0)
    out$.failed_only <- logical(0)
    return(out)
  }

  u <- match(data[[unit]], unique(data[[unit]]))
  k <- match(data[[cell]], unique(data[[cell]]))
  pair <- (u - 1) * max(k) + k
  grp <- match(pair, unique(pair))
  ord <- if (is.null(order_col)) seq_len(n) else data[[order_col]]
  o <- order(grp, ord, seq_len(n))
  first_any <- o[!duplicated(grp[o])]
  ov <- o[valid[o]]
  first_valid <- rep(NA_integer_, length(first_any))
  first_valid[grp[ov][!duplicated(grp[ov])]] <- ov[!duplicated(grp[ov])]

  failed_only <- is.na(first_valid)
  pick <- if (rule == "first_valid") ifelse(failed_only, first_any, first_valid) else first_any
  out <- data[pick, , drop = FALSE]
  out$.n_attempts <- tabulate(grp, nbins = length(first_any))
  out$.failed_only <- failed_only
  rownames(out) <- NULL
  out
}
