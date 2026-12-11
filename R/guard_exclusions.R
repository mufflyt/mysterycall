# Rows whose exclusion label contradicts the outcome. Used by
# mysterycall_flag_exclusion_discrepancy() and mysterycall_clean_data().
# Returns a data frame with `row` and `rule`; a row can break several rules.
.mc_exclusion_contradictions <- function(data, days_col, exclusion_col,
                                         contact_value = "Able to contact",
                                         min_days = 0, arm_col = NULL,
                                         medicaid_label = "Medicaid",
                                         medicaid_reason_pattern = "medicaid",
                                         offered_col = NULL) {
  reason <- trimws(as.character(data[[exclusion_col]]))
  has_reason <- !is.na(reason) & nzchar(reason)
  wait <- suppressWarnings(as.numeric(data[[days_col]]))
  has_appt <- !is.na(wait) & wait >= min_days
  r1 <- which(has_appt & has_reason & reason != contact_value)
  # Reached but not offered an appointment is a valid outcome, not a
  # contradiction; only an appointment recorded as offered with no wait is.
  r2 <- integer(0)
  if (!is.null(offered_col) && offered_col %in% names(data)) {
    off <- tolower(trimws(as.character(data[[offered_col]])))
    r2 <- which(off %in% c("yes", "true", "1", "y") & is.na(wait))
  }
  r3 <- integer(0)
  if (!is.null(arm_col) && arm_col %in% names(data)) {
    arm <- as.character(data[[arm_col]])
    r3 <- which(!is.na(arm) & arm != medicaid_label & has_reason &
                  grepl(medicaid_reason_pattern, reason, ignore.case = TRUE))
  }
  rbind(
    data.frame(row = r1, rule = rep("exclusion reason but appointment obtained", length(r1))),
    data.frame(row = r2, rule = rep("appointment offered but no wait recorded", length(r2))),
    data.frame(row = r3, rule = rep("Medicaid reason on a non-Medicaid call", length(r3))),
    stringsAsFactors = FALSE)
}

.mc_contradiction_summary <- function(found) {
  tb <- table(found$rule)
  paste(sprintf("%s: %d", names(tb), as.integer(tb)), collapse = "; ")
}
