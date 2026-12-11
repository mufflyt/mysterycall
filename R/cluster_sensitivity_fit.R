#' Leave-one-cluster-out and cluster-bootstrap sensitivity of one model term
#'
#' When units share a platform (one organization, one call center) a single
#' large cluster can drive an estimate. This refits the model once per
#' cluster with that cluster dropped and reports how far the term's estimate
#' and Wald 95% CI move, flagging clusters whose removal changes the sign of
#' the estimate or whether the CI excludes zero. With `B > 0` it also
#' resamples whole clusters with replacement and reports a percentile CI.
#'
#' @param fit_fun A function taking a data frame and returning a fitted model
#'   (`glm`, `lme4` `merMod`, `glmmTMB`, or anything whose
#'   `summary()$coefficients` is a matrix with estimate and SE in its first two
#'   columns). A failed refit gives `NA` rather than an error.
#' @param data A data frame.
#' @param cluster_col Character. Cluster (platform) column.
#' @param term Character. Fixed-effect term name, as in `coef()`.
#' @param B Integer. Cluster bootstrap replicates (0 skips it).
#' @param seed Optional integer. Seeds the bootstrap locally; the caller's
#'   RNG state is left unchanged.
#'
#' @return A data frame, one row for the full fit (`dropped = NA`) then one
#'   per cluster: `dropped`, `n`, `estimate`, `se`, `conf_low`, `conf_high`,
#'   `delta`, `sign_change`, `significance_change`. `attr(, "bootstrap")`
#'   holds `B`, `n_ok`, `conf_low`, `conf_high` when `B > 0`.
#' @examples
#' set.seed(1)
#' d <- data.frame(platform = rep(c("A", "B", "C", "D"), c(40, 15, 15, 10)),
#'                 x = rbinom(80, 1, 0.5))
#' d$y <- rbinom(80, 1, plogis(-0.5 + 0.8 * d$x))
#' mysterycall_platform_sensitivity(function(dd) glm(y ~ x, binomial, dd), d, "platform", "x")
#' @export
mysterycall_platform_sensitivity <- function(fit_fun, data, cluster_col, term,
                                             B = 0, seed = NULL) {
  checkmate::assert_function(fit_fun)
  checkmate::assert_data_frame(data, min.rows = 1)
  checkmate::assert_string(cluster_col)
  checkmate::assert_names(names(data), must.include = cluster_col)
  checkmate::assert_string(term)
  checkmate::assert_count(B)
  checkmate::assert_int(seed, null.ok = TRUE)
  cl <- data[[cluster_col]]
  if (anyNA(cl)) stop("`", cluster_col, "` has missing values.", call. = FALSE)
  clusters <- sort(unique(as.character(cl)))
  if (length(clusters) < 2L) stop("Need at least two clusters.", call. = FALSE)

  full <- .mc_term_est(fit_fun(data), term)
  if (is.na(full[["estimate"]])) stop("Term `", term, "` is not estimable in the full fit.", call. = FALSE)
  loo <- lapply(clusters, function(k) {
    sub <- data[as.character(cl) != k, , drop = FALSE]
    c(n = nrow(sub), .mc_safe_term(fit_fun, sub, term))
  })
  est <- rbind(c(n = nrow(data), full), do.call(rbind, loo))
  out <- data.frame(dropped = c(NA, clusters), n = est[, "n"],
                    estimate = est[, "estimate"], se = est[, "se"])
  out$conf_low <- out$estimate - stats::qnorm(0.975) * out$se
  out$conf_high <- out$estimate + stats::qnorm(0.975) * out$se
  out$delta <- out$estimate - full[["estimate"]]
  sig <- function(lo, hi) lo > 0 | hi < 0
  out$sign_change <- sign(out$estimate) != sign(full[["estimate"]])
  out$significance_change <- sig(out$conf_low, out$conf_high) != sig(out$conf_low[1], out$conf_high[1])
  rownames(out) <- NULL

  if (B > 0L) {
    if (!is.null(seed)) withr::local_seed(seed)
    idx <- split(seq_len(nrow(data)), as.character(cl))
    boot <- vapply(seq_len(B), function(b) {
      draw <- sample(clusters, length(clusters), replace = TRUE)
      parts <- lapply(seq_along(draw), function(j) {
        p <- data[idx[[draw[j]]], , drop = FALSE]
        # A cluster drawn twice is two clusters, not one cluster of double size.
        p[[cluster_col]] <- paste0(draw[j], "#", j)
        p
      })
      .mc_safe_term(fit_fun, do.call(rbind, parts), term)[["estimate"]]
    }, numeric(1))
    ok <- boot[is.finite(boot)]
    q <- if (length(ok) >= 2L) stats::quantile(ok, c(0.025, 0.975), names = FALSE) else c(NA, NA)
    attr(out, "bootstrap") <- list(B = B, n_ok = length(ok), conf_low = q[1], conf_high = q[2])
  }
  out
}

.mc_safe_term <- function(fit_fun, data, term) {
  tryCatch(suppressWarnings(.mc_term_est(fit_fun(data), term)),
           error = function(e) c(estimate = NA_real_, se = NA_real_))
}

.mc_term_est <- function(model, term) {
  co <- summary(model)$coefficients
  if (is.list(co) && !is.matrix(co)) co <- co$cond
  if (is.null(co) || !term %in% rownames(co)) return(c(estimate = NA_real_, se = NA_real_))
  c(estimate = unname(co[term, 1]), se = unname(co[term, 2]))
}
