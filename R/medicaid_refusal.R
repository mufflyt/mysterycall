#' Medicaid acceptance codebook
#'
#' The stable REDCap codes for the Medicaid acceptance question. Classifying
#' from these codes, rather than from the display label, means rewording a
#' choice in REDCap cannot silently turn refusals into non-refusals.
#'
#' @param accepted,refused,not_medicaid_call,undetermined Character. The code
#'   for each answer. Defaults match the standard mystery-caller instrument:
#'   1 = accepts Medicaid, 2 = does not accept Medicaid, 3 = not applicable
#'   because the call was commercial, 4 = no answer. Each must be a single,
#'   non-missing, non-empty value; a number is accepted and stored as text.
#'
#' @return A named character vector with elements `accepted`, `refused`,
#'   `not_medicaid_call` and `undetermined`.
#' @examples
#' mysterycall_medicaid_codes()
#' @family medicaid refusal
#' @export
mysterycall_medicaid_codes <- function(accepted = "1", refused = "2",
                                       not_medicaid_call = "3", undetermined = "4") {
  args <- list(accepted = accepted, refused = refused,
               not_medicaid_call = not_medicaid_call, undetermined = undetermined)
  bad <- names(args)[!vapply(args, function(v) length(v) == 1L && !is.na(v) &&
                               nzchar(as.character(v)), logical(1))]
  if (length(bad))
    stop("Each Medicaid code must be a single, non-missing, non-empty value; check: ",
         paste(bad, collapse = ", "), ".", call. = FALSE)
  codes <- c(accepted = accepted, refused = refused,
             not_medicaid_call = not_medicaid_call, undetermined = undetermined)
  checkmate::assert_character(codes, any.missing = FALSE, unique = TRUE)
  codes
}

.mc_status <- function(status) {
  s <- trimws(as.character(status))
  s[s == ""] <- NA_character_
  s
}

#' Validate Medicaid acceptance codes
#'
#' Fails closed on any code the codebook does not list, because an unknown code
#' means the instrument changed. With `require_refusal = TRUE` it also fails
#' when no refusal code appears at all: on a whole export that means either no
#' office refused (a finding) or the coding moved. On a subset (one practice,
#' one scenario) "nobody refused" is ordinary, so pass `FALSE` there.
#'
#' @param status Vector of Medicaid acceptance codes, one per call.
#' @param codes Named codebook from [mysterycall_medicaid_codes()].
#' @param require_refusal Logical. Require at least one refusal code.
#'
#' @return Invisibly, a table of the codes seen (including `NA`).
#' @examples
#' mysterycall_validate_medicaid_status(c("1", "2", "3", NA))
#' try(mysterycall_validate_medicaid_status(c("1", "9")))
#' @family medicaid refusal
#' @export
mysterycall_validate_medicaid_status <- function(status,
                                                 codes = mysterycall_medicaid_codes(),
                                                 require_refusal = TRUE) {
  checkmate::assert_flag(require_refusal)
  s <- .mc_status(status)
  seen <- sort(unique(stats::na.omit(s)))
  unknown <- setdiff(seen, codes)
  if (length(unknown))
    stop("Medicaid status has unrecognised code(s): ",
         paste(sprintf("'%s'", unknown), collapse = ", "),
         ". Update the codebook deliberately and re-check the refusal denominator ",
         "before trusting any estimate.", call. = FALSE)
  if (require_refusal && !codes[["refused"]] %in% seen)
    stop("Medicaid status contains no refusal code '", codes[["refused"]],
         "'. Either no office refused Medicaid, which would be a finding, or the ",
         "coding moved.", call. = FALSE)
  invisible(table(s, useNA = "ifany"))
}

#' Medicaid refusal indicator from coded answers
#'
#' Returns 1 for a refusal and 0 for acceptance among Medicaid calls with a
#' determinate answer. Calls with no recorded answer stay `NA`: "we never found
#' out" is not "they accepted".
#'
#' `non_medicaid` names the question being asked. For a refusal *rate* among
#' Medicaid callers a commercial call is undefined (`"na"`). In a *disparity*
#' comparison the commercial arm is the reference group that by construction
#' faces no Medicaid refusal, so it scores 0 (`"zero"`). A call coded
#' "not a Medicaid call" is treated as commercial whatever its insurance label;
#' use [mysterycall_medicaid_conflicts()] to list those rows. A call with `NA`
#' insurance stays `NA` under either setting unless it is coded "not a
#' Medicaid call": an unknown arm is not evidence of a commercial call.
#'
#' @inheritParams mysterycall_validate_medicaid_status
#' @param insurance Vector of insurance arms, one per call.
#' @param non_medicaid `"na"` or `"zero"`; see Details.
#' @param medicaid_label Character. The value of `insurance` that marks a
#'   Medicaid call.
#'
#' @return Integer vector of 1, 0 or `NA`.
#' @examples
#' mysterycall_medicaid_refused(c("2", "1", "4", "3"),
#'                              c("Medicaid", "Medicaid", "Medicaid", "BCBS"))
#' @family medicaid refusal
#' @export
mysterycall_medicaid_refused <- function(status, insurance,
                                         non_medicaid = c("na", "zero"),
                                         medicaid_label = "Medicaid",
                                         codes = mysterycall_medicaid_codes()) {
  non_medicaid <- match.arg(non_medicaid)
  if (length(status) != length(insurance))
    stop("`status` and `insurance` must be the same length.", call. = FALSE)
  mysterycall_validate_medicaid_status(status, codes, require_refusal = FALSE)
  s <- .mc_status(status)
  is_med <- !is.na(insurance) & insurance == medicaid_label
  definite <- !is.na(s) & s %in% codes[c("accepted", "refused")]
  not_med_call <- !is.na(s) & s == codes[["not_medicaid_call"]]

  out <- rep(NA_integer_, length(s))
  out[is_med & definite] <- as.integer(s[is_med & definite] == codes[["refused"]])
  commercial <- (!is.na(insurance) & !is_med) | not_med_call
  out[commercial] <- if (non_medicaid == "zero") 0L else NA_integer_
  out
}

#' Calls with a determinate Medicaid answer
#'
#' `mysterycall_medicaid_definite()` flags calls answered "accepts" or
#' "does not accept": the refusal denominator. `mysterycall_medicaid_disparity_scope()`
#' adds calls coded "not a Medicaid call", the rows a disparity comparison uses.
#'
#' @inheritParams mysterycall_validate_medicaid_status
#' @return Logical vector, never `NA`.
#' @examples
#' mysterycall_medicaid_definite(c("1", "2", "3", "4", NA))
#' mysterycall_medicaid_disparity_scope(c("1", "2", "3", "4", NA))
#' @family medicaid refusal
#' @export
mysterycall_medicaid_definite <- function(status, codes = mysterycall_medicaid_codes()) {
  s <- .mc_status(status)
  !is.na(s) & s %in% codes[c("accepted", "refused")]
}

#' @rdname mysterycall_medicaid_definite
#' @export
mysterycall_medicaid_disparity_scope <- function(status, codes = mysterycall_medicaid_codes()) {
  s <- .mc_status(status)
  !is.na(s) & s %in% codes[c("accepted", "refused", "not_medicaid_call")]
}

#' Rows where the Medicaid code contradicts the insurance arm
#'
#' Lists calls labelled Medicaid but coded "not a Medicaid call", and calls
#' labelled commercial but carrying a Medicaid answer. These are surfaced for
#' review rather than resolved by whichever field a script happens to test first.
#'
#' @inheritParams mysterycall_medicaid_refused
#' @param label Optional vector of display labels to carry into the output.
#'
#' @return A data frame with `row`, `code`, `insurance`, `label` and `reason`;
#'   zero rows when nothing conflicts.
#' @examples
#' mysterycall_medicaid_conflicts(c("3", "1", "1"), c("Medicaid", "BCBS", "Medicaid"))
#' @family medicaid refusal
#' @export
mysterycall_medicaid_conflicts <- function(status, insurance, label = NULL,
                                           medicaid_label = "Medicaid",
                                           codes = mysterycall_medicaid_codes()) {
  if (length(status) != length(insurance) ||
      (!is.null(label) && length(label) != length(status)))
    stop("`status`, `insurance` and `label` (when given) must be the same length.",
         call. = FALSE)
  s <- .mc_status(status)
  med <- !is.na(insurance) & insurance == medicaid_label
  i <- which((med & !is.na(s) & s == codes[["not_medicaid_call"]]) |
             (!med & !is.na(s) & s %in% codes[c("accepted", "refused")]))
  data.frame(
    row = i, code = s[i], insurance = insurance[i],
    label = if (is.null(label)) rep(NA_character_, length(i)) else label[i],
    reason = ifelse(med[i], "labelled Medicaid, coded as not a Medicaid call",
                            "labelled non-Medicaid, coded with a Medicaid answer"),
    stringsAsFactors = FALSE)
}

#' Medicaid refusal rate, on one or two denominators
#'
#' The refusal rate among Medicaid calls with a determinate answer. When
#' `reached` is given, also the rate among Medicaid calls that reached a live
#' person, a denominator the commercial arm shares; reviewers may ask for both.
#'
#' @inheritParams mysterycall_medicaid_refused
#' @param reached Optional logical vector, `TRUE` where the call reached a live
#'   person. A refusal outside it is an error.
#'
#' @return A list with `numerator`, `denominator` and `pct` (determinate
#'   answers), plus `reached_denominator` and `reached_pct` when `reached` is
#'   supplied.
#' @examples
#' st <- c("2", "1", "1", "4", "3")
#' ins <- c("Medicaid", "Medicaid", "Medicaid", "Medicaid", "BCBS")
#' mysterycall_medicaid_refusal_rate(st, ins, reached = c(TRUE, TRUE, TRUE, TRUE, TRUE))
#' @family medicaid refusal
#' @export
mysterycall_medicaid_refusal_rate <- function(status, insurance, reached = NULL,
                                              medicaid_label = "Medicaid",
                                              codes = mysterycall_medicaid_codes()) {
  r <- mysterycall_medicaid_refused(status, insurance, "na", medicaid_label, codes)
  den <- sum(!is.na(r)); num <- sum(r, na.rm = TRUE)
  out <- list(numerator = num, denominator = den,
              pct = if (den > 0) 100 * num / den else NA_real_)
  if (!is.null(reached)) {
    checkmate::assert_logical(reached, any.missing = FALSE, len = length(r))
    if (any(r == 1L & !reached, na.rm = TRUE))
      stop("Some refusals fall outside `reached`; a refusal requires reaching a person.",
           call. = FALSE)
    med <- !is.na(insurance) & insurance == medicaid_label &
      !(.mc_status(status) %in% codes[["not_medicaid_call"]])
    rden <- sum(med & reached)
    out$reached_denominator <- rden
    out$reached_pct <- if (rden > 0) 100 * num / rden else NA_real_
  }
  out
}
