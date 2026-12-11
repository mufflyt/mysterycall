#' Flag Records Whose Exclusion Label Contradicts the Outcome
#'
#' A quality-control check for three contradictions between the exclusion
#' reason and the call outcome, each a data-entry error that changes a
#' denominator if left in:
#' 1. an exclusion reason (anything other than `contact_value`) on a call
#'    that has a wait time, i.e. an appointment was obtained;
#' 2. an appointment recorded as offered (in `offered_col`) with no wait
#'    time; checked only when `offered_col` is given, because a reached office
#'    that offers no appointment is a valid outcome, not a contradiction;
#' 3. a Medicaid-specific reason (matching `medicaid_reason_pattern`) on a
#'    call in a non-Medicaid arm, when `arm_col` is given.
#'
#' @param data A data frame of mystery-caller records.
#' @param days_col Character scalar. Name of the wait-time column.
#'   Default `"business_days_until_appointment"`.
#' @param exclusion_col Character scalar. Name of the exclusion-reason column.
#'   Default `"reason_for_exclusions"`.
#' @param contact_value Character scalar. The value in `exclusion_col` that
#'   means the call succeeded (no exclusion). Default `"Able to contact"`.
#' @param select_cols Character vector of extra columns to include in the
#'   returned table. Default returns a standard audit set.
#' @param min_days Numeric scalar. Lower bound for the wait-time comparison
#'   (inclusive). Default `0` (any non-negative value is flagged).
#' @param output_dir Character scalar or `NULL`. Directory for the CSV output.
#'   `NULL` (default) writes to a session temp directory via
#'   [mysterycall_tempdir()]. Pass `NA` to skip writing entirely.
#' @param filename Character scalar. Output CSV file name.
#'   Default `"discrepancy_rows.csv"`.
#' @param arm_col Character scalar or `NULL`. Insurance-arm column; enables
#'   check 3. Default `NULL`.
#' @param offered_col Optional character scalar. Column recording whether an
#'   appointment was offered (yes/no). When given, rule 2 flags offered
#'   appointments with no wait time. Default `NULL` (rule 2 off).
#' @param medicaid_label Value of `arm_col` that marks the Medicaid arm.
#' @param medicaid_reason_pattern Regular expression (case-insensitive) that
#'   identifies a Medicaid-specific exclusion reason. Default `"medicaid"`.
#'
#' @return A [tibble::tibble()] of discrepant rows, sorted descending by the
#'   id column (if present), with a `rule` column naming the contradiction (a
#'   row breaking two rules appears twice). Returns a zero-row tibble
#'   (invisibly) when no discrepancies are found. Blank reasons count as no
#'   reason. Earlier versions ran only check 1.
#'
#' @section What this detects:
#' If a call is logged as excluded (e.g.
#' `reason_for_exclusions == "Physician not available"`) but also has a
#' non-negative `business_days_until_appointment`, the record is contradictory
#' -- an excluded call should not have a valid appointment wait time. These
#' rows must be resolved before analysis.
#'
#' @family quality control
#' @seealso [mysterycall_flag_repeat_physicians()] for duplicate-entry checks;
#'   [mysterycall_preflight_check()] for broader pre-analysis validation.
#' @importFrom dplyr filter arrange desc select all_of any_of
#' @importFrom utils write.csv
#' @importFrom checkmate assert_data_frame assert_string assert_names assert_number
#' @export
#'
#' @examples
#' df <- data.frame(
#'   physician_information          = c("Dr A", "Dr B", "Dr C"),
#'   id_number                      = c("001", "002", "003"),
#'   notes                          = c("Called twice", NA, "Left VM"),
#'   reason_for_exclusions          = c("Physician not available",
#'                                      "Able to contact",
#'                                      "Number disconnected"),
#'   business_days_until_appointment = c(5, 3, 0),
#'   stringsAsFactors = FALSE
#' )
#' # Dr A and Dr C are flagged: excluded but have a wait time >= 0
#' result <- mysterycall_flag_exclusion_discrepancy(df, output_dir = NA)
#' result
mysterycall_flag_exclusion_discrepancy <- function(
    data,
    days_col       = "business_days_until_appointment",
    exclusion_col  = "reason_for_exclusions",
    contact_value  = "Able to contact",
    select_cols    = c("physician_information", "id_number", "notes",
                       "reason_for_exclusions",
                       "business_days_until_appointment"),
    min_days       = 0,
    output_dir     = NULL,
    filename       = "discrepancy_rows.csv",
    arm_col        = NULL,
    offered_col    = NULL,
    medicaid_label = "Medicaid",
    medicaid_reason_pattern = "medicaid") {

  checkmate::assert_data_frame(data, min.rows = 0)
  checkmate::assert_string(days_col)
  checkmate::assert_string(exclusion_col)
  checkmate::assert_names(names(data), must.include = c(days_col, exclusion_col))
  checkmate::assert_string(contact_value)
  checkmate::assert_number(min_days)
  checkmate::assert_string(arm_col, null.ok = TRUE)
  if (!is.null(arm_col)) checkmate::assert_names(names(data), must.include = arm_col)
  checkmate::assert_string(offered_col, null.ok = TRUE)
  if (!is.null(offered_col)) checkmate::assert_names(names(data), must.include = offered_col)

  found <- .mc_exclusion_contradictions(data, days_col, exclusion_col, contact_value,
                                        min_days, arm_col, medicaid_label,
                                        medicaid_reason_pattern, offered_col)
  result <- tibble::as_tibble(data[found$row, , drop = FALSE])
  result$rule <- found$rule

  # Sort by id_number descending if present
  if ("id_number" %in% names(result)) {
    result <- dplyr::arrange(result, dplyr::desc(.data$id_number))
  }

  # Keep only the audit columns that exist in the data
  keep <- intersect(c(select_cols, "rule"), names(result))
  if (length(keep) > 0L) {
    result <- dplyr::select(result, dplyr::all_of(keep))
  }

  n_disc <- nrow(result)

  if (n_disc == 0L) {
    message("Quality check passed: no exclusion label contradicts its outcome.")
    return(invisible(result))
  }

  message(sprintf("Quality check: %d contradiction(s) between exclusion label and outcome (%s).",
                  n_disc, .mc_contradiction_summary(found)))

  # -- Write CSV unless explicitly skipped (output_dir = NA) -------------------
  if (!isTRUE(is.na(output_dir))) {
    if (is.null(output_dir)) {
      output_dir <- mysterycall_tempdir("quality_checks", create = TRUE)
    }
    if (!dir.exists(output_dir))
      dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

    out_path <- file.path(output_dir, filename)
    utils::write.csv(result, out_path, row.names = FALSE)
    message(sprintf("Discrepancy rows written to: %s", out_path))
  }

  result
}
