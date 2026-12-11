#' SHA-256 fingerprint of an analysis dataset
#'
#' Hashes the analysis columns of a data frame so a reported result can be
#' tied to the exact data it came from. The fingerprint changes when any value,
#' the column order, the row order, a column name or a column's type changes
#' (integer vs double, factor vs character, Date vs number, and the levels of
#' a factor). It ignores what does not change the data: row names, the
#' data-frame class (`tibble` and `data.frame` agree), and attributes other
#' than class and factor levels (for example a `POSIXct` time zone, labels
#' from haven). It is stable across sessions and platforms because it hashes
#' a version-2 serialization with the R version header skipped.
#'
#' @param data A data frame.
#' @param cols Optional character vector of columns to hash, in the order
#'   given (the order matters). `NULL` hashes every column.
#'
#' @return A 64-character lowercase hex string.
#' @examples
#' mysterycall_data_fingerprint(mtcars)
#' mysterycall_data_fingerprint(mtcars, cols = c("mpg", "cyl"))
#' @seealso [mysterycall_stamp()], which records the fingerprint when given
#'   `data`.
#' @export
mysterycall_data_fingerprint <- function(data, cols = NULL) {
  checkmate::assert_data_frame(data)
  checkmate::assert_character(cols, any.missing = FALSE, min.len = 1L,
                              unique = TRUE, null.ok = TRUE)
  if (is.null(cols)) cols <- names(data)
  checkmate::assert_subset(cols, names(data))
  payload <- list(
    n_row = nrow(data),
    names = cols,
    columns = lapply(cols, function(col) {
      v <- data[[col]]
      if (is.list(v)) stop(sprintf("Column `%s` is a list column; fingerprint atomic columns only.", col),
                           call. = FALSE)
      list(class = class(v),
           levels = if (is.factor(v)) levels(v),
           values = as.vector(unclass(v)))
    })
  )
  digest::digest(payload, algo = "sha256", serializeVersion = 2L)
}
