#' Event rates in every cell of a design over one shared, named denominator
#'
#' Counts events in each cell of a two-way layout (for example, insurance by
#' practice ownership) over the rows flagged by a single logical denominator
#' column, and carries a plain-language description of that denominator with
#' the result. Every cell therefore uses the same definition of "eligible",
#' and the table cannot be printed without saying what that definition is.
#'
#' [mysterycall_two_arm_rate()] does this for exactly two arms and adds
#' Fisher's exact test. This function is for the layout a mystery-caller paper
#' usually reports: refusals for each insurance type within each practice
#' group. A rate such as "Medicaid refused on 40 of 148 calls" beside "no
#' commercial caller was refused" hides that the second statement has a
#' denominator too; here both are printed, on the same one.
#'
#' @details
#' The function refuses, with an error:
#' \itemize{
#'   \item a missing or blank `denominator_label`, because an unnamed
#'     denominator is the defect this function exists to prevent;
#'   \item an event on a row outside the denominator, which means the cells'
#'     denominators are not defined alike;
#'   \item an `NA` event, row group or column group inside the denominator;
#'   \item a cell with no eligible rows, where a rate is undefined.
#' }
#' No test is run: with a paired or crossover design the cells share units,
#' and the right test depends on the design. See [mysterycall_check_design()].
#'
#' @param data A data frame, one row per call.
#' @param row_col Character. Column whose levels form the table rows (for
#'   example, the insurance presented).
#' @param col_col Character. Column whose levels form the table columns (for
#'   example, the practice ownership group).
#' @param event_col Character. Logical event column (for example, refused).
#' @param denominator_col Character. Logical column; `TRUE` rows form the
#'   denominator in every cell.
#' @param denominator_label Character scalar. Plain-language description of
#'   the denominator, for example `"Calls that reached a live person"`.
#'   Required.
#' @param digits Integer. Decimal places for the percentage.
#'
#' @return A data frame of class `mysterycall_rate_table`, one row per cell:
#'   `row`, `col`, `events`, `denominator`, `proportion` and `label` (for
#'   example `"40/148 (27.0%)"`). The denominator description is in
#'   `attr(, "denominator_label")` and is printed above the table.
#'
#' @examples
#' d <- data.frame(
#'   insurance = rep(c("Medicaid", "Commercial"), each = 312),
#'   ownership = rep(rep(c("PE-backed", "Non-PE"), each = 156), 2),
#'   reached   = c(rep(TRUE, 148), rep(FALSE, 8), rep(TRUE, 128), rep(FALSE, 28),
#'                 rep(TRUE, 154), rep(FALSE, 2), rep(TRUE, 132), rep(FALSE, 24)),
#'   refused   = c(rep(TRUE, 40), rep(FALSE, 116), rep(TRUE, 23), rep(FALSE, 133),
#'                 rep(FALSE, 312))
#' )
#' mysterycall_rate_table(d, "insurance", "ownership", "refused", "reached",
#'                        denominator_label = "Calls that reached a live person")
#'
#' @seealso [mysterycall_two_arm_rate()] for two arms with Fisher's exact test;
#'   [mysterycall_medicaid_refusal_rate()] for the Medicaid refusal rate on one
#'   or two denominators.
#' @family table helpers
#' @export
mysterycall_rate_table <- function(data, row_col, col_col, event_col, denominator_col,
                                   denominator_label, digits = 1) {
  checkmate::assert_data_frame(data)
  checkmate::assert_names(names(data),
                          must.include = c(row_col, col_col, event_col, denominator_col))
  if (missing(denominator_label) || !checkmate::test_string(denominator_label, min.chars = 1) ||
      !nzchar(trimws(denominator_label)))
    stop("`denominator_label` is required: say in words what the denominator is ",
         "(for example \"Calls that reached a live person\").", call. = FALSE)
  ev <- data[[event_col]]; den <- data[[denominator_col]]
  checkmate::assert_logical(ev, .var.name = event_col)
  checkmate::assert_logical(den, any.missing = FALSE, .var.name = denominator_col)
  if (any(ev & !den, na.rm = TRUE))
    stop("Some events fall outside the denominator (", event_col, " TRUE where ",
         denominator_col, " is FALSE); the cells' denominators are not defined alike.",
         call. = FALSE)
  if (anyNA(ev[den]))
    stop("`", event_col, "` is NA inside the denominator; decide how to count those rows first.",
         call. = FALSE)
  if (anyNA(data[[row_col]][den]) || anyNA(data[[col_col]][den]))
    stop("`", row_col, "` or `", col_col, "` is NA inside the denominator.", call. = FALSE)
  rw <- factor(data[[row_col]]); cl <- factor(data[[col_col]])
  totals <- table(rw[den], cl[den]); events <- table(rw[den & ev], cl[den & ev])
  if (any(totals == 0L)) {
    z <- which(totals == 0L, arr.ind = TRUE)[1, ]
    stop("No eligible rows for ", row_col, " = ", levels(rw)[z[1]], ", ", col_col, " = ",
         levels(cl)[z[2]], "; a rate over an empty denominator is undefined.", call. = FALSE)
  }
  out <- expand.grid(row = levels(rw), col = levels(cl), stringsAsFactors = FALSE)
  out$events <- as.integer(events[cbind(out$row, out$col)])
  out$denominator <- as.integer(totals[cbind(out$row, out$col)])
  out$proportion <- out$events / out$denominator
  out$label <- mysterycall_format_pct(n = out$events, d = out$denominator, digits = digits)
  attr(out, "denominator_label") <- trimws(denominator_label)
  attr(out, "dims") <- c(row = row_col, col = col_col, event = event_col)
  class(out) <- c("mysterycall_rate_table", "data.frame")
  out
}

#' @rdname mysterycall_rate_table
#' @param x A `mysterycall_rate_table`.
#' @param ... Ignored.
#' @export
print.mysterycall_rate_table <- function(x, ...) {
  d <- attr(x, "dims")
  wide <- stats::reshape(as.data.frame(unclass(x))[, c("row", "col", "label")], idvar = "row",
                         timevar = "col", direction = "wide")
  names(wide) <- c(d[["row"]], sub("^label\\.", "", names(wide)[-1]))
  cat("Denominator in every cell: ", attr(x, "denominator_label"), "\n",
      "Event: ", d[["event"]], "\n", sep = "")
  print(wide, row.names = FALSE)
  invisible(x)
}
