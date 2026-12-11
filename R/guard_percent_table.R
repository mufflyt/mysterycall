#' Counts and percentages whose denominator is checked
#'
#' Two table errors recur in mystery-caller reports: a reason table where a
#' call can carry several reasons, so the percentages sum past 100% without
#' saying so; and a stated n ("of 412 calls") that is not the denominator the
#' percentages were computed on. This builder computes every percentage from
#' one denominator, refuses a stated `denominator` that disagrees with it,
#' and refuses a multi-response table unless it is labelled as one.
#'
#' @param data A data frame.
#' @param cols One categorical column (single response: one row, one value),
#'   or several logical / 0-1 indicator columns, one per category (for
#'   example one column per exclusion reason).
#' @param denominator Optional integer: the n the report states. It must equal
#'   the number of rows the percentages use (rows with no missing value in
#'   `cols`).
#' @param multi_response Logical. Required to be `TRUE` when any row has more
#'   than one indicator set; the result is then labelled multi-response.
#' @param digits Decimal places for `label`. Default `1`.
#'
#' @return A data frame with `category`, `n`, `denominator`, `percent` and
#'   `label` (for example `"59/324 (18.2%)"`). Attribute `multi_response` is
#'   `TRUE` or `FALSE`; a multi-response table also has a `note` column saying
#'   that percentages can sum to more than 100%.
#'
#' @export
#'
#' @examples
#' d <- data.frame(no_medicaid = c(TRUE, TRUE, FALSE), full = c(TRUE, FALSE, FALSE))
#' mysterycall_percent_table(d, c("no_medicaid", "full"), multi_response = TRUE)
mysterycall_percent_table <- function(data, cols, denominator = NULL,
                                      multi_response = FALSE, digits = 1L) {
  checkmate::assert_data_frame(data)
  checkmate::assert_character(cols, any.missing = FALSE, min.len = 1L, unique = TRUE)
  checkmate::assert_names(names(data), must.include = cols)
  checkmate::assert_count(denominator, null.ok = TRUE)
  checkmate::assert_flag(multi_response)
  checkmate::assert_count(digits)

  if (length(cols) == 1L) {
    v <- data[[cols]]
    keep <- !is.na(v)
    tb <- table(as.character(v[keep]))
    n <- as.integer(tb); category <- names(tb)
    several <- 0L
  } else {
    ind <- lapply(data[cols], function(v) {
      if (is.logical(v)) return(v)
      if (is.numeric(v) && all(v %in% c(0, 1, NA))) return(v == 1)
      stop("Indicator columns must be logical or 0/1.", call. = FALSE)
    })
    m <- do.call(cbind, ind)
    keep <- stats::complete.cases(m)
    m <- m[keep, , drop = FALSE]
    n <- as.integer(colSums(m)); category <- cols
    several <- sum(rowSums(m) > 1L)
  }
  d <- sum(keep)
  if (!is.null(denominator) && denominator != d)
    stop(sprintf("Stated denominator %d does not match the %d row(s) the percentages use%s.",
                 denominator, d, if (d < nrow(data)) sprintf(" (%d row(s) have missing values)",
                                                             nrow(data) - d) else ""),
         call. = FALSE)
  if (several && !multi_response)
    stop(sprintf(paste0("%d row(s) have more than one category set, so the percentages can ",
                        "sum past 100%%. Set multi_response = TRUE to label the table as ",
                        "multi-response."), several), call. = FALSE)
  stopifnot(all(n <= d))
  out <- data.frame(category = category, n = n, denominator = rep(d, length(n)),
                    percent = if (d) 100 * n / d else rep(NA_real_, length(n)),
                    label = mysterycall_format_pct(n = n, d = rep(d, length(n)), digits = digits),
                    stringsAsFactors = FALSE)
  if (multi_response)
    out$note <- "Multiple responses per row; percentages can sum to more than 100%."
  attr(out, "multi_response") <- multi_response
  out
}
