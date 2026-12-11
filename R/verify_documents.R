# Read the text of a .docx with tracked changes accepted (deletions dropped,
# insertions kept), or a plain-text file, normalised alike. Base R only.
.mc_docx_text <- function(path) {
  if (!file.exists(path)) stop("File not found: ", path, call. = FALSE)
  if (!grepl("\\.docx$", path, ignore.case = TRUE))
    return(.mc_normalise_text(paste(readLines(path, warn = FALSE, encoding = "UTF-8"),
                                    collapse = "\n")))
  tmp <- tempfile("mcdocx"); dir.create(tmp); on.exit(unlink(tmp, recursive = TRUE))
  utils::unzip(path, "word/document.xml", exdir = tmp)
  x <- paste(readLines(file.path(tmp, "word", "document.xml"), warn = FALSE,
                       encoding = "UTF-8"), collapse = "")
  x <- gsub("<w:del\\b[^>]*/>", "", x, perl = TRUE)
  x <- gsub("<w:(del|moveFrom)\\b[^>]*>.*?</w:\\1>", "", x, perl = TRUE)
  x <- gsub("</w:p>", "\n", x, fixed = TRUE)
  x <- gsub("<w:(tab|br)/>", " ", x, perl = TRUE)
  x <- gsub("<[^>]+>", "", x, perl = TRUE)
  x <- gsub("&lt;", "<", gsub("&gt;", ">", gsub("&quot;", "\"", x, fixed = TRUE), fixed = TRUE), fixed = TRUE)
  x <- gsub("&amp;", "&", x, fixed = TRUE)
  .mc_normalise_text(x)
}

# Curly quotes to straight, en/em dashes and minus to "-", non-breaking and
# repeated spaces to one space, so a quote typed in one file matches another.
.mc_normalise_text <- function(x) {
  x <- gsub("[\u201c\u201d]", "\"", x, perl = TRUE)
  x <- gsub("[\u2018\u2019]", "'", x, perl = TRUE)
  x <- gsub("[\u2013\u2014\u2212]", "-", x, perl = TRUE)
  x <- gsub("[ \u00a0\t]+", " ", x, perl = TRUE)
  trimws(x)
}

#' Does a printed number agree with the computed value at its printed precision?
#'
#' `"0.18"` agrees with `0.1812`; `"<.001"` and `"< 0.001"` agree with any value
#' below 0.001. Vectorised.
#'
#' @param printed Character vector of numbers as printed in a document.
#' @param value Numeric vector of values from the analysis.
#' @return Logical vector; `NA` where `value` is `NA`.
#' @examples
#' mysterycall_agrees_at_precision(c("0.18", "<.001", "1.30"), c(0.1812, 0.0002, 1.2971))
#' @family verification
#' @export
mysterycall_agrees_at_precision <- function(printed, value) {
  checkmate::assert_character(printed)
  checkmate::assert_numeric(value, len = length(printed))
  p  <- gsub("\\s", "", printed)
  lt <- grepl("^<", p)
  num <- suppressWarnings(as.numeric(sub("^<", "", p)))
  dp  <- nchar(sub("^[^.]*\\.?", "", sub("^<", "", p)))
  out <- ifelse(lt, value < num, abs(round(value, dp) - num) < 1e-9)
  out[is.na(value)] <- NA
  out
}

#' Check that printed numbers appear in every document and match the analysis
#'
#' Two independent checks per claim. **Found**: the claim's regular expression
#' occurs in the named document's text (for .docx, with tracked changes
#' accepted). **Agrees**: the printed value equals the analysis value at the
#' printed precision ([mysterycall_agrees_at_precision()]). Run it on the
#' abstract, manuscript, tables and supplements together so a supplement built
#' from an older model run is caught before submission.
#'
#' @param claims Data frame with columns `id`, `printed` (character), `value`
#'   (numeric, from the analysis), `document` (a name in `documents`) and
#'   `pattern` (a regular expression, perl syntax, or `NA` to skip the search).
#'   Curly quotes and dashes are normalised in the text before searching, so
#'   write patterns with straight quotes and `-`.
#' @param documents Named character vector of file paths (.docx, .md, .txt).
#'
#' @return `claims` with logical columns `found`, `agrees` and `ok`.
#'   `attr(result, "all_ok")` is `TRUE` only when every row passes (and
#'   `TRUE` for a zero-row `claims`, which returns zero rows).
#'
#' @examples
#' f <- tempfile(fileext = ".txt")
#' writeLines("Medicaid callers waited longer (IRR 1.30; 95% CI 1.10-1.53).", f)
#' claims <- data.frame(id = "irr", printed = "1.30", value = 1.2971,
#'                      document = "ms", pattern = "IRR 1\\.30")
#' mysterycall_verify_documents(claims, c(ms = f))
#' @family verification
#' @export
mysterycall_verify_documents <- function(claims, documents) {
  checkmate::assert_data_frame(claims)
  checkmate::assert_names(names(claims),
                          must.include = c("id", "printed", "value", "document", "pattern"))
  checkmate::assert_character(documents, names = "unique")
  missing_docs <- setdiff(unique(claims$document), names(documents))
  if (length(missing_docs))
    stop("No path given for document(s): ", paste(missing_docs, collapse = ", "), call. = FALSE)
  text <- vapply(documents[unique(claims$document)], .mc_docx_text, character(1))
  claims$found <- vapply(seq_len(nrow(claims)), function(i) {
    pat <- claims$pattern[i]
    if (is.na(pat)) return(NA)
    grepl(pat, text[[claims$document[i]]], perl = TRUE)
  }, logical(1))
  claims$agrees <- mysterycall_agrees_at_precision(as.character(claims$printed),
                                                   as.numeric(claims$value))
  claims$ok <- (is.na(claims$found) | claims$found) & claims$agrees %in% TRUE
  attr(claims, "all_ok") <- all(claims$ok)
  claims
}

#' Internal-consistency checks for a ratio, its confidence interval and P value
#'
#' For a ratio estimated on the log scale, the estimate should sit at the
#' geometric midpoint of its interval, and the interval should exclude 1
#' exactly when P is below `alpha`. A failure usually means a number was
#' copied from a different model or rounded by hand.
#'
#' @param est,lower,upper Numeric vectors: ratio and confidence limits.
#' @param p Numeric vector of P values, or `NULL` to skip that check.
#' @param tol Allowed gap between `est` and `sqrt(lower * upper)` (rounding).
#' @param alpha Significance level matching the interval. Default `0.05`.
#' @return Data frame with `midpoint_ok` and `ci_p_ok` (`NA` when `p` is `NULL`).
#' @examples
#' mysterycall_check_ratio_ci(1.30, 1.10, 1.53, p = 0.002)
#' @family verification
#' @export
mysterycall_check_ratio_ci <- function(est, lower, upper, p = NULL, tol = 0.015,
                                       alpha = 0.05) {
  checkmate::assert_numeric(est, lower = 0)
  checkmate::assert_numeric(lower, lower = 0, len = length(est))
  checkmate::assert_numeric(upper, lower = 0, len = length(est))
  mid <- abs(sqrt(lower * upper) - est) <= tol
  cip <- if (is.null(p)) rep(NA, length(est)) else ((lower > 1 | upper < 1) == (p < alpha))
  data.frame(est = est, lower = lower, upper = upper, midpoint_ok = mid, ci_p_ok = cip)
}

#' Check that every quotation in a STROBE checklist occurs in the manuscript
#'
#' Extracts each passage between curly or straight double quotes in the
#' checklist and searches for it in the manuscript, both with tracked changes
#' accepted and with quotes, dashes and whitespace normalised. Catches a
#' checklist that still quotes text the revision removed.
#'
#' @param checklist_docx,manuscript_docx Paths to .docx (or text) files.
#' @param min_chars Ignore quoted passages shorter than this (labels like
#'   "yes"). Default `15`.
#' @return Data frame with `quote` and `found`; `attr(, "all_ok")` is `TRUE`
#'   when every quote is found, `FALSE` when any is missing, and `NA` (with a
#'   warning) when no quoted passage was extracted at all, since an empty audit
#'   checks nothing.
#' @examples
#' \dontrun{
#' mysterycall_audit_strobe_quotes("STROBE_checklist.docx", "manuscript.docx")
#' }
#' @family verification
#' @export
mysterycall_audit_strobe_quotes <- function(checklist_docx, manuscript_docx,
                                            min_chars = 15L) {
  ck <- .mc_docx_text(checklist_docx)
  ms <- .mc_normalise_text(gsub("\n", " ", .mc_docx_text(manuscript_docx)))
  q  <- regmatches(ck, gregexpr("\"[^\"\n]+\"", ck, perl = TRUE))[[1]]
  q  <- .mc_normalise_text(gsub("^\"|\"$", "", q))
  q  <- unique(q[nchar(q) >= min_chars])
  out <- data.frame(quote = q, found = vapply(q, grepl, logical(1), x = ms, fixed = TRUE),
                    row.names = NULL, stringsAsFactors = FALSE)
  attr(out, "all_ok") <- if (nrow(out)) all(out$found) else NA
  if (!nrow(out))
    warning("No quoted passage of ", min_chars, "+ characters was found in the ",
            "checklist; nothing was audited.", call. = FALSE)
  out
}
