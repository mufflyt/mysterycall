#' Screen predictors one-at-a-time using univariate Poisson GLMs
#'
#' @name mysterycall_univariate_poisson_screen
NULL

#' Screen predictors with univariate Poisson GLMs
#'
#' For each predictor (excluding `outcome_col` and any `exclude_cols`), fits a
#' simple Poisson GLM (no random effects) using [stats::glm()] with
#' `family = poisson(link = "log")`. Predictors with only one unique value are
#' skipped with a message.
#'
#' The p-value is a term-level Wald chi-square test of every contrast of the
#' predictor jointly (`Term_DF` df), so a factor with three or more levels is
#' kept or dropped on the whole factor and relevelling cannot change the
#' decision. For a one-df predictor it equals the coefficient z-test p-value.
#'
#' Direction is descriptive: for a one-df predictor, positive estimates are
#' labelled `"Higher"` and negative `"Lower"`; a multi-df factor has no single
#' direction and is labelled `"Joint"`.
#'
#' @param data A data frame.
#' @param outcome_col Character scalar. The count or binary outcome column.
#' @param exclude_cols Character vector. Columns to exclude from the predictor
#'   loop. Default is `outcome_col` alone; supply additional columns as needed.
#' @param alpha Numeric. Significance threshold for the `$significant` table.
#'   Default `0.2`.
#' @param p_adjust_method Character scalar passed to [stats::p.adjust()] after
#'   all raw p-values are collected. `"none"` (default) skips adjustment and
#'   preserves existing behaviour. Common choices: `"BH"`, `"bonferroni"`,
#'   `"holm"`. When not `"none"`, a `P_Value_Adjusted` column is added to
#'   `$results` and significance is evaluated against the adjusted values.
#' @param output_dir Character scalar or `NULL`. Directory for CSV output.
#'   `NULL` uses [mysterycall_tempdir()]. Pass `NA` to skip writing.
#' @param filename Character scalar. CSV file name.
#'   Default `"univariate_poisson_screen.csv"`.
#'
#' @return A named list with four elements:
#' \describe{
#'   \item{`results`}{[tibble::tibble()] with columns `Variable`, `Term_DF`,
#'     `P_Value` (term-level), `Formatted_P_Value`, `Direction` for every
#'     predictor attempted.}
#'   \item{`significant`}{Subset of `results` where `P_Value < alpha`, sorted
#'     ascending by `P_Value`.}
#'   \item{`sentence`}{Character scalar summarising significant predictors.}
#'   \item{`alpha`}{The threshold used.}
#' }
#'
#' @family modeling helpers
#' @seealso [mysterycall_univariate_lmm_screen()],
#'   [mysterycall_interaction_screen()]
#' @importFrom stats glm poisson coef as.formula na.omit p.adjust
#' @importFrom utils write.csv
#' @importFrom checkmate assert_data_frame assert_string assert_names assert_number
#' @export
#'
#' @examples
#' set.seed(1)
#' df <- data.frame(
#'   wait_days = rpois(60, 10),
#'   insurance = rep(c("BCBS", "Medicaid"), 30),
#'   gender    = rep(c("M", "F"), 30),
#'   stringsAsFactors = FALSE
#' )
#' res <- mysterycall_univariate_poisson_screen(
#'   df, outcome_col = "wait_days", output_dir = NA
#' )
mysterycall_univariate_poisson_screen <- function(
    data,
    outcome_col     = "business_days_until_appointment",
    exclude_cols    = outcome_col,
    alpha           = 0.2,
    p_adjust_method = "none",
    output_dir      = NULL,
    filename        = "univariate_poisson_screen.csv") {

  checkmate::assert_data_frame(data, min.rows = 0)
  checkmate::assert_string(outcome_col)
  checkmate::assert_names(names(data), must.include = outcome_col)
  checkmate::assert_number(alpha, lower = 0, upper = 1)

  predictors <- setdiff(names(data), unique(exclude_cols))
  predictors <- predictors[nzchar(predictors)]

  rows <- lapply(predictors, function(var) {
    col_vals <- data[[var]]
    n_unique <- length(unique(stats::na.omit(col_vals)))
    if (n_unique < 2L) {
      message(sprintf(
        "Skipping '%s': only %d unique value(s).", var, n_unique
      ))
      return(NULL)
    }

    tryCatch({
      fml   <- stats::as.formula(sprintf("%s ~ %s", outcome_col, var))
      model <- stats::glm(fml, family = stats::poisson(link = "log"),
                          data = data)

      coef_tbl <- summary(model)$coefficients
      if (nrow(coef_tbl) < 2L) return(NULL)

      # Wald joint test over every contrast of the term, so a 3+ level
      # factor's decision cannot depend on the reference level. For one df
      # this is z^2 and gives the same p as the coefficient z-test.
      wald       <- .mc_wald_term(model)
      p_value    <- wald[["p"]]
      coef_value <- stats::coef(model)[2L]
      direction  <- if (wald[["df"]] > 1L) "Joint" else
        if (coef_value > 0) "Higher" else "Lower"

      data.frame(
        Variable        = var,
        Term_DF         = as.integer(wald[["df"]]),
        P_Value         = p_value,
        Formatted_P_Value = ifelse(p_value < 0.01, "<0.01",
                                   as.character(round(p_value, 2))),
        Direction       = direction,
        stringsAsFactors = FALSE
      )
    }, error = function(e) {
      message(sprintf("Skipping '%s': model failed (%s).", var,
                      conditionMessage(e)))
      NULL
    })
  })

  rows <- rows[!vapply(rows, is.null, logical(1L))]

  if (length(rows) == 0L) {
    results <- tibble::tibble(
      Variable          = character(),
      Term_DF           = integer(),
      P_Value           = numeric(),
      Formatted_P_Value = character(),
      Direction         = character()
    )
  } else {
    results <- tibble::as_tibble(do.call(rbind, rows))
  }

  if (!identical(p_adjust_method, "none")) {
    results$P_Value_Adjusted <- stats::p.adjust(results$P_Value,
                                                 method = p_adjust_method)
    results$P_Adjusted_Formatted <- ifelse(results$P_Value_Adjusted < 0.01,
      "<0.01", as.character(round(results$P_Value_Adjusted, 3)))
    sig_col <- "P_Value_Adjusted"
  } else {
    sig_col <- "P_Value"
  }
  significant <- results[results[[sig_col]] < alpha, , drop = FALSE]
  significant <- significant[order(significant[[sig_col]]), , drop = FALSE]

  if (nrow(significant) == 0L) {
    sentence <- sprintf("No significant predictors found (p < %.2f).", alpha)
  } else {
    correction_note <- if (!identical(p_adjust_method, "none"))
      sprintf(", %s-adjusted", p_adjust_method) else ""
    parts <- mapply(
      function(var, dir, pval) {
        sprintf("%s (%s, p=%s)", var, dir,
                ifelse(pval < 0.01, "<0.01", as.character(round(pval, 2))))
      },
      significant$Variable, significant$Direction, significant[[sig_col]],
      SIMPLIFY = TRUE
    )
    sentence <- sprintf(
      "Significant predictors (p < %.2f%s): %s.",
      alpha, correction_note, paste(parts, collapse = ", ")
    )
  }

  # Output
  if (!identical(output_dir, NA) && !identical(output_dir, NA_character_)) {
    if (is.null(output_dir)) {
      output_dir <- mysterycall_tempdir("univariate_poisson_screen",
                                        create = TRUE)
    }
    dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
    out_path <- file.path(output_dir, filename)
    utils::write.csv(results, out_path, row.names = FALSE)
    message(sprintf("Results written to %s", out_path))
  }

  list(
    results     = results,
    significant = tibble::as_tibble(significant),
    sentence    = sentence,
    alpha       = alpha
  )
}

# Wald chi-square test of every coefficient of the first model term jointly.
# Invariant to the factor's reference level (a linear reparameterisation).
.mc_wald_term <- function(fit) {
  asg  <- attr(stats::model.matrix(fit), "assign")
  b    <- stats::coef(fit)
  keep <- asg == 1L & !is.na(b)
  b    <- b[keep]
  V    <- stats::vcov(fit)[names(b), names(b), drop = FALSE]
  chisq <- as.numeric(crossprod(b, solve(V, b)))
  c(df = length(b), p = stats::pchisq(chisq, length(b), lower.tail = FALSE))
}
