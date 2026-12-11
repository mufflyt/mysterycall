#' Map raw exclusion codes to categories through an explicit crosswalk
#'
#' Translates the free-form exclusion codes recorded by callers or data
#' managers into the categories reported in a flow diagram. Every code must be
#' mapped: a missing (`NA`) code or a code absent from the crosswalk is an
#' error that lists the offenders, never a silent "included". Treating an
#' unknown code as included is how excluded rows end up in the analysis
#' denominator.
#'
#' Matching is exact on `as.character(codes)` (case and spaces count), so a
#' crosswalk must list each spelling that occurs.
#'
#' @param codes Vector of raw codes (character, factor or numeric).
#' @param crosswalk Either a named character vector (`names` are raw codes,
#'   values are categories) or a data frame with columns `code` and
#'   `category`. Codes must be unique and categories must not be `NA` or
#'   empty.
#'
#' @return A character vector of categories, the same length as `codes`.
#' @examples
#' cw <- c(WN = "Wrong number", DUP = "Duplicate", OK = "Included")
#' mysterycall_apply_exclusion_crosswalk(c("OK", "WN", "OK", "DUP"), cw)
#' try(mysterycall_apply_exclusion_crosswalk(c("OK", NA, "XX"), cw))
#' @export
mysterycall_apply_exclusion_crosswalk <- function(codes, crosswalk) {
  if (!is.atomic(codes) || is.null(codes)) {
    stop("`codes` must be an atomic vector.", call. = FALSE)
  }
  if (is.data.frame(crosswalk)) {
    checkmate::assert_names(names(crosswalk), must.include = c("code", "category"))
    from <- as.character(crosswalk$code)
    to <- as.character(crosswalk$category)
  } else {
    checkmate::assert_character(crosswalk, min.len = 1L, names = "named")
    from <- names(crosswalk)
    to <- unname(crosswalk)
  }
  if (anyNA(from) || any(!nzchar(from))) {
    stop("Crosswalk codes must not be NA or empty.", call. = FALSE)
  }
  if (anyDuplicated(from)) {
    stop("Crosswalk codes must be unique; duplicated: ",
         paste(unique(from[duplicated(from)]), collapse = ", "), call. = FALSE)
  }
  if (anyNA(to) || any(!nzchar(to))) {
    stop("Crosswalk categories must not be NA or empty (codes: ",
         paste(from[is.na(to) | !nzchar(to)], collapse = ", "), ").", call. = FALSE)
  }
  raw <- as.character(codes)
  if (anyNA(raw)) {
    stop(sprintf("%d exclusion code(s) are NA (positions %s); code them explicitly.",
                 sum(is.na(raw)), paste(utils::head(which(is.na(raw)), 20), collapse = ", ")),
         call. = FALSE)
  }
  hit <- match(raw, from)
  if (anyNA(hit)) {
    stop("Exclusion code(s) missing from the crosswalk: ",
         paste(sprintf("\"%s\"", unique(raw[is.na(hit)])), collapse = ", "), ".",
         call. = FALSE)
  }
  to[hit]
}
