#' Format a Numeric Value as a Percentage
#'
#' This function formats a numeric value as a percentage with a specified number of decimal places.
#'
#' @param x A numeric value or vector that you want to format as a percentage.
#' @param digits An integer specifying the number of decimal places to include in the formatted percentage. The default is 1.
#' @param n,d Optional integer numerator and denominator vectors. When given,
#'   `x` is ignored and the result reads `"59/324 (18%)"`, so the counts and
#'   the percentage cannot drift apart. Default `NULL` keeps the old output.
#'   `n` greater than `d` is an error.
#'
#' @return A character vector representing the formatted percentage(s) with the specified number of decimal places.
#'
#' @details Uses `formatC(format = "f")` so trailing zeros are always
#'   preserved, ensuring values like `10.0%` align correctly in fixed-width
#'   output.
#'
#' @examples
#' # Example 1: Format a single numeric value
#' result <- mysterycall_format_pct(0.12345)
#' print(result)  # Output: "12.3%"
#'
#' # Example 2: Format a vector of numeric values with 2 decimal places
#' values <- c(0.12345, 0.6789, 0.54321)
#' formatted_values <- mysterycall_format_pct(values, digits = 2)
#' print(formatted_values)  # Output: "12.35%", "67.89%", "54.32%"
#'
#' # Example 3: Format a value with no decimal places
#' no_decimal <- mysterycall_format_pct(0.5, digits = 0)
#' print(no_decimal)  # Output: "50%"
#'
#' # Example 4: counts with the percentage
#' mysterycall_format_pct(n = 59, d = 324, digits = 0)  # "59/324 (18%)"
#'
#' @family table helpers
#' @export
mysterycall_format_pct <- function(x, digits = 1, n = NULL, d = NULL) {
  if (!is.null(n) || !is.null(d)) {
    checkmate::assert_integerish(n, lower = 0)
    checkmate::assert_integerish(d, lower = 0, len = length(n))
    over <- which(!is.na(n) & !is.na(d) & n > d)
    if (length(over))
      stop(sprintf("Numerator exceeds denominator in %d element(s) (e.g. %s/%s); a share cannot pass 100%%. ",
                   length(over), n[over[1L]], d[over[1L]]),
           "For a multi-response table use mysterycall_percent_table(multi_response = TRUE).",
           call. = FALSE)
    x <- ifelse(d == 0, NA_real_, n / d)
  }
  checkmate::assert_numeric(x)
  checkmate::assert_count(digits)
  result <- paste0(formatC(100 * x, format = "f", digits = digits), "%")
  result[is.na(x)] <- NA_character_
  if (!is.null(n)) result <- paste0(n, "/", d, " (", ifelse(is.na(result), "NA", result), ")")
  result
}
