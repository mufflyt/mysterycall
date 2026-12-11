#' Decode the REDCap `transfers` dropdown into a transfer count
#'
#' The mystery-caller REDCap instrument records call transfers as a dropdown,
#' not as a number: code `1` means "No transfers", `2` "One transfer", `3` "Two
#' transfers" and `4` "More than two transfers". Reading the stored code as the
#' count is off by one on every row, and code `4` is not a count at all: a call
#' transferred three times and one transferred seven times both store `4`.
#'
#' This decodes the code to a count (`code - 1`) and caps the top category at
#' `3`, with a censoring flag so an analysis can tell "exactly 3" (never
#' recorded by this field) from "3 or more" (code `4`). The count is therefore a
#' lower bound wherever `transfers_censored` is `TRUE`.
#'
#' @param x Vector of dropdown codes: integer, numeric, character, or factor.
#'   Character input may hold the codes (`"1"` to `"4"`) or the REDCap labels
#'   (`"No transfers"`, `"One transfer"`, `"Two transfers"`, `"More than two
#'   transfers"`, matched ignoring case and surrounding whitespace), as produced
#'   by a raw or a labelled export. Factors are read by their labels, never by
#'   their internal integer codes. `NA` and blank strings are missing.
#'
#' @return A data frame with one row per element of `x`:
#'   \describe{
#'     \item{`transfers`}{Integer: `0`, `1`, `2`, or `3` (meaning 3 or more),
#'       `NA` where `x` is missing.}
#'     \item{`transfers_censored`}{Logical: `TRUE` where the code was `4`, so
#'       the true count may exceed 3; `FALSE` otherwise, including missing
#'       rows (a missing row is missing, not censored).}
#'   }
#'
#' @section Errors:
#'   Any non-missing value that is not one of the four codes or labels is an
#'   error naming the offending values. A value of `0`, `5`, or `2.5` means the
#'   column is not this dropdown (often it is already a count), and decoding
#'   it anyway would silently shift every row.
#'
#' @seealso [mysterycall_clean_data()], which applies this decode to
#'   `transfers_col` by default.
#' @export
#'
#' @examples
#' mysterycall_decode_redcap_transfers(c(1, 2, 3, 4, NA))
#'
#' # A labelled export decodes to the same counts
#' mysterycall_decode_redcap_transfers(c("No transfers", "More than two transfers"))
mysterycall_decode_redcap_transfers <- function(x) {
  if (is.factor(x)) x <- as.character(x)
  checkmate::assert_atomic_vector(x)
  if (!(is.numeric(x) || is.character(x) || is.logical(x))) {
    stop("`x` must be numeric, character, or factor.", call. = FALSE)
  }
  if (is.logical(x) && !all(is.na(x))) {
    stop("`x` is logical; the transfers dropdown stores codes 1-4.", call. = FALSE)
  }

  labels <- c("no transfers" = 1L, "one transfer" = 2L, "two transfers" = 3L,
              "more than two transfers" = 4L)
  v <- rep(NA_integer_, length(x))
  if (is.character(x)) {
    s <- trimws(x)
    s[!is.na(s) & !nzchar(s)] <- NA_character_
    by_label <- unname(labels[tolower(s)])
    by_code  <- ifelse(!is.na(s) & s %in% c("1", "2", "3", "4"),
                       suppressWarnings(as.integer(s)), NA_integer_)
    v <- ifelse(is.na(by_label), by_code, by_label)
    bad <- !is.na(s) & is.na(v)
    shown <- s[bad]
  } else if (is.numeric(x)) {
    bad <- !is.na(x) & !(x %in% 1:4)
    v[!is.na(x) & !bad] <- as.integer(x[!is.na(x) & !bad])
    shown <- format(x[bad])
  } else {
    bad <- rep(FALSE, length(x))
    shown <- character(0)
  }
  if (any(bad)) {
    stop(sprintf(paste0("transfers has %d value(s) outside the documented 1-4 ",
                        "dropdown range: %s. If the column already holds a count, ",
                        "do not decode it."),
                 sum(bad), paste(utils::head(unique(shown), 5L), collapse = ", ")),
         call. = FALSE)
  }
  v <- as.integer(v)
  data.frame(transfers = pmin(v - 1L, 3L),
             transfers_censored = !is.na(v) & v == 4L)
}
