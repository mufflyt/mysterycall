#' Guard against filtering on a column that was already imputed
#'
#' Filtering `!is.na(x)` after `x` has been filled drops nothing, so a
#' "complete-case" sensitivity analysis silently equals the imputed one.
#' `mysterycall_mark_imputed()` fills a column and records which values were
#' imputed, both as an attribute and as a logical companion column
#' `<col>_imputed` (the companion survives row subsetting; the attribute may
#' not). `mysterycall_check_impute_then_filter()` errors when any of `cols`
#' is marked imputed. `mysterycall_complete_case()` keeps rows observed on
#' every column in `cols`, using the companion for imputed columns.
#'
#' A column derived from an imputed one (for example a z-score) is not marked
#' automatically: derive it before filling, or mark it as well.
#'
#' @param data A data frame.
#' @param col Character. Column to fill.
#' @param method `"median"`, `"mean"`, or a function of the observed values
#'   returning one fill value.
#' @param cols Character vector of columns.
#'
#' @return `mysterycall_mark_imputed()` and `mysterycall_complete_case()`
#'   return a data frame. `mysterycall_check_impute_then_filter()` returns
#'   `data` invisibly or errors.
#' @examples
#' d <- data.frame(svi = c(0.2, NA, 0.8, NA))
#' d <- mysterycall_mark_imputed(d, "svi", "median")
#' nrow(mysterycall_complete_case(d, "svi"))
#' try(mysterycall_check_impute_then_filter(d, "svi"))
#' @name impute-filter-guard
NULL

.mc_imputed_flag <- function(col) paste0(col, "_imputed")

.mc_is_imputed <- function(data, col) {
  !is.null(attr(data[[col]], "mysterycall_imputed")) ||
    is.logical(data[[.mc_imputed_flag(col)]])
}

#' @rdname impute-filter-guard
#' @export
mysterycall_mark_imputed <- function(data, col, method = "median") {
  checkmate::assert_data_frame(data)
  checkmate::assert_string(col)
  checkmate::assert_names(names(data), must.include = col)
  flag <- .mc_imputed_flag(col)
  if (.mc_is_imputed(data, col)) stop("`", col, "` is already marked imputed.", call. = FALSE)
  if (flag %in% names(data)) stop("Column `", flag, "` already exists.", call. = FALSE)
  x <- data[[col]]
  if (!is.numeric(x)) stop("`", col, "` must be numeric.", call. = FALSE)
  miss <- is.na(x)
  if (all(miss)) stop("`", col, "` has no observed values to impute from.", call. = FALSE)
  fill <- if (is.function(method)) {
    method(x[!miss])
  } else {
    switch(match.arg(method, c("median", "mean")),
           median = stats::median(x, na.rm = TRUE), mean = mean(x, na.rm = TRUE))
  }
  if (length(fill) != 1L || is.na(fill)) stop("`method` must return one non-missing value.", call. = FALSE)
  x[miss] <- fill
  attr(x, "mysterycall_imputed") <- if (is.function(method)) "custom" else method
  data[[col]] <- x
  data[[flag]] <- miss
  data
}

#' @rdname impute-filter-guard
#' @export
mysterycall_check_impute_then_filter <- function(data, cols) {
  checkmate::assert_data_frame(data)
  checkmate::assert_character(cols, min.len = 1, any.missing = FALSE)
  checkmate::assert_names(names(data), must.include = cols)
  hit <- cols[vapply(cols, function(cc) .mc_is_imputed(data, cc), logical(1))]
  if (length(hit) > 0L) {
    stop("Complete-case filter on imputed column(s): ", paste0("`", hit, "`", collapse = ", "),
         ". `!is.na()` drops nothing after imputation; use mysterycall_complete_case().",
         call. = FALSE)
  }
  invisible(data)
}

#' @rdname impute-filter-guard
#' @export
mysterycall_complete_case <- function(data, cols) {
  checkmate::assert_data_frame(data)
  checkmate::assert_character(cols, min.len = 1, any.missing = FALSE)
  checkmate::assert_names(names(data), must.include = cols)
  keep <- rep(TRUE, nrow(data))
  for (cc in cols) {
    observed <- if (.mc_is_imputed(data, cc)) {
      flag <- data[[.mc_imputed_flag(cc)]]
      if (!is.logical(flag)) stop("`", cc, "` is marked imputed but `", .mc_imputed_flag(cc),
                                  "` is missing; cannot recover which values were observed.",
                                  call. = FALSE)
      !flag & !is.na(flag)
    } else {
      !is.na(data[[cc]])
    }
    keep <- keep & observed
  }
  data[keep, , drop = FALSE]
}
