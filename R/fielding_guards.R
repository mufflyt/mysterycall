#' Flag protocol deviations in a two-call crossover audit
#'
#' For a study in which each unit (clinician or practice) receives two calls,
#' one per arm, flags per call the ways fielding can depart from the protocol:
#' the arm called first was not the arm assigned to go first, the two calls
#' were on the same day or closer together than the protocol's minimum gap, no
#' call time or caller was recorded, or the call was placed outside the
#' calling window. Nothing is dropped: the calls come back with flag columns
#' and a ledger that counts each deviation.
#'
#' Run it DURING fielding, not after. In the study this was written for, the
#' randomised order of the two insurance presentations was never used (the
#' same arm was called first for every unit), and that was found only when
#' the data were being accepted for analysis.
#'
#' @details
#' Flags, all logical and never `NA`:
#' \describe{
#'   \item{`dev_order_reversed`}{the unit's two calls fell on different days
#'     and the arm called first is not `assigned_first_col`. `FALSE` when the
#'     order cannot be determined; see `order_actual_first`.}
#'   \item{`dev_same_day`}{both calls on one date.}
#'   \item{`dev_under_min_gap`}{fewer than `min_gap_days` days apart
#'     (includes same-day calls).}
#'   \item{`dev_call_time_missing`}{the call has a date but no clock time.}
#'   \item{`dev_outside_window`}{a clock time before `window_start`, at or
#'     after `window_end`, or in `excluded_hours`.}
#'   \item{`dev_caller_missing`}{no caller recorded.}
#' }
#' Also added: `interval_days`, `order_actual_first` (the arm called first, or
#' `NA` when the calls were on one day or a date is missing) and
#' `called_second`. Clock times are read as stored; no time zone is resolved.
#'
#' @param data A data frame, one row per call.
#' @param unit_col Character. Column identifying the unit called twice.
#' @param arm_col Character. Column with the arm of each call (two arms).
#' @param call_time_col Character. Column with the call date, or date and
#'   time, as text (`"2026-08-24"` or `"2026-08-24 14:05"`) or `Date`/`POSIXct`.
#' @param assigned_first_col Optional character. Column with the arm assigned
#'   to be called first for the unit. Without it, order adherence is not
#'   assessed and `dev_order_reversed` is omitted.
#' @param caller_col Optional character. Column with the caller's identity.
#' @param group_col Optional character. Column (for example, the exposure
#'   group) by which the ledger also counts calls.
#' @param min_gap_days Integer. Minimum days between a unit's two calls.
#' @param window_start,window_end Integer hours (0 to 24). Calls before
#'   `window_start` or at or after `window_end` are outside the window.
#' @param excluded_hours Integer vector of hours inside the window during
#'   which calls should not be placed (for example `12` for a lunch hour).
#'
#' @return `data` with the columns above added. `attr(, "ledger")` is a data
#'   frame with one row per deviation: `deviation`, `calls`, `units`, and one
#'   `calls_<level>` column per arm and per `group_col` level.
#'
#' @examples
#' calls <- data.frame(
#'   npi = rep(c("A", "B", "C"), each = 2),
#'   insurance = rep(c("Medicaid", "Commercial"), 3),
#'   called = c("2026-08-24 09:10", "2026-08-26 10:00",   # A: Medicaid first
#'              "2026-08-24 12:30", "2026-08-24 16:00",   # B: same day
#'              "2026-08-26", "2026-08-24"),              # C: Commercial first, no times
#'   assigned_first = rep(c("Commercial", "Medicaid", "Commercial"), each = 2),
#'   caller = c("TG", "TG", "TG", NA, NA, NA)
#' )
#' out <- mysterycall_protocol_deviations(calls, "npi", "insurance", "called",
#'   assigned_first_col = "assigned_first", caller_col = "caller", excluded_hours = 12)
#' attr(out, "ledger")
#'
#' @seealso [mysterycall_check_design()], [mysterycall_caller_drift()]
#' @family quality control
#' @export
mysterycall_protocol_deviations <- function(data, unit_col, arm_col, call_time_col,
                                            assigned_first_col = NULL, caller_col = NULL,
                                            group_col = NULL, min_gap_days = 2L,
                                            window_start = 8L, window_end = 17L,
                                            excluded_hours = integer(0)) {
  checkmate::assert_data_frame(data, min.rows = 1)
  cols <- c(unit_col, arm_col, call_time_col, assigned_first_col, caller_col, group_col)
  checkmate::assert_names(names(data), must.include = cols)
  checkmate::assert_count(min_gap_days)
  checkmate::assert_int(window_start, lower = 0, upper = 24)
  checkmate::assert_int(window_end, lower = window_start, upper = 24)
  unit <- as.character(data[[unit_col]]); arm <- as.character(data[[arm_col]])
  if (anyNA(unit) || anyNA(arm)) stop("`", unit_col, "` and `", arm_col, "` may not be NA.", call. = FALSE)
  if (length(unique(arm)) != 2L) stop("`", arm_col, "` must have exactly two arms.", call. = FALSE)
  if (anyDuplicated(paste(unit, arm, sep = "\r")))
    stop("A unit has more than one call in the same arm; resolve duplicate calls first.", call. = FALSE)
  raw <- data[[call_time_col]]
  txt <- if (inherits(raw, "POSIXt")) format(raw, "%Y-%m-%d %H:%M") else as.character(raw)
  day <- as.Date(substr(txt, 1, 10), optional = TRUE)
  has_time <- !is.na(txt) & grepl("[0-9]{1,2}:[0-9]{2}", txt)
  hour <- suppressWarnings(as.integer(sub(".*[ T]([0-9]{1,2}):[0-9]{2}.*", "\\1", txt)))
  n <- nrow(data); interval <- rep(NA_integer_, n); first <- rep(NA_character_, n)
  for (u in unique(unit)) {
    i <- which(unit == u)
    if (length(i) == 2L && !anyNA(day[i])) {
      interval[i] <- as.integer(abs(diff(day[i])))
      if (day[i][1] != day[i][2]) first[i] <- arm[i][which.min(day[i])]
    }
  }
  out <- data
  out$interval_days <- interval
  out$order_actual_first <- first
  out$called_second <- !is.na(first) & arm != first
  if (!is.null(assigned_first_col)) {
    assigned <- as.character(data[[assigned_first_col]])
    bad <- unique(assigned[!is.na(assigned) & !assigned %in% unique(arm)])
    if (length(bad)) stop("`", assigned_first_col, "` holds values that are not arms: ",
                          paste(bad, collapse = ", "), call. = FALSE)
    out$dev_order_reversed <- !is.na(first) & !is.na(assigned) & first != assigned
  }
  out$dev_same_day <- interval %in% 0L
  out$dev_under_min_gap <- !is.na(interval) & interval < min_gap_days
  out$dev_call_time_missing <- !is.na(day) & !has_time
  out$dev_outside_window <- has_time & !is.na(hour) &
    (hour < window_start | hour >= window_end | hour %in% excluded_hours)
  if (!is.null(caller_col)) {
    who <- as.character(data[[caller_col]])
    out$dev_caller_missing <- is.na(who) | !nzchar(trimws(who))
  }
  dev <- setdiff(grep("^dev_", names(out), value = TRUE), names(data))   # the flags made here only
  by <- list(arm = arm); if (!is.null(group_col)) by[[group_col]] <- as.character(data[[group_col]])
  ledger <- do.call(rbind, lapply(dev, function(v) {
    row <- data.frame(deviation = v, calls = sum(out[[v]]), units = length(unique(unit[out[[v]]])),
                      stringsAsFactors = FALSE)
    for (b in by) for (lev in sort(unique(b[!is.na(b)])))
      row[[paste0("calls_", make.names(lev))]] <- sum(out[[v]] & b %in% lev)
    row
  }))
  attr(out, "ledger") <- ledger
  out
}

#' Identify the pairs in which every member is eligible, before any row is removed
#'
#' In a matched-pair study whose analytic population is "pairs in which both
#' members are eligible", eligibility is a property of the PAIR and must be
#' decided on the complete data. Decided after excluded calls have been
#' removed, a pair whose ineligible member has no surviving row looks fully
#' eligible and is let in. This function returns the eligible pairs and, by
#' requiring the number of rows every pair should contribute, refuses data
#' from which rows have already been removed.
#'
#' In the study this was written for, restricting after the exclusion step
#' admitted 181 pairs where the analysis plan declared 156.
#'
#' @param data A data frame with one row per call (or per member).
#' @param pair_col Character. Column identifying the matched pair.
#' @param eligible_col Character. Logical column (or `"TRUE"`/`"FALSE"`
#'   text); a pair is eligible only if it is `TRUE` on every one of its rows.
#' @param rows_per_pair Integer. Rows every pair contributes to the complete
#'   data (for example 4: two members, two calls each). Required: it is what
#'   detects that rows were removed before this was called.
#' @param expected_pairs Optional integer. The number of eligible pairs the
#'   analysis plan declares; a different count is an error.
#'
#' @return A vector of the eligible pair identifiers, in order of first
#'   appearance, with attributes `n_pairs` (all pairs) and `n_eligible`.
#'   Restrict with `data[data[[pair_col]] %in% pairs, ]` at any later stage.
#'
#' @examples
#' d <- data.frame(pair = rep(1:3, each = 4),
#'                 eligible = c(rep(TRUE, 4), TRUE, TRUE, FALSE, FALSE, rep(TRUE, 4)))
#' keep <- mysterycall_eligible_pairs(d, "pair", "eligible", rows_per_pair = 4)
#' keep
#' # After removing the ineligible member's rows, pair 2 would look eligible:
#' try(mysterycall_eligible_pairs(d[-(7:8), ], "pair", "eligible", rows_per_pair = 4))
#'
#' @seealso [mysterycall_gate_sap()], [mysterycall_check_design()]
#' @family quality control
#' @export
mysterycall_eligible_pairs <- function(data, pair_col, eligible_col, rows_per_pair,
                                       expected_pairs = NULL) {
  checkmate::assert_data_frame(data, min.rows = 1)
  checkmate::assert_names(names(data), must.include = c(pair_col, eligible_col))
  if (missing(rows_per_pair)) stop("`rows_per_pair` is required: it is how rows removed before ",
                                   "eligibility was decided are detected.", call. = FALSE)
  checkmate::assert_count(rows_per_pair, positive = TRUE)
  pair <- data[[pair_col]]
  if (anyNA(pair)) stop("`", pair_col, "` has missing values.", call. = FALSE)
  el <- data[[eligible_col]]
  if (!is.logical(el)) {
    txt <- toupper(trimws(as.character(el)))
    el <- ifelse(txt %in% "TRUE", TRUE, ifelse(txt %in% "FALSE", FALSE, NA))
  }
  if (anyNA(el)) stop("`", eligible_col, "` must be TRUE or FALSE on every row.", call. = FALSE)
  size <- table(pair)
  short <- names(size)[size != rows_per_pair]
  if (length(short))
    stop(length(short), " pair(s) do not have ", rows_per_pair, " rows (for example ", short[1],
         " has ", size[[short[1]]], "). Decide pair eligibility on the complete data, BEFORE ",
         "any call is excluded.", call. = FALSE)
  whole <- tapply(el, as.character(pair), all)
  keep <- unique(pair[as.character(pair) %in% names(whole)[whole]])
  if (!is.null(expected_pairs)) {
    checkmate::assert_count(expected_pairs)
    if (length(keep) != expected_pairs)
      stop("The analysis plan declares ", expected_pairs, " eligible pairs; the data hold ",
           length(keep), ".", call. = FALSE)
  }
  attr(keep, "n_pairs") <- length(size); attr(keep, "n_eligible") <- length(keep)
  keep
}

#' Apply signed adjudication ledgers to call records
#'
#' Resolves duplicate records and undeterminable outcomes only on the
#' authority of a signed ledger entry, never by a rule buried in code. A
#' RETIRED record is removed (one of two records entered for the same call).
#' An EXCLUDED call stays in the data with its exclusion code replaced by
#' `adjudicated_code`, and the original code is kept beside it. Every entry
#' must say why, who decided, and when; an unsigned entry stops the import, and
#' so does a duplicate that no entry resolves.
#'
#' @param data A data frame, one row per record.
#' @param record_col Character. Column with the unique record identifier.
#' @param key_col Character. Column with the call the record describes (for
#'   example a call slot); after retirement it must be unique.
#' @param retired Optional data frame of records to remove, with columns
#'   `record`, `key`, `reason`, `decided_by`, `decided_on`. `key` must be the
#'   key that record carries, so an entry cannot retire the wrong record.
#' @param excluded Optional data frame of calls to exclude, with columns
#'   `key`, `reason`, `decided_by`, `decided_on`.
#' @param exclusion_col Character. Column holding the exclusion code; needed
#'   when `excluded` is given.
#' @param adjudicated_code The code written to `exclusion_col` for excluded
#'   calls. It must not be one of `include_codes`.
#' @param include_codes Codes that mark a call as included in the analysis.
#'
#' @return `data` without the retired records. When `excluded` is given, the
#'   original codes are in `<exclusion_col>_original`. `attr(, "adjudication")`
#'   lists what was applied.
#'
#' @examples
#' rec <- data.frame(record = 1:5, slot = c(1, 2, 2, 3, 4), exclusions = c(0, 3, 3, NA, 0))
#' retired <- data.frame(record = 3, key = 2, reason = "double entry",
#'                       decided_by = "PI", decided_on = "2026-12-13")
#' excluded <- data.frame(key = 3, reason = "no exclusion code recorded",
#'                        decided_by = "PI", decided_on = "2026-12-13")
#' mysterycall_apply_adjudication(rec, "record", "slot", retired, excluded,
#'                                exclusion_col = "exclusions")
#'
#' @seealso [mysterycall_check_duplicates()], [mysterycall_apply_exclusion_crosswalk()]
#' @family data integrity
#' @export
mysterycall_apply_adjudication <- function(data, record_col, key_col, retired = NULL,
                                           excluded = NULL, exclusion_col = NULL,
                                           adjudicated_code = 99L,
                                           include_codes = c(0L, 7L, 9L, 10L)) {
  checkmate::assert_data_frame(data)
  checkmate::assert_names(names(data), must.include = c(record_col, key_col, exclusion_col))
  blank <- function(x) is.na(x) | !nzchar(trimws(as.character(x)))
  signed <- function(led, need, what) {
    checkmate::assert_data_frame(led, .var.name = what)
    miss <- setdiff(need, names(led))
    if (length(miss)) stop("The ", what, " ledger lacks column(s): ", paste(miss, collapse = ", "), call. = FALSE)
    for (v in c("reason", "decided_by", "decided_on"))
      if (any(blank(led[[v]]))) stop("An entry in the ", what, " ledger lacks a reason, a name or a date; ",
                                     "an unsigned adjudication is not applied.", call. = FALSE)
    led
  }
  rec <- as.character(data[[record_col]]); key <- as.character(data[[key_col]])
  if (anyDuplicated(rec)) stop("`", record_col, "` is not unique.", call. = FALSE)
  applied <- list(retired = 0L, excluded = 0L)
  if (!is.null(retired) && nrow(retired)) {
    retired <- signed(retired, c("record", "key", "reason", "decided_by", "decided_on"), "retired")
    hit <- match(as.character(retired$record), rec)
    if (anyNA(hit) || any(key[hit] != as.character(retired$key)))
      stop("The retired ledger names a record that is not in the data on that key.", call. = FALSE)
    data <- data[-hit, , drop = FALSE]; rec <- rec[-hit]; key <- key[-hit]
    applied$retired <- nrow(retired)
  }
  dup <- unique(key[duplicated(key)])
  if (length(dup))
    stop(length(dup), " call(s) are held by more than one record (", paste(utils::head(dup, 5), collapse = ", "),
         "). Name the record to set aside in the retired ledger; this function does not choose.", call. = FALSE)
  if (!is.null(excluded) && nrow(excluded)) {
    if (is.null(exclusion_col)) stop("`exclusion_col` is needed to apply the excluded ledger.", call. = FALSE)
    excluded <- signed(excluded, c("key", "reason", "decided_by", "decided_on"), "excluded")
    k <- as.character(excluded$key)
    if (anyDuplicated(k) || !all(k %in% key))
      stop("The excluded ledger names a call that is not in the data, or names one twice.", call. = FALSE)
    if (as.character(adjudicated_code) %in% as.character(include_codes))
      stop("`adjudicated_code` is one of `include_codes`; an excluded call would stay included.", call. = FALSE)
    data[[paste0(exclusion_col, "_original")]] <- data[[exclusion_col]]
    data[[exclusion_col]][key %in% k] <- adjudicated_code
    applied$excluded <- nrow(excluded)
  } else if (!is.null(exclusion_col)) {
    data[[paste0(exclusion_col, "_original")]] <- data[[exclusion_col]]
  }
  attr(data, "adjudication") <- applied
  data
}

#' Find random draws that are not reproducible
#'
#' Scans R, R Markdown and Quarto sources for calls that draw random numbers
#' and reports those not covered by a seed: a file that draws and never sets
#' one, a top-level draw that comes before the first seed, a `test_that()`
#' block that draws without setting its own, and a call to a function whose
#' seed argument defaults to `NULL` without passing one. It reads the files as
#' text and runs nothing; comments and quoted strings are ignored.
#'
#' Intended for a study repository's own test suite:
#' `expect_identical(nrow(mysterycall_check_seeds()), 0L)`.
#'
#' @details
#' This is a text scan. It cannot see a draw made inside a function from
#' another package that it does not list, and for draws inside function bodies
#' it checks only that the file sets a seed somewhere.
#'
#' @param path Directory to scan. In a git repository only tracked files are
#'   read; otherwise every file under `path`.
#' @param files Optional character vector of files (relative to `path`) to
#'   scan instead.
#' @param needs_seed_arg Names of functions whose seed defaults to `NULL`, so
#'   a call must pass `seed =`.
#' @param exclude Regular expression of file paths to skip.
#'
#' @return A data frame with one row per problem: `file`, `line` and
#'   `problem`. Zero rows when every draw is seeded.
#'
#' @examples
#' dir <- tempfile(); dir.create(dir)
#' writeLines(c("x <- rnorm(10)", "set.seed(1)"), file.path(dir, "late.R"))
#' writeLines(c("set.seed(1)", "x <- rnorm(10)"), file.path(dir, "ok.R"))
#' mysterycall_check_seeds(dir)
#'
#' @seealso [mysterycall_session_snapshot()], [mysterycall_check_dependencies()]
#' @family quality control
#' @export
mysterycall_check_seeds <- function(path = ".", files = NULL,
                                    needs_seed_arg = c("mysterycall_bootstrap_predictor_stability",
                                                       "mysterycall_bootstrap_ci", "mysterycall_icc",
                                                       "mysterycall_adjusted_power"),
                                    exclude = NULL) {
  checkmate::assert_directory_exists(path)
  if (is.null(files)) {
    git <- suppressWarnings(tryCatch(system2("git", c("-C", shQuote(path), "ls-files", shQuote("*.R"),
                                                       shQuote("*.Rmd"), shQuote("*.qmd")),
                                             stdout = TRUE, stderr = FALSE), error = function(e) character(0)))
    files <- if (length(git) && is.null(attr(git, "status"))) git else
      list.files(path, pattern = "[.](R|Rmd|qmd)$", recursive = TRUE)
  }
  if (!is.null(exclude)) files <- files[!grepl(exclude, files)]
  draw <- paste0("\\b(sample|sample\\.int|slice_sample|sample_n|rnorm|runif|rbinom|rnbinom|rnegbin|rlnorm|",
                 "rpois|rexp|rgamma|rbeta|rchisq|rmultinom|mvrnorm|rmvnorm|powerSim|powerCurve|bootMer|",
                 "simulateResiduals)\\s*\\(")
  seed <- "set\\.seed\\(|with_seed\\(|local_seed\\(|\\bseed\\s*="
  arg_rx <- if (length(needs_seed_arg)) paste0("\\b(", paste(needs_seed_arg, collapse = "|"), ")\\(") else NULL
  # drop quoted strings (escaped quotes inside them included), then comments
  code <- function(x) sub("#.*$", "", gsub("\"(\\\\.|[^\"\\\\])*\"|'(\\\\.|[^'\\\\])*'", "\"\"", x))
  found <- list()
  add <- function(f, l, p) found[[length(found) + 1L]] <<- data.frame(file = f, line = l, problem = p, stringsAsFactors = FALSE)
  for (f in files) {
    full <- file.path(path, f); if (!file.exists(full)) next
    x <- code(readLines(full, warn = FALSE)); d <- grep(draw, x); s <- grep(seed, x)
    if (length(d) && !length(s)) add(f, d[1], "draws random numbers and never sets a seed")
    depth <- cumsum(lengths(regmatches(x, gregexpr("\\{", x))) - lengths(regmatches(x, gregexpr("\\}", x))))
    top <- d[c(0, depth)[d] == 0]
    if (length(top) && length(s) && min(s) > min(top)) add(f, min(top), "top-level draw before the first seed")
    start <- grep("^test_that\\(", x)
    for (i in seq_along(start)) {
      end <- if (i < length(start)) start[i + 1L] - 1L else length(x)
      blk <- x[start[i]:end]
      if (any(grepl(draw, blk)) && !any(grepl(seed, blk))) add(f, start[i], "test block draws without setting its own seed")
    }
    if (!is.null(arg_rx)) for (i in grep(arg_rx, x)) {
      # the call's own argument list: from the function name to its balancing parenthesis
      rest <- sub(paste0(".*?", arg_rx), "(", paste(x[i:min(length(x), i + 40L)], collapse = " "), perl = TRUE)
      ch <- strsplit(rest, "")[[1]]; bal <- cumsum((ch == "(") - (ch == ")"))
      end <- which(bal == 0L)[1]; call <- if (is.na(end)) rest else substr(rest, 1L, end)
      if (!grepl("\\bseed\\s*=", call)) add(f, i, "call to a function whose seed defaults to NULL passes no seed")
    }
  }
  if (!length(found)) return(data.frame(file = character(0), line = integer(0), problem = character(0), stringsAsFactors = FALSE))
  out <- unique(do.call(rbind, found)); out[order(out$file, out$line), , drop = FALSE]
}
