#' Validate datasets against a YAML row contract
#'
#' A column dictionary says what each column means. It cannot say anything
#' about rows: how many there should be, which values must be unique, that
#' every matched pair holds exactly one row per arm, that the planned call
#' slots cover `1..n` exactly once, or that two files describe the same
#' people. Those are the invariants that carry a mystery-caller design. A
#' calling sheet that silently gained a row, a pair that lost its control, or
#' a record ID issued twice is not a column-level defect, and each one quietly
#' changes what the study is.
#'
#' The contract is a YAML file (or the equivalent list) with a `datasets`
#' block, one entry per dataset, and an optional `cross_dataset` block.
#'
#' @section Rules:
#'   Each dataset entry has a `path` (CSV, relative to `root`) unless the data
#'   frame is supplied through `data`, plus any of:
#'   \describe{
#'     \item{`rows`}{Exact row count.}
#'     \item{`unique`}{Columns whose values must not repeat.}
#'     \item{`non_empty`}{Columns with no `NA` or blank values.}
#'     \item{`domains`}{Map of column to allowed values.}
#'     \item{`group_size`}{`column` and `size`: every group has exactly `size`
#'       rows.}
#'     \item{`balanced_groups`}{`group` and `arm`: every group holds exactly
#'       one row per arm value (the invariant that makes a matched pair a
#'       pair).}
#'     \item{`id_coverage`}{`columns` and `max`: the values of the named
#'       columns, pooled, are the integers `1..max` exactly once each.}
#'     \item{`columns_differ`}{Two columns that must differ on every row (for
#'       example the first and second insurance arm of a crossover).}
#'     \item{`complete_form`}{`dictionary` (path to a REDCap data dictionary
#'       CSV) and `form_column` (default `"Form Name"`): every `*_complete`
#'       column must name a form in that dictionary. REDCap silently ignores a
#'       completion column for a form it does not have.}
#'   }
#'   Each `cross_dataset` entry has `left` and `right`, each with `dataset`
#'   (a name from `datasets`) or `path`, and `column`; the two key sets must
#'   be identical.
#'
#'   A rule that cannot be evaluated (missing column, unreadable file) is
#'   reported as a violation rather than skipped, and an unknown rule name is
#'   an error, because a silently skipped rule is a green check that means
#'   nothing.
#'
#' @param contract Path to a YAML contract (needs the \pkg{yaml} package) or
#'   the equivalent nested list.
#' @param root Directory that relative `path` entries are resolved against.
#'   Default `"."`.
#' @param data Optional named list of data frames, keyed by dataset name. A
#'   supplied data frame is used instead of reading that dataset's `path`.
#'
#' @details Every column is compared as character after converting, so `"7"`
#'   and `7` are the same value; CSV files are read with all columns as
#'   character and a literal `"NA"` kept as a value, because blankness is
#'   tested explicitly. Values are trimmed of surrounding whitespace for the
#'   `domains` and cross-dataset checks.
#'
#' @return A data frame with columns `dataset` and `violation`, one row per
#'   violation. Zero rows means the contract holds.
#'
#' @export
#'
#' @examples
#' sheet <- data.frame(
#'   npi  = c("1", "2", "3", "4"),
#'   pair = c("p1", "p1", "p2", "p2"),
#'   arm  = c("PE", "Non-PE", "PE", "PE")
#' )
#' contract <- list(datasets = list(sheet = list(
#'   rows = 4, unique = "npi",
#'   balanced_groups = list(group = "pair", arm = "arm")
#' )))
#' mysterycall_validate_row_contract(contract, data = list(sheet = sheet))
mysterycall_validate_row_contract <- function(contract, root = ".", data = NULL) {
  if (is.character(contract)) {
    checkmate::assert_string(contract)
    checkmate::assert_file_exists(contract)
    if (!requireNamespace("yaml", quietly = TRUE)) {
      stop("Reading a YAML contract needs the 'yaml' package.", call. = FALSE)
    }
    contract <- yaml::read_yaml(contract)
  }
  checkmate::assert_list(contract)
  checkmate::assert_string(root)
  checkmate::assert_list(data, types = "data.frame", names = "unique", null.ok = TRUE)
  if (is.null(contract$datasets) && is.null(contract$cross_dataset)) {
    stop("The contract has neither a `datasets` nor a `cross_dataset` block.", call. = FALSE)
  }
  known_rules <- c("path", "rows", "unique", "non_empty", "domains", "group_size",
                   "balanced_groups", "id_coverage", "columns_differ", "complete_form")

  as_chr <- function(df) {
    df[] <- lapply(df, as.character)
    df
  }
  read_csv_chr <- function(path) {
    utils::read.csv(path, colClasses = "character", check.names = FALSE,
                    na.strings = character(0))
  }
  # Returns a data frame, or a single violation string.
  load <- function(nm, spec) {
    if (!is.null(data[[nm]])) return(as_chr(data[[nm]]))
    if (is.null(spec$path)) return(sprintf("no data supplied and no path for '%s'", nm))
    path <- file.path(root, spec$path)
    if (!file.exists(path)) return(sprintf("file not found: %s", spec$path))
    df <- tryCatch(read_csv_chr(path), error = function(e) NULL)
    if (is.null(df)) "file could not be parsed as CSV" else df
  }

  findings <- list()
  note <- function(ds, msgs) {
    if (length(msgs)) findings[[length(findings) + 1L]] <<-
      data.frame(dataset = ds, violation = msgs, stringsAsFactors = FALSE)
  }

  loaded <- list()
  for (nm in names(contract$datasets)) {
    spec <- contract$datasets[[nm]]
    unknown <- setdiff(names(spec), known_rules)
    if (length(unknown)) {
      stop(sprintf("Dataset '%s' uses unknown rule(s): %s. Known rules: %s.", nm,
                   paste(unknown, collapse = ", "), paste(known_rules[-1], collapse = ", ")),
           call. = FALSE)
    }
    df <- load(nm, spec)
    if (is.character(df)) { note(nm, df); next }
    loaded[[nm]] <- df

    if (!is.null(spec$rows))            note(nm, .mc_rule_rows(df, spec$rows))
    if (!is.null(spec$unique))          note(nm, .mc_rule_unique(df, unlist(spec$unique)))
    if (!is.null(spec$non_empty))       note(nm, .mc_rule_non_empty(df, unlist(spec$non_empty)))
    if (!is.null(spec$domains))         note(nm, .mc_rule_domains(df, spec$domains))
    if (!is.null(spec$group_size))      note(nm, .mc_rule_group_size(df, spec$group_size))
    if (!is.null(spec$balanced_groups)) note(nm, .mc_rule_balanced(df, spec$balanced_groups))
    if (!is.null(spec$id_coverage))     note(nm, .mc_rule_id_coverage(df, spec$id_coverage))
    if (!is.null(spec$columns_differ))  note(nm, .mc_rule_columns_differ(df, spec$columns_differ))
    if (!is.null(spec$complete_form))   note(nm, .mc_rule_complete_form(df, spec$complete_form,
                                                                         root, read_csv_chr))
  }

  for (nm in names(contract$cross_dataset)) {
    spec <- contract$cross_dataset[[nm]]
    # Each side returns list(keys = ...) or list(error = "...").
    side <- function(s) {
      if (is.null(s$column)) return(list(error = "key_agreement: a side has no `column`"))
      df <- if (!is.null(s$dataset)) {
        if (!is.null(loaded[[s$dataset]])) loaded[[s$dataset]]
        else sprintf("key_agreement: dataset '%s' is not available", s$dataset)
      } else load(nm, s)
      if (is.character(df)) return(list(error = df))
      if (!s$column %in% names(df)) {
        return(list(error = sprintf("key_agreement: no column '%s'", s$column)))
      }
      list(keys = unique(trimws(df[[s$column]])))
    }
    l <- side(spec$left); r <- side(spec$right)
    if (!is.null(l$error) || !is.null(r$error)) { note(nm, c(l$error, r$error)); next }
    a <- l$keys; b <- r$keys
    only_a <- setdiff(a, b); only_b <- setdiff(b, a)
    if (length(only_a) || length(only_b)) {
      note(nm, sprintf("key sets disagree: %d only in left, %d only in right (e.g. %s)",
                       length(only_a), length(only_b),
                       paste(utils::head(c(only_a, only_b), 3L), collapse = ", ")))
    }
  }

  if (!length(findings)) {
    data.frame(dataset = character(0), violation = character(0), stringsAsFactors = FALSE)
  } else do.call(rbind, findings)
}

.mc_blank <- function(v) is.na(v) | !nzchar(trimws(v))

.mc_missing_cols <- function(rule, df, cols) {
  miss <- setdiff(cols, names(df))
  if (length(miss)) sprintf("%s: no column(s) %s", rule, paste(miss, collapse = ", "))
  else character(0)
}

.mc_rule_rows <- function(df, n) {
  if (nrow(df) == as.integer(n)) character(0)
  else sprintf("row count is %d, contract says %d", nrow(df), as.integer(n))
}

.mc_rule_unique <- function(df, cols) {
  out <- .mc_missing_cols("unique", df, cols)
  for (cn in intersect(cols, names(df))) {
    d <- sum(duplicated(df[[cn]]))
    if (d) out <- c(out, sprintf("'%s' has %d duplicate value(s)", cn, d))
  }
  out
}

.mc_rule_non_empty <- function(df, cols) {
  out <- .mc_missing_cols("non_empty", df, cols)
  for (cn in intersect(cols, names(df))) {
    b <- sum(.mc_blank(df[[cn]]))
    if (b) out <- c(out, sprintf("'%s' is blank in %d row(s)", cn, b))
  }
  out
}

.mc_rule_domains <- function(df, domains) {
  out <- .mc_missing_cols("domains", df, names(domains))
  for (cn in intersect(names(domains), names(df))) {
    bad <- setdiff(unique(trimws(df[[cn]])), as.character(unlist(domains[[cn]])))
    if (length(bad)) {
      out <- c(out, sprintf("'%s' has value(s) outside its domain: %s", cn,
                            paste(utils::head(bad, 5L), collapse = ", ")))
    }
  }
  out
}

.mc_rule_group_size <- function(df, spec) {
  cn <- spec$column
  if (is.null(cn) || is.null(spec$size)) return("group_size: needs `column` and `size`")
  if (!cn %in% names(df)) return(sprintf("group_size: no column(s) %s", cn))
  tb <- table(df[[cn]], useNA = "ifany")
  bad <- names(tb)[tb != as.integer(spec$size)]
  if (!length(bad)) return(character(0))
  sprintf("%d group(s) in '%s' are not size %d (e.g. %s)", length(bad), cn,
          as.integer(spec$size), paste(utils::head(bad, 5L), collapse = ", "))
}

.mc_rule_balanced <- function(df, spec) {
  g <- spec$group; a <- spec$arm
  if (is.null(g) || is.null(a)) return("balanced_groups: needs `group` and `arm`")
  miss <- .mc_missing_cols("balanced_groups", df, c(g, a))
  if (length(miss)) return(miss)
  tb <- table(df[[g]], df[[a]], useNA = "ifany")
  bad <- rownames(tb)[apply(tb, 1L, function(r) any(r != 1L))]
  if (!length(bad)) return(character(0))
  sprintf("%d group(s) in '%s' do not hold exactly one row per '%s' (e.g. %s)",
          length(bad), g, a, paste(utils::head(bad, 5L), collapse = ", "))
}

.mc_rule_id_coverage <- function(df, spec) {
  cols <- as.character(unlist(spec$columns))
  if (!length(cols) || is.null(spec$max)) return("id_coverage: needs `columns` and `max`")
  miss <- .mc_missing_cols("id_coverage", df, cols)
  if (length(miss)) return(miss)
  raw <- trimws(unlist(df[cols], use.names = FALSE))
  ids <- suppressWarnings(as.numeric(raw))
  if (any(is.na(ids) | ids != round(ids))) return("id_coverage: non-integer or blank id present")
  want <- seq_len(as.integer(spec$max))
  got <- sort(as.integer(ids))
  if (identical(got, want)) return(character(0))
  c(if (length(got) != length(want))
      sprintf("id_coverage: %d ids for a range of %d", length(got), length(want)),
    if (anyDuplicated(got))
      sprintf("id_coverage: %d duplicate id(s)", sum(duplicated(got))),
    if (length(setdiff(want, got)))
      sprintf("id_coverage: %d id(s) never issued", length(setdiff(want, got))),
    if (length(setdiff(got, want)))
      sprintf("id_coverage: %d id(s) outside 1..%d", length(setdiff(got, want)), length(want)))
}

.mc_rule_columns_differ <- function(df, cols) {
  cols <- as.character(unlist(cols))
  if (length(cols) != 2L) return("columns_differ: needs exactly two columns")
  miss <- .mc_missing_cols("columns_differ", df, cols)
  if (length(miss)) return(miss)
  n <- sum(df[[cols[1]]] == df[[cols[2]]], na.rm = TRUE)
  if (n) sprintf("'%s' equals '%s' in %d row(s)", cols[1], cols[2], n) else character(0)
}

.mc_rule_complete_form <- function(df, spec, root, reader) {
  cc <- grep("_complete$", names(df), value = TRUE)
  if (!length(cc)) return("complete_form: no *_complete column present")
  if (is.null(spec$dictionary)) return("complete_form: needs `dictionary`")
  dict <- file.path(root, spec$dictionary)
  if (!file.exists(dict)) return(sprintf("complete_form: dictionary not found: %s", spec$dictionary))
  d <- reader(dict)
  fc <- if (is.null(spec$form_column)) "Form Name" else spec$form_column
  if (!fc %in% names(d)) return(sprintf("complete_form: dictionary has no column '%s'", fc))
  forms <- unique(trimws(d[[fc]]))
  bad <- setdiff(sub("_complete$", "", cc), forms)
  if (!length(bad)) return(character(0))
  sprintf("completion column names form '%s', which is not in %s (forms: %s)",
          paste(bad, collapse = ", "), basename(spec$dictionary), paste(forms, collapse = ", "))
}
