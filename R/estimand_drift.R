#' Check that what is reported still matches what the plan names
#'
#' [mysterycall_gate_sap()] stops the analysis from fitting a formula the plan
#' does not name. Three other things can still drift between the plan, the
#' analysis code, and the manuscript, and none of them shows up in a model
#' summary:
#'
#' * **Scale drift**: the plan says an effect is reported as an incidence rate
#'   ratio, and the manuscript prints `"OR 1.31"` beside it. Both numbers are
#'   `exp(beta)`; only the label differs, and the label is prose.
#' * **Hard-coded scale**: a reporting frame in the code names its scale as a
#'   string literal (`scale = "odds ratio"`) instead of reading it from the
#'   plan, so the two can disagree without anything noticing.
#' * **Orphaned estimand**: the plan names an analysis that the code never
#'   reads, so the plan describes a larger study than the one reported.
#'
#' This reads declarations only. It fits nothing and needs no study data, so
#' it can run in continuous integration.
#'
#' @param sap The plan: a list from [mysterycall_read_sap()] or a path to a
#'   lock file. Each prespecified analysis `<a>` is recognised by an
#'   `<a>_estimand` entry; `<a>_scale`, `<a>_family` and `<a>_subset` are read
#'   when present.
#' @param source Character vector of paths to the analysis code (`.R`,
#'   `.Rmd`, `.qmd`), or `NULL` to skip the code checks. An analysis counts as
#'   read when the code indexes the plan object by any of its keys, as in
#'   `SAP[["primary_scale"]]`.
#' @param manuscript Character vector of paths to manuscript text (`.md`,
#'   `.txt`, `.qmd`), or `NULL` to skip the label check.
#' @param derived Optional declared derived quantities: a data frame (or path
#'   to a CSV) with at least a `scale` column. A derived quantity is a reading
#'   of a prespecified model that the plan does not name as its own analysis
#'   (for example one arm's main effect from an interaction model). Declaring
#'   it is what separates it from an unplanned comparison, which would look
#'   identical; its scale then counts as planned.
#' @param sap_symbol Name of the object that holds the plan in the analysis
#'   code. Default `"SAP"`.
#' @param scale_labels Named character vector mapping the abbreviations a
#'   manuscript prints to the scale names the plan uses. Default `OR`, `IRR`,
#'   `RR`, `HR`. A label is recognised only when followed by a number, as in
#'   `"IRR 1.42"`, `"OR = 0.81"` or `"HR [2.1]"`, and is matched case
#'   sensitively, so the word "or" is never read as an odds ratio.
#'
#' @return A data frame with one row per finding and columns `severity`
#'   (`"orphaned estimand"`, `"hard-coded scale"`, or `"scale drift"`),
#'   `item`, and `detail`. Zero rows means no drift. Attributes `plan` (one row
#'   per prespecified analysis), `manuscript` (every label found) and
#'   `derived` carry the inputs, so a report can show what was compared.
#'
#' @seealso [mysterycall_gate_sap()]
#' @export
#'
#' @examples
#' sap <- list(primary_estimand = "arm:insurance",
#'             primary_scale = "incidence rate ratio")
#' code <- tempfile(fileext = ".R")
#' writeLines('scale <- SAP[["primary_scale"]]', code)
#' ms <- tempfile(fileext = ".md")
#' writeLines("The interaction was OR 1.31 (95% CI 1.02 to 1.68).", ms)
#' mysterycall_estimand_drift(sap, source = code, manuscript = ms)
mysterycall_estimand_drift <- function(sap, source = NULL, manuscript = NULL,
                                       derived = NULL, sap_symbol = "SAP",
                                       scale_labels = c(OR = "odds ratio",
                                                        IRR = "incidence rate ratio",
                                                        RR = "risk ratio",
                                                        HR = "hazard ratio")) {
  if (is.character(sap)) sap <- mysterycall_read_sap(sap)
  checkmate::assert_list(sap, names = "unique")
  checkmate::assert_character(source, null.ok = TRUE, any.missing = FALSE)
  checkmate::assert_character(manuscript, null.ok = TRUE, any.missing = FALSE)
  checkmate::assert_string(sap_symbol, pattern = "^[A-Za-z.][A-Za-z0-9._]*$")
  checkmate::assert_character(scale_labels, names = "unique", min.len = 1L,
                              any.missing = FALSE)
  for (f in c(source, manuscript)) checkmate::assert_file_exists(f)
  if (is.character(derived)) {
    checkmate::assert_file_exists(derived)
    derived <- utils::read.csv(derived, colClasses = "character",
                               na.strings = character(0))
  }
  if (is.null(derived)) derived <- data.frame(scale = character(0))
  checkmate::assert_data_frame(derived)
  if (!"scale" %in% names(derived)) stop("`derived` needs a `scale` column.", call. = FALSE)

  # ---- what the plan names
  keys <- names(sap)
  decl <- "_(formula|family|subset|estimand|scale|function|horizon)$"
  base <- unique(sub("_estimand$", "", grep("_estimand$", keys, value = TRUE)))
  get <- function(b, k) {
    v <- sap[[paste0(b, "_", k)]]
    if (is.null(v)) NA_character_ else trimws(as.character(v))
  }
  plan <- data.frame(
    analysis = base,
    estimand = vapply(base, get, character(1), "estimand"),
    scale    = vapply(base, get, character(1), "scale"),
    family   = vapply(base, get, character(1), "family"),
    subset   = vapply(base, get, character(1), "subset"),
    stringsAsFactors = FALSE, row.names = NULL)

  rows <- list()
  add <- function(severity, item, detail) {
    rows[[length(rows) + 1L]] <<- data.frame(severity = severity, item = item,
                                             detail = detail, stringsAsFactors = FALSE)
  }

  # ---- what the code reads
  if (!is.null(source)) {
    txt <- unlist(lapply(source, readLines, warn = FALSE))
    one <- paste(txt, collapse = "\n")
    sym <- gsub(".", "\\.", sap_symbol, fixed = TRUE)
    pat <- paste0("(?<![A-Za-z0-9._])", sym, "\\[\\[\\s*[\"']([A-Za-z0-9_.]+)[\"']\\s*\\]\\]")
    hits <- regmatches(one, gregexpr(pat, one, perl = TRUE))[[1]]
    read_keys <- unique(sub(paste0("^.*\\[\\[\\s*[\"']([A-Za-z0-9_.]+)[\"'].*$"), "\\1", hits))
    read_analyses <- unique(sub(decl, "", read_keys))
    for (a in setdiff(plan$analysis, read_analyses)) {
      add("orphaned estimand", a,
          "The plan names this analysis; the analysis code never reads any of its keys.")
    }
    lit <- regmatches(txt, regexpr("\\bscale\\s*=\\s*[\"'][^\"']*[\"']", txt))
    for (s in unique(gsub("^scale\\s*=\\s*[\"']|[\"']$", "", lit))) {
      add("hard-coded scale", s,
          "A reporting frame names a scale as a literal instead of reading it from the plan.")
    }
  }

  # ---- what the manuscript prints
  ms <- data.frame(label = character(0), value = character(0),
                   reported_scale = character(0), stringsAsFactors = FALSE)
  if (!is.null(manuscript)) {
    mtxt <- paste(unlist(lapply(manuscript, readLines, warn = FALSE)), collapse = "\n")
    labs <- names(scale_labels)[order(-nchar(names(scale_labels)))]
    pat <- paste0("\\b(", paste(labs, collapse = "|"),
                  ")\\b\\s*[=:]?\\s*\\[?\\s*(-?[0-9]*\\.?[0-9]+)")
    m <- regmatches(mtxt, gregexpr(pat, mtxt, perl = TRUE))[[1]]
    if (length(m)) {
      lab <- sub(paste0("^(", paste(labs, collapse = "|"), ").*$"), "\\1", m)
      val <- sub("^.*?(-?[0-9]*\\.?[0-9]+)$", "\\1", m, perl = TRUE)
      ms <- data.frame(label = lab, value = val,
                       reported_scale = unname(scale_labels[lab]),
                       stringsAsFactors = FALSE)
    }
    allowed <- c(plan$scale, derived$scale)
    for (i in seq_len(nrow(ms))) {
      if (!ms$reported_scale[i] %in% allowed) {
        add("scale drift", sprintf("%s %s", ms$label[i], ms$value[i]),
            sprintf(paste0("The manuscript reports on the %s scale; no prespecified or ",
                           "declared-derived analysis uses it. Plan scales: %s."),
                    ms$reported_scale[i],
                    paste(unique(stats::na.omit(plan$scale)), collapse = "; ")))
      }
    }
  }

  out <- if (length(rows)) do.call(rbind, rows) else
    data.frame(severity = character(0), item = character(0), detail = character(0),
               stringsAsFactors = FALSE)
  attr(out, "plan") <- plan
  attr(out, "manuscript") <- ms
  attr(out, "derived") <- derived
  out
}
