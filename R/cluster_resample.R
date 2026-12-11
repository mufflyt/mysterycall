#' Draw one cluster bootstrap resample
#'
#' Samples whole clusters with replacement and returns every row of each
#' drawn cluster, which is the bootstrap unit when calls are nested in
#' physicians or practices. As many clusters are drawn as the data contain, so
#' the number of rows varies between resamples. A cluster drawn twice appears
#' twice, and the added column `.boot_cluster` (an integer `1..K` numbering the
#' draws) gives each copy its own id, for use as the grouping variable in a
#' model refitted on the resample.
#'
#' @param data A data frame.
#' @param cluster Name of the cluster id column. `NA` ids are refused: a row
#'   with no cluster cannot be resampled as part of one.
#' @param seed Optional integer seed. When supplied the draw is reproducible
#'   and the caller's random number stream is left exactly as it was; when
#'   `NULL` the draw uses, and advances, the caller's stream.
#'
#' @return A data frame with the columns of `data` plus `.boot_cluster`, and
#'   row names reset.
#' @examples
#' d <- data.frame(npi = c("a", "a", "b", "c"), y = c(1, 0, 1, 1))
#' mysterycall_cluster_resample(d, "npi", seed = 1)
#' @seealso [mysterycall_bootstrap_ci()], whose `cluster` argument uses this
#'   draw.
#' @export
mysterycall_cluster_resample <- function(data, cluster, seed = NULL) {
  checkmate::assert_data_frame(data, min.rows = 1L)
  checkmate::assert_string(cluster)
  checkmate::assert_choice(cluster, names(data))
  checkmate::assert_int(seed, null.ok = TRUE)
  if (".boot_cluster" %in% names(data)) {
    stop("`data` already has a `.boot_cluster` column.", call. = FALSE)
  }
  rows <- .mc_cluster_rows(data[[cluster]], cluster)
  if (!is.null(seed)) withr::local_seed(seed)
  draw <- .mc_cluster_draw(rows)
  out <- data[draw$idx, , drop = FALSE]
  out$.boot_cluster <- draw$boot
  rownames(out) <- NULL
  out
}

# Row indices of each cluster, in order of first appearance. Refuses NA ids.
.mc_cluster_rows <- function(cl, name = "cluster") {
  if (anyNA(cl)) {
    stop(sprintf("Cluster column `%s` has %d NA value(s); assign every row a cluster first.",
                 name, sum(is.na(cl))), call. = FALSE)
  }
  ids <- unique(cl)
  unname(split(seq_along(cl), factor(match(cl, ids), levels = seq_along(ids))))
}

# One draw of length(rows) clusters with replacement.
.mc_cluster_draw <- function(rows) {
  k <- length(rows)
  picked <- rows[sample.int(k, k, replace = TRUE)]
  list(idx = unlist(picked, use.names = FALSE),
       boot = rep.int(seq_len(k), lengths(picked)))
}
