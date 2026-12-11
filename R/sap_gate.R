# Analysis gates: functions that stop the analysis rather than report on it.
# A failed gate is an error whose message starts "GATE FAILED (<gate>)".

.mc_gate_fail <- function(gate, ...) {
  stop(sprintf("GATE FAILED (%s): %s\n  Fix the data or the code; do not relax the gate.",
               gate, paste0(...)), call. = FALSE)
}

.mc_norm_formula <- function(f) {
  s <- if (inherits(f, "formula")) paste(deparse(f, width.cutoff = 500L), collapse = " ")
       else paste(as.character(f), collapse = " ")
  gsub("\\s+", " ", trimws(s))
}

#' Freeze a statistical analysis plan and refuse models it does not name
#'
#' A prespecified analysis is only prespecified if the code that fits it is
#' checked against the plan. These three functions keep a plan in a small
#' plain-text lock file and stop the analysis when the formula about to be
#' fitted is not the one the plan names. The failure they prevent is real: a
#' power analysis reported a two-degree-of-freedom joint test of "any
#' ownership effect" as though it were the one-degree-of-freedom interaction
#' the plan named, and nothing in the code said otherwise.
#'
#' * `mysterycall_read_sap()` reads the lock file into a named list and, when
#'   the file records a hash, verifies it.
#' * `mysterycall_sap_hash()` computes the SHA-256 of the file body (every
#'   line except a `# sha256 = ...` line), to record in the file.
#' * `mysterycall_gate_sap()` compares a formula (and optionally a family)
#'   with the plan's entry and errors on any difference.
#'
#' @section Lock file format:
#'   One `key = value` per line. Lines starting with `#` and blank lines are
#'   ignored; only the first `=` splits, so values may contain `=` (as in
#'   `subset = medicaid == 1`). For an analysis called `<key>` the gate reads
#'   `<key>_formula` (required), `<key>_family` (optional) and returns
#'   `<key>_estimand`. To freeze the file, append the line
#'   `# sha256 = <mysterycall_sap_hash(path)>`; any later edit then fails
#'   `mysterycall_read_sap()` until the hash is regenerated, which makes an
#'   amendment a deliberate act.
#'
#'   ```
#'   waittime_primary_formula  = days ~ arm * insurance + (1 | pair)
#'   waittime_primary_family   = nbinom2
#'   waittime_primary_estimand = arm:insurance
#'   waittime_primary_scale    = incidence rate ratio
#'   ```
#'
#' @section Formula comparison:
#'   Formulas are compared as text after collapsing whitespace, so reformatting
#'   is safe but reordering terms (`b + a` for `a + b`) fails. That is
#'   deliberate: the gate checks that the code says what the plan says, not
#'   that the two are algebraically equivalent.
#'
#' @param path Path to the lock file.
#' @param verify Logical; when `TRUE` (default) and the file contains a
#'   `# sha256 = <hash>` line, error if the body no longer matches it.
#'   Requires the \pkg{digest} package when a hash line is present.
#' @param formula The formula about to be fitted (a formula or a string).
#' @param key The analysis name in the plan, e.g. `"waittime_primary"`.
#' @param family Optional family name (string) the code uses; checked against
#'   `<key>_family` when the plan has one.
#' @param sap The plan: a list from `mysterycall_read_sap()`, or a path to a
#'   lock file.
#'
#' @return
#' * `mysterycall_read_sap()`: named list of character values.
#' * `mysterycall_sap_hash()`: a 64-character hex string.
#' * `mysterycall_gate_sap()`: invisibly, the plan's `<key>_estimand` (or
#'   `NULL` when absent), so the term to report is read from the plan rather
#'   than typed again. Errors with `"GATE FAILED (sap)"` on a mismatch.
#'
#' @name mysterycall_sap
#' @export
#'
#' @examples
#' lock <- tempfile(fileext = ".lock")
#' writeLines(c(
#'   "# frozen 2026-01-15",
#'   "primary_formula  = days ~ arm + (1 | pair)",
#'   "primary_family   = nbinom2",
#'   "primary_estimand = arm"
#' ), lock)
#' sap <- mysterycall_read_sap(lock)
#' mysterycall_gate_sap(days ~ arm + (1 | pair), "primary", "nbinom2", sap = sap)
#' try(mysterycall_gate_sap(days ~ arm + age + (1 | pair), "primary", sap = sap))
mysterycall_read_sap <- function(path, verify = TRUE) {
  checkmate::assert_string(path)
  checkmate::assert_flag(verify)
  if (!file.exists(path)) .mc_gate_fail("sap", "no frozen analysis plan at ", path)
  raw <- readLines(path, warn = FALSE)
  hash_line <- grep("^#\\s*sha256\\s*=", raw, value = TRUE)
  if (verify && length(hash_line)) {
    recorded <- trimws(sub("^#\\s*sha256\\s*=", "", hash_line[length(hash_line)]))
    actual <- mysterycall_sap_hash(path)
    if (!identical(tolower(recorded), actual)) {
      .mc_gate_fail("sap", "the plan at ", path, " was edited after it was frozen ",
                    "(recorded sha256 ", recorded, ", actual ", actual, "). Record the ",
                    "amendment and regenerate the hash with mysterycall_sap_hash().")
    }
  }
  ln <- raw[!grepl("^\\s*#", raw) & nzchar(trimws(raw))]
  no_eq <- !grepl("=", ln, fixed = TRUE)
  if (any(no_eq)) {
    .mc_gate_fail("sap", "line(s) without 'key = value': ",
                  paste(utils::head(trimws(ln[no_eq]), 3L), collapse = " | "))
  }
  k <- trimws(sub("=.*$", "", ln))
  v <- trimws(sub("^[^=]*=", "", ln))
  if (any(!nzchar(k))) .mc_gate_fail("sap", "a line has an empty key")
  dup <- unique(k[duplicated(k)])
  if (length(dup)) {
    .mc_gate_fail("sap", "key(s) defined more than once: ", paste(dup, collapse = ", "),
                  ". Which one the analysis would use is ambiguous.")
  }
  stats::setNames(as.list(v), k)
}

#' @rdname mysterycall_sap
#' @export
mysterycall_sap_hash <- function(path) {
  checkmate::assert_file_exists(path)
  if (!requireNamespace("digest", quietly = TRUE)) {
    stop("mysterycall_sap_hash() needs the 'digest' package.", call. = FALSE)
  }
  body <- readLines(path, warn = FALSE)
  body <- body[!grepl("^#\\s*sha256\\s*=", body)]
  digest::digest(paste(body, collapse = "\n"), algo = "sha256", serialize = FALSE)
}

#' @rdname mysterycall_sap
#' @export
mysterycall_gate_sap <- function(formula, key, family = NULL, sap) {
  checkmate::assert_string(key, min.chars = 1L)
  checkmate::assert_string(family, null.ok = TRUE)
  if (is.character(sap)) sap <- mysterycall_read_sap(sap)
  checkmate::assert_list(sap, names = "unique")
  if (!(inherits(formula, "formula") || checkmate::test_string(formula))) {
    stop("`formula` must be a formula or a single string.", call. = FALSE)
  }
  fk <- paste0(key, "_formula")
  if (is.null(sap[[fk]])) .mc_gate_fail("sap", "the plan has no entry '", fk, "'")
  want <- .mc_norm_formula(sap[[fk]])
  got  <- .mc_norm_formula(formula)
  if (!identical(want, got)) {
    .mc_gate_fail("sap", "the model does not match the frozen analysis plan.\n",
                  "    plan: ", want, "\n    code: ", got, "\n  If the plan should ",
                  "change, amend it, record why, and regenerate its hash. Do not edit ",
                  "the plan to match an exploratory model.")
  }
  wf <- sap[[paste0(key, "_family")]]
  if (!is.null(family) && !is.null(wf) && !identical(trimws(wf), trimws(family))) {
    .mc_gate_fail("sap", key, " family: plan says ", wf, ", code uses ", family)
  }
  invisible(sap[[paste0(key, "_estimand")]])
}
