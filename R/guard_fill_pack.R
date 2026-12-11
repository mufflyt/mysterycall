#' Fill missing values downward within each unit only
#'
#' `tidyr::fill()` run over a whole sheet copies the last value seen into the
#' next row whatever that row is, so a physician with a blank insurance cell
#' inherits the previous physician's arm. This fills only within a unit (for
#' example one physician's repeated rows), in the order the rows already
#' have, and refuses to fill the arm column at all: a missing arm is unknown,
#' not inherited.
#'
#' @param data A data frame.
#' @param cols Character vector of columns to fill.
#' @param by Character vector of unit columns. Rows with a missing unit are
#'   left untouched.
#' @param arm_col Optional character. The arm column; listing it in `cols` is
#'   an error. Columns in `by` cannot be filled either.
#' @param direction `"down"` (default), `"up"`, `"downup"` or `"updown"`.
#'
#' @return `data` with `cols` filled within each unit.
#'
#' @export
#'
#' @examples
#' d <- data.frame(npi = c("1", "1", "2"), practice = c("A", NA, NA))
#' mysterycall_fill_within(d, "practice", by = "npi")   # row 3 stays NA
mysterycall_fill_within <- function(data, cols, by, arm_col = NULL,
                                    direction = c("down", "up", "downup", "updown")) {
  direction <- match.arg(direction)
  checkmate::assert_data_frame(data)
  checkmate::assert_character(cols, any.missing = FALSE, min.len = 1L)
  checkmate::assert_character(by, any.missing = FALSE, min.len = 1L)
  checkmate::assert_string(arm_col, null.ok = TRUE)
  checkmate::assert_names(names(data), must.include = c(cols, by))
  bad <- intersect(cols, c(arm_col, by))
  if (length(bad))
    stop(sprintf("Refusing to fill %s: an arm or unit identifier is never inherited from a neighbouring row.",
                 paste(sprintf("'%s'", bad), collapse = ", ")), call. = FALSE)

  locf <- function(v) {
    for (i in seq_along(v)[-1L]) if (is.na(v[i])) v[i] <- v[i - 1L]
    v
  }
  fill1 <- function(v) switch(direction,
    down = locf(v), up = rev(locf(rev(v))),
    downup = rev(locf(rev(locf(v)))), updown = locf(rev(locf(rev(v)))))

  key <- do.call(paste, c(lapply(data[by], as.character), sep = "\r"))
  has_key <- stats::complete.cases(data[by])
  idx <- split(which(has_key), key[has_key])
  for (cn in cols) {
    v <- data[[cn]]
    for (ix in idx) if (length(ix) > 1L) v[ix] <- fill1(v[ix])
    data[[cn]] <- v
  }
  data
}

#' Pack several fields into one string that unpacks exactly
#'
#' Joining fields with `", "` and splitting on `","` breaks as soon as a value
#' contains a comma (`"Smith, MD"`). `mysterycall_pack_fields()` escapes the
#' characters `%`, `;`, `,`, carriage return and newline as `%XX` codes and
#' joins fields with `;`, marking `NA` as `%NA`, so
#' `mysterycall_unpack_fields()` returns exactly the original values for any
#' content, including empty strings and non-ASCII text.
#'
#' @param df A data frame.
#' @param cols Character vector of columns to pack. Values are converted with
#'   `as.character()`.
#' @param x Character vector produced by `mysterycall_pack_fields()`.
#'
#' @return `mysterycall_pack_fields()`: a character vector, one element per
#'   row. `mysterycall_unpack_fields()`: a data frame of character columns
#'   named `cols`; an element with the wrong number of fields is an error.
#'
#' @export
#'
#' @examples
#' d <- data.frame(name = "Smith, MD", note = "said \"no\"; call back")
#' p <- mysterycall_pack_fields(d, c("name", "note"))
#' identical(mysterycall_unpack_fields(p, c("name", "note")), d)
mysterycall_pack_fields <- function(df, cols) {
  checkmate::assert_data_frame(df)
  checkmate::assert_character(cols, any.missing = FALSE, min.len = 1L, unique = TRUE)
  checkmate::assert_names(names(df), must.include = cols)
  enc <- lapply(df[cols], function(v) {
    v <- as.character(v)
    out <- v
    for (i in seq_len(nrow(.mc_pack_codes))) out <- gsub(.mc_pack_codes$char[i], .mc_pack_codes$code[i], out, fixed = TRUE)
    out[is.na(v)] <- "%NA"
    out
  })
  do.call(paste, c(unname(enc), sep = ";"))
}

#' @rdname mysterycall_pack_fields
#' @export
mysterycall_unpack_fields <- function(x, cols) {
  checkmate::assert_character(x)
  checkmate::assert_character(cols, any.missing = FALSE, min.len = 1L, unique = TRUE)
  if (anyNA(x)) stop("`x` has NA elements; a packed field is never NA.", call. = FALSE)
  parts <- strsplit(paste0(x, ";"), ";", fixed = TRUE)
  n <- lengths(parts)
  if (any(n != length(cols)))
    stop(sprintf("%d element(s) of `x` do not hold %d field(s) (first: element %d has %d).",
                 sum(n != length(cols)), length(cols), which(n != length(cols))[1L],
                 n[n != length(cols)][1L]), call. = FALSE)
  m <- matrix(unlist(parts, use.names = FALSE), ncol = length(cols), byrow = TRUE)
  dec <- function(v) {
    na <- v == "%NA"
    # %25 last, so an escaped "%" never forms a new code.
    for (i in rev(seq_len(nrow(.mc_pack_codes)))) v <- gsub(.mc_pack_codes$code[i], .mc_pack_codes$char[i], v, fixed = TRUE)
    v[na] <- NA_character_
    Encoding(v) <- "UTF-8"
    v
  }
  out <- as.data.frame(lapply(seq_along(cols), function(j) dec(m[, j])),
                       stringsAsFactors = FALSE, col.names = cols, check.names = FALSE)
  out
}

.mc_pack_codes <- data.frame(char = c("%", ";", ",", "\r", "\n"),
                             code = c("%25", "%3B", "%2C", "%0D", "%0A"),
                             stringsAsFactors = FALSE)
