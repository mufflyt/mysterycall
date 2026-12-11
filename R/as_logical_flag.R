#' Convert a yes/no column to logical, keeping missing values missing
#'
#' REDCap exports, spreadsheets and scraped registries spell the same yes/no
#' answer many ways: `"Yes"`, `"Y"`, `"TRUE"`, `"1"`, `1`, `TRUE`. A common
#' shortcut, `tolower(x) %in% c("yes", "true", "1")`, quietly turns every
#' missing or unreadable value into `FALSE`, so "not recorded" is counted as
#' "no" and the denominator of every rate built on the flag is wrong. This
#' converter keeps missing values `NA` and refuses values it does not
#' recognise.
#'
#' @param x Vector to convert: logical, numeric, character, or factor
#'   (factors are read by their labels).
#' @param extra_true,extra_false Character vectors of additional tokens to
#'   accept as `TRUE` / `FALSE` (for example `extra_true = "accepted"`),
#'   matched ignoring case and surrounding whitespace.
#'
#' @details Recognised tokens, ignoring case and surrounding whitespace:
#'   * `TRUE`: `"1"`, `"true"`, `"t"`, `"yes"`, `"y"`, and numeric `1`.
#'   * `FALSE`: `"0"`, `"false"`, `"f"`, `"no"`, `"n"`, and numeric `0`.
#'   * `NA`: `NA`, `""`, `"na"`, `"n/a"`, `"unknown"`, `"missing"`, `"."`.
#'
#'   Logical input is returned unchanged.
#'
#' @section Unrecognised values:
#'   Any other value (`"maybe"`, `2`, `"yes please"`) is an error that names
#'   the offending values. Mapping them to `FALSE` hides a coding problem as a
#'   "no"; mapping them to `NA` hides it as missingness. Either silently
#'   changes a rate. Add the token to `extra_true` / `extra_false` if it has a
#'   real meaning, or recode it to `NA` first if it does not.
#'
#' @return Logical vector the same length as `x`.
#' @export
#'
#' @examples
#' mysterycall_as_logical_flag(c("Yes", "no", "", NA, "1", "unknown"))
#' mysterycall_as_logical_flag(c(1, 0, NA))
#' mysterycall_as_logical_flag(c("accepted", "declined"),
#'                             extra_true = "accepted", extra_false = "declined")
mysterycall_as_logical_flag <- function(x, extra_true = character(0),
                                        extra_false = character(0)) {
  checkmate::assert_character(extra_true, any.missing = FALSE)
  checkmate::assert_character(extra_false, any.missing = FALSE)
  if (is.factor(x)) x <- as.character(x)
  checkmate::assert_atomic_vector(x)
  if (is.logical(x)) return(x)
  if (!(is.numeric(x) || is.character(x))) {
    stop("`x` must be logical, numeric, character, or factor.", call. = FALSE)
  }

  true_tok  <- c("1", "true", "t", "yes", "y", tolower(trimws(extra_true)))
  false_tok <- c("0", "false", "f", "no", "n", tolower(trimws(extra_false)))
  clash <- intersect(true_tok, false_tok)
  if (length(clash)) {
    stop(sprintf("Token(s) listed as both TRUE and FALSE: %s.",
                 paste(clash, collapse = ", ")), call. = FALSE)
  }
  na_tok <- c("", "na", "n/a", "unknown", "missing", ".")

  # Numbers compare by value, so 1.0 and 1L are both TRUE but 1.5 is not.
  s <- if (is.numeric(x)) {
    ifelse(is.na(x), NA_character_,
           ifelse(x == 1, "1", ifelse(x == 0, "0", format(x))))
  } else {
    tolower(trimws(x))
  }
  out <- rep(NA, length(s))
  out[!is.na(s) & s %in% true_tok]  <- TRUE
  out[!is.na(s) & s %in% false_tok] <- FALSE
  bad <- !is.na(s) & !(s %in% c(true_tok, false_tok, na_tok))
  if (any(bad)) {
    shown <- unique(as.character(x)[bad])
    stop(sprintf(paste0("%d value(s) are not a recognised yes/no token: %s. ",
                        "Add them to `extra_true` / `extra_false`, or recode ",
                        "them to NA first."),
                 sum(bad), paste(utils::head(shown, 5L), collapse = ", ")),
         call. = FALSE)
  }
  out
}

#' Median-impute then standardise a numeric covariate
#'
#' The usual one-liner for putting continuous covariates on a comparable scale
#' before a regression, `v[is.na(v)] <- median(v, na.rm = TRUE);
#' as.numeric(scale(v))`, hides two numbers a methods section has to report:
#' how many values were imputed, and the centre and scale used (needed to put a
#' coefficient back into original units, or to score new data on the same
#' scale). This does the same computation and records both.
#'
#' @param x Numeric vector, or character holding numbers (as read with
#'   `colClasses = "character"`). Blank strings are missing.
#'
#' @details Missing values are replaced by the median of the observed values;
#'   the result is then centred on its mean and divided by its standard
#'   deviation, exactly as `scale()` does after imputation. Imputing before
#'   standardising pulls the standard deviation in a little (imputed rows sit
#'   at the median), which is why the imputed count belongs in the methods.
#'
#' @section Errors:
#'   * A character value that is neither blank nor a number (`"12a"`) is an
#'     error: silently imputing it would hide a parsing problem as missingness.
#'   * Fewer than two distinct observed values is an error: the standard
#'     deviation is zero (or undefined) and a z-score has no meaning.
#'   * Non-finite values (`Inf`) are an error.
#'
#' @return Numeric vector of z-scores, the same length as `x`, with
#'   attributes:
#'   \describe{
#'     \item{`n_imputed`}{Integer: number of values that were missing and
#'       replaced.}
#'     \item{`impute_value`}{The observed median used to fill them.}
#'     \item{`center`}{Mean of the imputed vector (subtracted).}
#'     \item{`scale`}{Standard deviation of the imputed vector (divided by).}
#'   }
#'   `x_original = z * attr(z, "scale") + attr(z, "center")` for the
#'   non-imputed rows.
#' @export
#'
#' @examples
#' z <- mysterycall_impute_standardize(c(10, 20, NA, 40, 30))
#' z
#' attr(z, "n_imputed")
#'
#' # A coefficient per 1 SD converts back to original units with attr(, "scale")
#' attr(z, "scale")
mysterycall_impute_standardize <- function(x) {
  if (is.character(x)) {
    s <- trimws(x)
    s[!is.na(s) & !nzchar(s)] <- NA_character_
    v <- suppressWarnings(as.numeric(s))
    bad <- !is.na(s) & is.na(v)
    if (any(bad)) {
      stop(sprintf("%d value(s) are not numbers: %s.", sum(bad),
                   paste(utils::head(unique(s[bad]), 5L), collapse = ", ")),
           call. = FALSE)
    }
  } else {
    checkmate::assert_numeric(x)
    v <- as.numeric(x)
  }
  if (any(is.infinite(v))) stop("`x` contains non-finite values.", call. = FALSE)
  miss <- is.na(v)
  if (length(unique(v[!miss])) < 2L) {
    stop("`x` needs at least two distinct observed values to standardise.",
         call. = FALSE)
  }
  med <- stats::median(v, na.rm = TRUE)
  v[miss] <- med
  center <- mean(v)
  scl <- stats::sd(v)
  z <- (v - center) / scl
  attr(z, "n_imputed") <- sum(miss)
  attr(z, "impute_value") <- med
  attr(z, "center") <- center
  attr(z, "scale") <- scl
  z
}
