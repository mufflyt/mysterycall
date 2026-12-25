#' Look up live phone-line status via RealPhoneValidation (Turbo V3)
#'
#' Queries the RealPhoneValidation (RPV) Turbo API for the carrier-level live
#' status of US telephone numbers. Unlike [mysterycall_no_longer_in_service()],
#' which places a short Twilio call, this lookup is a *passive carrier query*:
#' it does **not** ring the telephone, which makes it appropriate for validating
#' publicly listed physician-office numbers in observational research without
#' disturbing the practice.
#'
#' RPV Turbo returns a connected / disconnected status for mobile, traditional
#' landline, and VoIP numbers, plus the carrier name and a mobile/landline
#' indicator. It is the recommended service for physician-office numbers because
#' it documents US landline and VoIP coverage, which some alternatives leave
#' unconfirmed for live status.
#'
#' @section Endpoint and credentials:
#'   The RPV Turbo API is a single HTTP `GET` per number with query parameters
#'   `token`, `phone` (10 US digits), and `output=json`. The exact Turbo V3
#'   endpoint path can change between RPV product tiers, so it is exposed as
#'   `base_url`; confirm the current path against your RPV account documentation
#'   and override `base_url` if it differs from the default. Supply your token
#'   through the `token` argument or the `REALPHONEVALIDATION_TOKEN` environment
#'   variable. Credentials are never written to disk or logged by this function.
#'
#' @section Billing and inconclusive results:
#'   RPV may charge for inconclusive lookups (for example `"unreachable"`,
#'   `"busy"`, or `"unknown"`). This function reports the raw status so those
#'   outcomes are auditable; it does not suppress or retry them. Confirm the
#'   billing policy for inconclusive lookups with RPV before a production run.
#'
#' @param phone Character vector of phone-number strings (NAs allowed). Common
#'   formats are accepted (`"(303) 555-1212"`, `"303-555-1212"`, bare 10 digits,
#'   or a leading country-code `"1"`); the value is reduced to 10 US digits
#'   before the lookup. Numbers that are not reducible to 10 digits are returned
#'   with status `"invalid_format"` and are **not** sent to the API.
#' @param token RPV API token. Defaults to the `REALPHONEVALIDATION_TOKEN`
#'   environment variable.
#' @param base_url RPV Turbo endpoint. Defaults to the documented Turbo path;
#'   override to match your RPV product tier if needed.
#' @param pause Seconds to wait between successive API calls, to respect RPV
#'   rate limits. Defaults to `0`.
#'
#' @return A data frame with one row per element of `phone` and columns:
#'   \describe{
#'     \item{`phone`}{The original input string.}
#'     \item{`phone_clean`}{The 10-digit number sent to the API, or `NA` when
#'       the input could not be reduced to 10 US digits.}
#'     \item{`rpv_status`}{Raw status string returned by RPV (for example
#'       `"connected"`, `"disconnected-75"`, `"unreachable"`), `"invalid_format"`
#'       for numbers never sent, or `"api_error"` on an HTTP or parse failure.}
#'     \item{`rpv_connected`}{Logical. `TRUE` when `rpv_status` begins with
#'       `"connected"`, `FALSE` when it begins with `"disconnected"`, and `NA`
#'       for every other (inconclusive, invalid, or error) outcome.}
#'     \item{`rpv_line_type`}{`"mobile"` when RPV reports `iscell = "Y"`,
#'       `"landline"` when `iscell = "N"` (non-mobile; a VoIP line may report as
#'       either), or `NA` when unknown.}
#'     \item{`rpv_carrier`}{Carrier name reported by RPV, or `NA`.}
#'     \item{`rpv_error`}{Error text from RPV, or an HTTP status description,
#'       when the lookup failed; otherwise `NA`.}
#'   }
#'
#' @seealso [mysterycall_validate_phone()] for offline NANP syntactic
#'   validation; [mysterycall_no_longer_in_service()] for Twilio dialing
#'   validation (which rings the line).
#' @family phone_validation
#' @export
#'
#' @examples
#' # Requires an active RealPhoneValidation token.
#' \dontrun{
#' mysterycall_live_phone_status(
#'   c("(303) 555-1212", "212-555-1234", NA),
#'   token = Sys.getenv("REALPHONEVALIDATION_TOKEN")
#' )
#' }
mysterycall_live_phone_status <- function(phone,
                                          token    = Sys.getenv("REALPHONEVALIDATION_TOKEN"),
                                          base_url = "https://api.realvalidation.com/rpvWebService/Turbo.php",
                                          pause    = 0) {
  if (!is.character(phone)) {
    stop("`phone` must be a character vector.", call. = FALSE)
  }
  if (!is.character(token) || length(token) != 1L || is.na(token) ||
      !nzchar(token)) {
    stop(
      "`token` is required. Supply it directly or set the ",
      "`REALPHONEVALIDATION_TOKEN` environment variable.",
      call. = FALSE
    )
  }
  if (!is.character(base_url) || length(base_url) != 1L || !nzchar(base_url)) {
    stop("`base_url` must be a single non-empty string.", call. = FALSE)
  }
  if (!is.numeric(pause) || length(pause) != 1L || is.na(pause) || pause < 0) {
    stop("`pause` must be a single non-negative number.", call. = FALSE)
  }

  n <- length(phone)
  clean <- .mc_phone_digits(phone)
  clean <- ifelse(!is.na(clean) & nchar(clean) == 10L, clean, NA_character_)

  lookup_one <- function(digits) {
    # Numbers that are not valid 10-digit US numbers are never sent to the API.
    if (is.na(digits)) {
      return(list(
        status    = "invalid_format",
        connected = NA,
        line_type = NA_character_,
        carrier   = NA_character_,
        error     = NA_character_
      ))
    }

    res <- tryCatch(
      httr::GET(
        base_url,
        query = list(token = token, phone = digits, output = "json")
      ),
      error = function(e) e
    )

    if (inherits(res, "error")) {
      return(list(
        status    = "api_error",
        connected = NA,
        line_type = NA_character_,
        carrier   = NA_character_,
        error     = conditionMessage(res)
      ))
    }

    if (httr::status_code(res) != 200L) {
      return(list(
        status    = "api_error",
        connected = NA,
        line_type = NA_character_,
        carrier   = NA_character_,
        error     = paste0("HTTP ", httr::status_code(res))
      ))
    }

    body <- httr::content(res, as = "text", encoding = "UTF-8")
    parsed <- tryCatch(
      jsonlite::fromJSON(body, simplifyVector = TRUE),
      error = function(e) e
    )
    if (inherits(parsed, "error") || !is.list(parsed)) {
      return(list(
        status    = "api_error",
        connected = NA,
        line_type = NA_character_,
        carrier   = NA_character_,
        error     = "Unparseable API response"
      ))
    }

    raw_status <- .mc_scalar_chr(parsed$status)
    status     <- if (is.na(raw_status)) "api_error" else tolower(trimws(raw_status))
    iscell     <- toupper(trimws(.mc_scalar_chr(parsed$iscell)))

    connected <- if (grepl("^connected", status)) {
      TRUE
    } else if (grepl("^disconnected", status)) {
      FALSE
    } else {
      NA
    }

    line_type <- switch(iscell,
      "Y" = "mobile",
      "N" = "landline",
      NA_character_
    )

    list(
      status    = status,
      connected = connected,
      line_type = line_type,
      carrier   = .mc_scalar_chr(parsed$carrier),
      error     = if (identical(status, "error")) {
        .mc_scalar_chr(parsed$error_text)
      } else {
        NA_character_
      }
    )
  }

  results <- vector("list", n)
  for (i in seq_len(n)) {
    results[[i]] <- lookup_one(clean[[i]])
    if (pause > 0 && i < n) {
      Sys.sleep(pause)
    }
  }

  data.frame(
    phone         = phone,
    phone_clean   = clean,
    rpv_status    = vapply(results, `[[`, character(1L), "status"),
    rpv_connected = vapply(results, `[[`, logical(1L), "connected"),
    rpv_line_type = vapply(results, `[[`, character(1L), "line_type"),
    rpv_carrier   = vapply(results, `[[`, character(1L), "carrier"),
    rpv_error     = vapply(results, `[[`, character(1L), "error"),
    stringsAsFactors = FALSE,
    row.names        = NULL
  )
}

# Coerce a possibly-NULL/empty/multi-element API field to a single character
# scalar, mapping absent or blank values to NA_character_.
.mc_scalar_chr <- function(x) {
  if (is.null(x) || length(x) == 0L) {
    return(NA_character_)
  }
  x <- as.character(x[[1L]])
  if (is.na(x) || !nzchar(trimws(x))) NA_character_ else x
}
