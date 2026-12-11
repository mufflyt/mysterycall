#' Event rates in two arms over one shared denominator, with Fisher's exact test
#'
#' Counts events in each arm over the rows flagged by a single logical
#' denominator column, so both arms use the same definition of "eligible".
#' Rates computed from two hand-built denominators (for example, all calls in
#' one arm but only connected calls in the other) are a common source of
#' misleading comparisons; this helper makes that impossible and refuses data
#' where the definition visibly differs.
#'
#' @param data A data frame, one row per call.
#' @param arm_col Character. Column with exactly two arms.
#' @param event_col Character. Logical event column.
#' @param denominator_col Character. Logical column; `TRUE` rows form the
#'   denominator in both arms.
#' @param digits Integer. Decimal places for the percentage label.
#' @param unit_col Optional character. Column identifying the physician or
#'   practice. When given, a paired or mixed design (any unit called in both
#'   arms; see [mysterycall_check_design()]) is an error, because Fisher's
#'   test assumes the arms hold different units. Without it the function
#'   assumes the arms are independent: it is for unpaired designs only.
#'
#' @details An `NA` arm on an eligible row is an error rather than a silent
#'   drop, and so is an arm with no eligible rows, since Fisher's test would
#'   report P = 1 for a comparison that is undefined.
#'
#' @return A data frame with one row per arm: `arm`, `events`, `denominator`,
#'   `proportion`, `label` (for example `"59/324 (18.2%)"`), and the two-sided
#'   Fisher exact `p_value` with `test` repeated on both rows.
#'
#' @examples
#' d <- data.frame(arm = rep(c("Medicaid", "BCBS"), c(330, 300)),
#'                 referral = c(rep(TRUE, 59), rep(FALSE, 271), rep(FALSE, 300)),
#'                 reached = c(rep(TRUE, 324), rep(FALSE, 6), rep(TRUE, 298), rep(FALSE, 2)))
#' mysterycall_two_arm_rate(d, "arm", "referral", "reached", digits = 0)
#' @family table helpers
#' @export
mysterycall_two_arm_rate <- function(data, arm_col, event_col, denominator_col,
                                     digits = 1, unit_col = NULL) {
  checkmate::assert_data_frame(data)
  checkmate::assert_string(unit_col, null.ok = TRUE)
  checkmate::assert_names(names(data), must.include = c(arm_col, event_col, denominator_col))
  ev <- data[[event_col]]; den <- data[[denominator_col]]
  checkmate::assert_logical(ev, .var.name = event_col)
  checkmate::assert_logical(den, any.missing = FALSE, .var.name = denominator_col)
  if (anyNA(data[[arm_col]][den]))
    stop(sum(is.na(data[[arm_col]][den])), " eligible row(s) have NA in `", arm_col,
         "`; assign them an arm or drop them before computing rates.", call. = FALSE)
  arm <- factor(data[[arm_col]])
  if (nlevels(arm) != 2L) stop("`", arm_col, "` must have exactly two arms.", call. = FALSE)
  .mc_refuse_paired(data, unit_col, arm_col, "mysterycall_two_arm_rate",
                    "mysterycall_paired_acceptance_mcnemar()")
  if (any(ev & !den, na.rm = TRUE))
    stop("Some events fall outside the denominator (", event_col, " TRUE where ",
         denominator_col, " is FALSE); the arms' denominators are not defined alike.",
         call. = FALSE)
  if (anyNA(ev[den]))
    stop("`", event_col, "` is NA inside the denominator; decide how to count those rows first.",
         call. = FALSE)
  events <- as.integer(tapply(ev & den, arm, sum, na.rm = TRUE))
  totals <- as.integer(tapply(den, arm, sum))
  if (any(totals == 0L))
    stop("Arm(s) with no eligible rows: ", paste(levels(arm)[totals == 0L], collapse = ", "),
         "; the comparison is undefined.", call. = FALSE)
  p <- stats::fisher.test(rbind(events, totals - events))$p.value
  data.frame(arm = levels(arm), events = events, denominator = totals,
             proportion = events / totals,
             label = mysterycall_format_pct(n = events, d = totals, digits = digits),
             p_value = p, test = "Fisher's exact test", stringsAsFactors = FALSE)
}
