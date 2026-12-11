#' Paired within-unit differences between two arms
#'
#' For designs where each unit (physician, office) is called under both arms,
#' computes the difference `treatment - reference` within each unit, the
#' "each office is its own control" contrast. Repeat calls in one design cell
#' are averaged first, so a repeat attempt cannot enter a pair twice.
#'
#' Each `by` stratum is summarised over its unit-level pairs. The `"overall"`
#' row first collapses each unit to the mean of its stratum differences, so a
#' unit contributing three strata still counts once. A unit whose `by` value
#' is `NA` is left out of the stratum rows, with a warning giving the count,
#' but still counts in `"overall"`.
#'
#' @param data A data frame, one row per call.
#' @param outcome Character. Numeric outcome column (for example business days).
#' @param arm_col Character. Arm column.
#' @param unit_col Character. Unit identifier column.
#' @param arms Character of length 2: `c(treatment, reference)`.
#' @param by Optional character. Stratum column (for example scenario).
#' @param conf_level Confidence level for the t interval.
#'
#' @return A data frame, one row per stratum plus `"overall"`: `stratum`,
#'   `n_units`, `mean_treatment`, `mean_reference`, `mean_diff`, `conf_low`,
#'   `conf_high`, `p_t` (one-sample t), `p_wilcoxon` (signed rank) and `p_sign`
#'   (exact sign test). Tests are `NA` with fewer than 3 pairs. The unit-level
#'   pairs are in `attr(, "pairs")`.
#' @examples
#' d <- data.frame(npi = rep(1:6, each = 2), ins = rep(c("Medicaid", "BCBS"), 6),
#'                 days = c(30, 20, 25, 25, 40, 31, 12, 10, 33, 30, 50, 41))
#' mysterycall_within_unit_difference(d, "days", "ins", "npi", c("Medicaid", "BCBS"))
#' @export
mysterycall_within_unit_difference <- function(data, outcome, arm_col, unit_col, arms,
                                               by = NULL, conf_level = 0.95) {
  checkmate::assert_data_frame(data)
  checkmate::assert_names(names(data), must.include = c(outcome, arm_col, unit_col, by))
  checkmate::assert_character(arms, len = 2L, any.missing = FALSE, unique = TRUE)
  checkmate::assert_numeric(data[[outcome]], .var.name = outcome)
  missing_arm <- setdiff(arms, unique(data[[arm_col]]))
  if (length(missing_arm))
    stop("Arm(s) not found in `", arm_col, "`: ", paste(missing_arm, collapse = ", "),
         call. = FALSE)

  d <- data[data[[arm_col]] %in% arms & !is.na(data[[outcome]]), , drop = FALSE]
  strat <- if (is.null(by)) rep("all", nrow(d)) else as.character(d[[by]])
  key <- data.frame(unit = as.character(d[[unit_col]]), stratum = strat,
                    arm = as.character(d[[arm_col]]), stringsAsFactors = FALSE)
  # Integer cell ids from NA-keeping factors: no separator to collide with ids.
  cell <- as.integer(interaction(lapply(key, factor, exclude = NULL), drop = TRUE))
  first <- !duplicated(cell)
  cells <- key[first, , drop = FALSE]
  cells$value <- as.numeric(tapply(d[[outcome]], cell, mean)[as.character(cell[first])])
  tr <- cells[cells$arm == arms[1], ]; rf <- cells[cells$arm == arms[2], ]
  pairs <- merge(tr[, c("unit", "stratum", "value")], rf[, c("unit", "stratum", "value")],
                 by = c("unit", "stratum"), suffixes = c("_treatment", "_reference"))
  pairs$diff <- pairs$value_treatment - pairs$value_reference
  n_na <- length(unique(pairs$unit[is.na(pairs$stratum)]))
  if (n_na)
    warning(n_na, " unit(s) with NA in `", by, "` are left out of the stratum rows ",
            "but kept in the overall row.", call. = FALSE)

  summarise <- function(label, x, t, r) {
    n <- length(x)
    ok <- n >= 3L && stats::sd(x) > 0
    tt <- if (ok) stats::t.test(x, conf.level = conf_level) else NULL
    nz <- x[x != 0]
    data.frame(
      stratum = label, n_units = n,
      mean_treatment = if (n) mean(t) else NA_real_,
      mean_reference = if (n) mean(r) else NA_real_,
      mean_diff = if (n) mean(x) else NA_real_,
      conf_low = if (ok) tt$conf.int[1] else NA_real_,
      conf_high = if (ok) tt$conf.int[2] else NA_real_,
      p_t = if (ok) tt$p.value else NA_real_,
      p_wilcoxon = if (ok) suppressWarnings(stats::wilcox.test(x, exact = FALSE)$p.value) else NA_real_,
      p_sign = if (n >= 3L && length(nz)) stats::binom.test(sum(nz > 0), length(nz))$p.value else NA_real_,
      stringsAsFactors = FALSE)
  }
  rows <- lapply(sort(unique(pairs$stratum)), function(s) {
    k <- pairs$stratum %in% s
    summarise(s, pairs$diff[k], pairs$value_treatment[k], pairs$value_reference[k])
  })
  per_unit <- function(v) as.numeric(tapply(v, pairs$unit, mean))
  overall <- summarise("overall", per_unit(pairs$diff), per_unit(pairs$value_treatment),
                       per_unit(pairs$value_reference))
  out <- do.call(rbind, c(if (!is.null(by)) rows, list(overall)))
  rownames(out) <- NULL
  attr(out, "pairs") <- pairs
  out
}
