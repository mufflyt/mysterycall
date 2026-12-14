#' Render an audited participant flow from a study ledger
#'
#' @param ledger_path CSV with step, label, remaining, excluded, reason,
#'   unit, and run_id columns. First row has zero exclusions.
#' @param run_id Expected study run identifier.
#' @param unit Expected single analytical unit for this diagram.
#' @param expected_initial,expected_final Independent audited cohort counts.
#' @param save_dir Optional directory for timestamped figure and CSV copies.
#' @param title Plot title.
#' @param width,height Figure dimensions in inches.
#' @param dpi Raster resolution.
#' @param journal Figure profile; journal rules do not change counts.
#' @param analysis_ids Optional named list of actual model-frame IDs.
#' @param parent_ids Independently audited IDs of the terminal cohort.
#' @param models Named fitted models with stable IDs as model-frame row names.
#' @param exclusion_reasons Named list of ID-named reason vectors.
#' @return Invisibly, a list containing the specification, plot and ledger.
#' @export
mysterycall_participant_flow <- function(
    ledger_path, run_id, unit, expected_initial, expected_final,
    save_dir = NULL, title = "Participant flow",
    width = 9, height = 11, dpi = 600,
    journal = c("default", "obstetrics_gynecology", "laryngoscope"),
    analysis_ids = NULL, parent_ids = NULL,
    models = NULL, exclusion_reasons = NULL) {
  journal <- base::match.arg(journal)
  # Conservative internal export defaults, not mandated journal sizes.
  if (journal != "default") {
    if (base::missing(width)) width <- 7
    if (base::missing(height)) height <- 9
    if (base::missing(dpi)) dpi <- 1200
  }
  base::message("Figure journal profile: ", journal)
  base::message("Reading flow ledger: ", ledger_path, "; run: ", run_id)
  ledger <- utils::read.csv(ledger_path, stringsAsFactors = FALSE,
                            colClasses = "character")
  required <- c("step", "label", "remaining", "excluded", "reason",
                "unit", "run_id")
  if (!base::all(required %in% base::names(ledger)) ||
      base::nrow(ledger) < 2L) {
    base::stop("Incomplete flow ledger.", call. = FALSE)
  }
  if (base::length(unit) != 1L || base::length(run_id) != 1L ||
      base::anyNA(c(unit, run_id)) || !base::all(base::nzchar(c(unit, run_id))) ||
      !base::isTRUE(base::all(ledger$unit == unit &
                              ledger$run_id == run_id))) {
    base::stop("Mixed or incorrect unit/run identifier.", call. = FALSE)
  }
  for (field in c("step", "remaining", "excluded")) {
    vals <- base::suppressWarnings(base::as.numeric(ledger[[field]]))
    if (base::any(!base::is.finite(vals) | vals < 0 |
                  vals != base::trunc(vals))) {
      base::stop("Invalid counts: ", field, call. = FALSE)
    }
    ledger[[field]] <- vals
  }
  ledger <- ledger[base::order(ledger$step), , drop = FALSE]
  if (!base::all(ledger$step == base::seq_len(base::nrow(ledger))) ||
      base::anyNA(ledger$label) ||
      base::any(!base::nzchar(base::trimws(ledger$label))) ||
      base::anyDuplicated(ledger$label) ||
      ledger$excluded[1L] != 0 ||
      !base::isTRUE(ledger$remaining[1L] == expected_initial) ||
      !base::isTRUE(utils::tail(ledger$remaining, 1L) == expected_final)) {
    base::stop("Ledger sequence or audited endpoints disagree.",
               call. = FALSE)
  }
  if (base::anyNA(ledger$reason[-1L]) ||
      base::any(!base::nzchar(base::trimws(ledger$reason[-1L])))) {
    base::stop("Every transition needs an explicit reason.", call. = FALSE)
  }
  labels <- base::paste0(ledger$label, " (", unit, ")")
  spine <- stats::setNames(ledger$remaining, labels)
  exclusions <- base::lapply(base::seq.int(2L, base::nrow(ledger)),
    function(i) stats::setNames(ledger$excluded[i], ledger$reason[i]))
  base::names(exclusions) <- utils::head(labels, -1L)
  spec <- mysterycall_flow_spec(spine, exclusions, assert = TRUE)
  base::message("Validated all transitions and audited endpoints.")
  plot <- mysterycall_strobe_diagram(spec, title = title)
  if (journal != "default") {
    plot <- plot + ggplot2::theme(
      text = ggplot2::element_text(family = "sans", colour = "black"),
      plot.background = ggplot2::element_rect(fill = "white",
                                               colour = NA))
  }
  if (!base::is.null(models)) {
    if (!base::is.null(analysis_ids)) {
      base::stop("Supply models or analysis IDs, not both.")
    }
    analysis_ids <- base::lapply(models, function(model) {
      base::rownames(stats::model.frame(model))
    })
  }
  branches <- NULL
  if (!base::is.null(analysis_ids) || !base::is.null(parent_ids)) {
    valid_ids <- function(ids) {
      base::is.character(ids) && !base::anyNA(ids) &&
        base::all(base::nzchar(base::trimws(ids))) &&
        !base::anyDuplicated(ids)
    }
    if (!valid_ids(parent_ids) ||
        base::length(parent_ids) != expected_final ||
        !base::is.list(analysis_ids) ||
        !base::identical(base::sort(base::names(analysis_ids)),
                         c("availability", "wait_time"))) {
      base::stop("Invalid audited parent or analysis branches.")
    }
    for (ids in analysis_ids) {
      if (!valid_ids(ids) || !base::all(ids %in% parent_ids)) {
        base::stop("Invalid model-frame membership.")
      }
    }
    branches <- base::data.frame(
      analysis = base::names(analysis_ids),
      included = base::lengths(analysis_ids),
      not_analyzed = expected_final - base::lengths(analysis_ids))
    if (!base::is.null(exclusion_reasons)) {
      if (!base::setequal(base::names(exclusion_reasons),
                          base::names(analysis_ids))) {
        base::stop("Missing outcome exclusion reasons.")
      }
      for (nm in base::names(analysis_ids)) {
        reasons <- exclusion_reasons[[nm]]
        omitted <- base::setdiff(parent_ids, analysis_ids[[nm]])
        if (!base::is.character(reasons) ||
            base::anyDuplicated(base::names(reasons)) ||
            !base::setequal(base::names(reasons), omitted) ||
            base::anyNA(reasons) ||
            base::any(!base::nzchar(base::trimws(reasons)))) {
          base::stop("Outcome exclusion reasons do not reconcile: ", nm)
        }
      }
    }
    branch_labels <- base::sprintf(
      "%s: analyzed %s; not analyzed %s",
      branches$analysis, .fmt_count(branches$included),
      .fmt_count(branches$not_analyzed))
    plot <- plot + ggplot2::labs(
      caption = base::paste(
        "Outcome-specific populations (may overlap):",
        base::paste(branch_labels, collapse = "\\n"), sep = "\\n"))
    if (!base::is.null(exclusion_reasons)) {
      detail <- base::vapply(base::names(analysis_ids), function(nm) {
        counts <- base::table(exclusion_reasons[[nm]])
        base::paste(base::paste0(base::names(counts), ": ",
                                 base::as.integer(counts)), collapse = "; ")
      }, character(1))
      plot <- plot + ggplot2::labs(caption = base::paste(
        "Outcome-specific populations (may overlap):",
        base::paste(branch_labels, detail, sep = " — ",
                    collapse = "\\n"), sep = "\\n"))
    }
    base::message("Validated outcome-specific model-frame membership.")
  }
  paths <- character()
  if (!base::is.null(save_dir)) {
    base::dir.create(save_dir, recursive = TRUE, showWarnings = FALSE)
    stamp <- base::format(base::Sys.time(), "%Y%m%d_%H%M%OS6")
    stem <- base::file.path(save_dir, base::paste0("participant_flow_", journal, "_", stamp))
    paths <- base::paste0(stem, c(".pdf", ".png", ".tiff", ".csv"))
    for (path in paths[1:3]) {
      ggplot2::ggsave(path, plot = plot, width = width, height = height,
                      dpi = dpi, bg = "white")
      base::message("Saved: ", base::normalizePath(path))
    }
    utils::write.csv(ledger, paths[4L], row.names = FALSE)
    base::message("Saved: ", base::normalizePath(paths[4L]))
  }
  base::invisible(base::list(spec = spec, plot = plot, ledger = ledger,
                            paths = paths, journal = journal, branches = branches))
}
