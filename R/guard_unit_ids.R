#' Check that unit identifiers mean one physician each
#'
#' Two identifier errors silently change a mixed model or a paired analysis:
#' a unit called twice in the same arm (a duplicated call), and a name column
#' that does not map one-to-one onto the unit ID. Clustering on last name
#' merges different physicians who share it; one NPI recorded under two
#' spellings splits one physician into two clusters.
#'
#' @param data A data frame, one row per call.
#' @param unit_col Character. The unit identifier (for example `"npi"`).
#' @param name_col Optional character. A name column that should map
#'   one-to-one onto `unit_col`. Names are compared after trimming, collapsing
#'   spaces and lower-casing.
#' @param arm_col Optional character. With an arm, a duplicate is a second row
#'   for the same unit and arm; without one, any repeated unit is a duplicate.
#' @param action `"error"` (default) stops when any problem is found;
#'   `"report"` returns the problems.
#'
#' @return Invisibly, a data frame with `problem`, `n` and `examples`, one row
#'   per problem found (zero rows when the identifiers are clean).
#'
#' @export
#'
#' @examples
#' d <- data.frame(npi = c("1", "2", "3"), last = c("Lee", "Lee", "Ng"))
#' mysterycall_check_unit_ids(d, "npi", name_col = "last", action = "report")
mysterycall_check_unit_ids <- function(data, unit_col, name_col = NULL, arm_col = NULL,
                                       action = c("error", "report")) {
  action <- match.arg(action)
  checkmate::assert_data_frame(data)
  checkmate::assert_string(unit_col)
  checkmate::assert_string(name_col, null.ok = TRUE)
  checkmate::assert_string(arm_col, null.ok = TRUE)
  checkmate::assert_names(names(data), must.include = c(unit_col, name_col, arm_col))

  u <- trimws(as.character(data[[unit_col]]))
  blank <- is.na(u) | !nzchar(u)
  out <- list()
  add <- function(problem, keys) {
    if (length(keys)) out[[length(out) + 1L]] <<- data.frame(
      problem = problem, n = length(keys),
      examples = paste(utils::head(keys, 5L), collapse = "; "), stringsAsFactors = FALSE)
  }
  add(sprintf("missing '%s'", unit_col), which(blank))

  key <- if (is.null(arm_col)) u else paste(u, as.character(data[[arm_col]]), sep = " | ")
  dup <- unique(key[!blank & duplicated(key)])
  add(if (is.null(arm_col)) sprintf("'%s' repeated", unit_col)
      else sprintf("'%s' repeated within '%s'", unit_col, arm_col), dup)

  if (!is.null(name_col)) {
    m <- .mc_name_unit_map(data[[name_col]][!blank], u[!blank])
    add(sprintf("one '%s' maps to several '%s' (different physicians merged)",
                name_col, unit_col), m$name_to_many)
    add(sprintf("one '%s' maps to several '%s' (one physician split)",
                unit_col, name_col), m$unit_to_many)
  }

  res <- if (length(out)) do.call(rbind, out)
         else data.frame(problem = character(0), n = integer(0), examples = character(0))
  if (action == "error" && nrow(res))
    stop("Unit identifier problems:\n",
         paste(sprintf("  - %s: %d (e.g. %s)", res$problem, res$n, res$examples),
               collapse = "\n"), call. = FALSE)
  invisible(res)
}

.mc_norm_name <- function(x) tolower(gsub("\\s+", " ", trimws(as.character(x))))

.mc_name_unit_map <- function(name, unit) {
  n <- .mc_norm_name(name)
  ok <- !is.na(n) & nzchar(n)
  n <- n[ok]; unit <- unit[ok]
  per_name <- tapply(unit, n, function(v) length(unique(v)))
  per_unit <- tapply(n, unit, function(v) length(unique(v)))
  list(name_to_many = names(per_name)[per_name > 1L],
       unit_to_many = names(per_unit)[per_unit > 1L])
}

# Called by model helpers before fitting (1 | cluster_col). Clustering on a
# name column is only refused when the data also hold an NPI column showing the
# name does not identify one physician.
.mc_guard_cluster_id <- function(data, cluster_col) {
  if (is.null(cluster_col) || !cluster_col %in% names(data)) return(invisible(NULL))
  if (!.mc_is_name_col(cluster_col)) return(invisible(NULL))
  npi_col <- names(data)[tolower(names(data)) == "npi"]
  if (length(npi_col) != 1L || npi_col == cluster_col) return(invisible(NULL))
  u <- trimws(as.character(data[[npi_col]]))
  keep <- !is.na(u) & nzchar(u)
  m <- .mc_name_unit_map(data[[cluster_col]][keep], u[keep])
  if (length(m$name_to_many) || length(m$unit_to_many))
    stop(sprintf(paste0(
      "The random-effect column '%s' is a name, and it does not identify one ",
      "physician: %d name(s) map to several NPIs (e.g. %s) and %d NPI(s) carry ",
      "several names. Cluster on '%s' instead."),
      cluster_col, length(m$name_to_many),
      paste(utils::head(m$name_to_many, 3L), collapse = ", "),
      length(m$unit_to_many), npi_col), call. = FALSE)
  invisible(NULL)
}

.mc_is_name_col <- function(x)
  grepl("^(first|last|middle|sur)?_?name$|(^|[._])(first|last|full|physician|doctor|provider)_?name$|^(first|last)$",
        x, ignore.case = TRUE)

# Joining two arms (or a roster to its calls) on a name merges namesakes.
.mc_refuse_name_key <- function(by, allow_name_key) {
  keys <- unique(c(.resolve_by(by)$left, .resolve_by(by)$right))
  if (!allow_name_key && length(keys) && all(.mc_is_name_col(keys)))
    stop(sprintf(paste0("Join key %s is a name only. Two physicians can share a name and one ",
                        "physician can be spelled two ways; join on an ID such as NPI, or set ",
                        "allow_name_key = TRUE if a name join is intended."),
                 paste(sprintf("'%s'", keys), collapse = ", ")), call. = FALSE)
  invisible(NULL)
}
