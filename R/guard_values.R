#' Filter rows by values, refusing any value that matches nothing
#'
#' `dplyr::filter(specialty == "Pediatric Otolaryngologist")` on data that
#' says `"Pediatric Otolaryngology"` returns zero rows and no complaint, and a
#' whole group silently drops out of the analysis. This filter errors instead,
#' names every requested value with no match, and suggests the closest value
#' present.
#'
#' @param data A data frame.
#' @param col Character. Column to filter on.
#' @param values Values to keep. Each must match at least one row exactly.
#'
#' @return `data` restricted to rows whose `col` is in `values`.
#'
#' @export
#'
#' @examples
#' d <- data.frame(specialty = c("Pediatric Otolaryngology", "Urology"))
#' mysterycall_filter_values(d, "specialty", "Urology")
#' try(mysterycall_filter_values(d, "specialty", "Pediatric Otolaryngologist"))
mysterycall_filter_values <- function(data, col, values) {
  checkmate::assert_data_frame(data)
  checkmate::assert_string(col)
  checkmate::assert_names(names(data), must.include = col)
  checkmate::assert_atomic_vector(values, min.len = 1L)
  .mc_assert_values_present(data[[col]], values, col)
  data[!is.na(data[[col]]) & as.character(data[[col]]) %in% as.character(values), , drop = FALSE]
}

# Errors listing each value in `values` absent from `x`, with an agrep hint.
.mc_assert_values_present <- function(x, values, what) {
  present <- unique(as.character(x[!is.na(x)]))
  miss <- setdiff(as.character(values), present)
  if (!length(miss)) return(invisible(TRUE))
  hint <- vapply(miss, function(v) {
    near <- present[agrep(v, present, max.distance = 0.2, ignore.case = TRUE)]
    if (length(near)) sprintf("'%s' (did you mean '%s'?)", v, near[[1L]])
    else sprintf("'%s'", v)
  }, character(1))
  stop(sprintf("%d requested value(s) match no row in '%s': %s.", length(miss), what,
               paste(hint, collapse = ", ")), call. = FALSE)
}

#' Check that an assignment is balanced within strata
#'
#' Alternating arm or scenario assignment numbered over the wrong group (all
#' physicians instead of within each specialty, say) produces arms of 136 and
#' 185 that nobody notices until the analysis. This reports the counts of each
#' assigned value within each stratum and flags strata where the largest and
#' smallest count differ by more than `tolerance`.
#'
#' @param data A data frame.
#' @param assign_col Character. The assigned arm or scenario column.
#' @param by Optional character vector of stratum columns. `NULL` checks the
#'   whole data set as one stratum.
#' @param tolerance Non-negative integer. Largest allowed difference between
#'   the most and least frequent assigned value within a stratum. Default `1`.
#'   Every value of `assign_col` seen anywhere counts in every stratum, so a
#'   stratum missing an arm entirely is imbalanced.
#' @param strict Logical. `TRUE` errors on imbalance; `FALSE` (default) warns.
#'
#' @return Invisibly, a data frame with the stratum columns, one count column
#'   per assigned value, `imbalance` and `balanced`.
#'
#' @export
#'
#' @examples
#' d <- data.frame(spec = rep(c("A", "B"), each = 4),
#'                 arm = c("M", "B", "M", "B", "M", "M", "M", "B"))
#' mysterycall_check_balance(d, "arm", by = "spec")
mysterycall_check_balance <- function(data, assign_col, by = NULL, tolerance = 1L,
                                      strict = FALSE) {
  checkmate::assert_data_frame(data)
  checkmate::assert_string(assign_col)
  checkmate::assert_character(by, null.ok = TRUE, any.missing = FALSE)
  checkmate::assert_names(names(data), must.include = c(assign_col, by))
  checkmate::assert_count(tolerance)
  checkmate::assert_flag(strict)
  a <- factor(as.character(data[[assign_col]]))
  if (anyNA(a)) stop(sprintf("'%s' has %d missing value(s); an unassigned row is not balanced.",
                             assign_col, sum(is.na(a))), call. = FALSE)
  strata <- if (is.null(by)) rep("all", nrow(data))
            else do.call(paste, c(lapply(data[by], as.character), sep = " | "))
  tb <- table(strata, a)
  counts <- as.data.frame.matrix(tb)
  out <- if (is.null(by)) data.frame(stratum = rownames(tb), stringsAsFactors = FALSE)
         else unique(data[by])[match(rownames(tb), unique(strata)), , drop = FALSE]
  rownames(out) <- NULL
  out <- cbind(out, counts)
  out$imbalance <- apply(tb, 1L, function(r) max(r) - min(r))
  out$balanced <- out$imbalance <= tolerance
  if (!all(out$balanced)) {
    bad <- out[!out$balanced, , drop = FALSE]
    msg <- sprintf("'%s' is imbalanced in %d of %d stratum/strata (tolerance %d); worst: %s.",
                   assign_col, nrow(bad), nrow(out), tolerance,
                   paste(sprintf("%s=%d", levels(a), unlist(bad[which.max(bad$imbalance), levels(a)])),
                         collapse = ", "))
    if (strict) stop(msg, call. = FALSE) else warning(msg, call. = FALSE)
  }
  invisible(out)
}
