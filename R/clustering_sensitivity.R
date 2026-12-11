#' Does an interaction survive clustering of units within practices?
#'
#' When several physicians share a practice (and so a scheduler), the primary
#' physician random intercept may understate dependence. This refits the full
#' and reduced fixed-effect models under four random-effect structures and
#' reports the likelihood-ratio test of the full model in each:
#'
#' * `primary`: `(1 | unit)`.
#' * `nested`: `(1 | cluster/unit)`, the correct check; it keeps both levels.
#' * `cluster_only`: `(1 | cluster)`. It replaces rather than nests the unit
#'   term, so it discards unit identity and usually fits worse. It is reported
#'   so that a worse-fitting model is not mistaken for a stricter one.
#' * `one_unit_per_cluster`: `(1 | unit)` on all calls of one unit per cluster
#'   (the unit with the most calls; ties broken by identifier).
#'
#' @param data A data frame, one row per call.
#' @param full,reduced Two-sided fixed-effect formulas without random terms,
#'   for example `bd ~ insurance * scenario` and `bd ~ insurance + scenario`.
#' @param unit_col,cluster_col Character. Unit and cluster identifier columns.
#' @param family A glmmTMB family. Default `glmmTMB::nbinom2()`.
#'
#' @return A data frame, one row per structure: `model`, `n`, `n_units`,
#'   `n_clusters`, `lrt_p`, `aic_full`. `attr(, "sharing")` gives the number of
#'   clusters, the number holding more than one unit, and the calls in them;
#'   `attr(, "models")` holds the fitted full models.
#' @examplesIf requireNamespace("glmmTMB", quietly = TRUE)
#' set.seed(1)
#' d <- data.frame(npi = rep(1:40, each = 4),
#'                 practice = rep(rep(1:25, length.out = 40), each = 4),
#'                 ins = rep(c("A", "B"), 80), sc = rep(c("x", "x", "y", "y"), 40))
#' d$bd <- stats::rnbinom(160, mu = 30, size = 3)
#' mysterycall_clustering_sensitivity(d, bd ~ ins * sc, bd ~ ins + sc, "npi", "practice")
#' @export
mysterycall_clustering_sensitivity <- function(data, full, reduced, unit_col, cluster_col,
                                               family = NULL) {
  if (!requireNamespace("glmmTMB", quietly = TRUE))
    stop("Package 'glmmTMB' is required.", call. = FALSE)
  checkmate::assert_data_frame(data)
  checkmate::assert_formula(full); checkmate::assert_formula(reduced)
  checkmate::assert_names(names(data), must.include = c(unit_col, cluster_col))
  if (is.null(family)) family <- glmmTMB::nbinom2()
  if (any(is.na(data[[unit_col]]) | is.na(data[[cluster_col]])))
    stop("`", unit_col, "` and `", cluster_col, "` must not be NA.", call. = FALSE)

  data$.unit <- factor(data[[unit_col]]); data$.cluster <- factor(data[[cluster_col]])
  per_unit <- tapply(as.character(data$.cluster), data$.unit, function(x) length(unique(x)))
  if (any(per_unit > 1L))
    stop(sum(per_unit > 1L), " unit(s) appear in more than one cluster; nesting needs one ",
         "cluster per unit.", call. = FALSE)

  # one unit per cluster: the unit with the most calls, ties broken by identifier
  n_calls <- table(data$.unit)
  u <- unique(data[, c(".unit", ".cluster")])
  u$n <- as.integer(n_calls[as.character(u$.unit)])
  u <- u[order(u$.cluster, -u$n, as.character(u$.unit)), ]
  keep <- u$.unit[!duplicated(u$.cluster)]
  one <- data[data$.unit %in% keep, , drop = FALSE]

  with_re <- function(f, re) stats::update(f, stats::as.formula(paste(". ~ . +", re)))
  specs <- list(
    primary              = list(re = "(1 | .unit)", dat = data),
    nested               = list(re = "(1 | .cluster/.unit)", dat = data),
    cluster_only         = list(re = "(1 | .cluster)", dat = data),
    one_unit_per_cluster = list(re = "(1 | .unit)", dat = one))
  models <- list()
  rows <- lapply(names(specs), function(nm) {
    s <- specs[[nm]]
    mf <- glmmTMB::glmmTMB(with_re(full, s$re), data = s$dat, family = family)
    mr <- glmmTMB::glmmTMB(with_re(reduced, s$re), data = s$dat, family = family)
    models[[nm]] <<- mf
    lrt <- stats::anova(mr, mf)
    data.frame(model = nm, n = stats::nobs(mf),
               n_units = length(unique(s$dat$.unit)),
               n_clusters = length(unique(s$dat$.cluster)),
               lrt_p = lrt[["Pr(>Chisq)"]][2], aic_full = stats::AIC(mf),
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  k <- table(u$.cluster)
  attr(out, "sharing") <- c(clusters = length(k), shared_clusters = sum(k > 1L),
                            calls_in_shared = sum(data$.cluster %in% names(k)[k > 1L]))
  attr(out, "models") <- models
  out
}
