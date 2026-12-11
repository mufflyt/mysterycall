# Paired-design routing for the between-group tests.
#
# Mystery-caller studies often call the same physician under every arm (or
# re-call them in a later wave). An independent-samples test on such data
# treats one physician's two calls as two physicians. When the caller names
# the unit column (`id_col`), these helpers read the design off the data and,
# if any unit appears in more than one group, run a paired test instead or
# stop when none applies. Same design semantics as mysterycall_check_design()
# (PR #300): "paired" = every unit in 2+ groups, "mixed" = some are, some not.

# Returns NULL when `id` is NULL or every unit sits in exactly one group (the
# independent test is then valid). Otherwise a list with `method`,
# `statistic`, `df`, `p_value`, `n_units`.
#   id, group, y : vectors of equal length (rows with any NA are dropped)
#   type         : "categorical" (y is a label; 2 levels for McNemar) or
#                  "continuous" (y numeric)
#   id_col, group_col : names used in messages
.mc_paired_test <- function(id, group, y, type = c("categorical", "continuous"),
                            id_col = "id_col", group_col = "group") {
  type <- match.arg(type)
  if (is.null(id)) return(NULL)
  ok <- !is.na(id) & !is.na(group) & !is.na(y)
  id <- as.character(id[ok])
  group <- droplevels(as.factor(group[ok]))
  y <- y[ok]
  if (!length(id)) return(NULL)

  n_grp_per_unit <- tapply(group, id, function(v) length(unique(v)))
  n_multi <- sum(n_grp_per_unit >= 2L)
  if (n_multi == 0L) return(NULL)
  n_units <- length(n_grp_per_unit)
  k <- nlevels(group)

  refuse <- function(why) {
    stop(sprintf(paste0(
      "%d of %d unit(s) in '%s' appear under more than one '%s' level, so the ",
      "groups are not independent; %s Subset to complete units or model the ",
      "unit as a random effect (for example mysterycall_logistic_model())."),
      n_multi, n_units, id_col, group_col, why), call. = FALSE)
  }
  if (n_multi < n_units) {
    refuse(sprintf("%d unit(s) appear in only one group (mixed design), and no paired test uses them.",
                   n_units - n_multi))
  }

  cells <- table(id, group)
  balanced <- all(cells == 1L)

  if (type == "categorical") {
    y <- droplevels(as.factor(y))
    if (nlevels(y) < 2L) {
      return(list(method = "none (outcome constant within paired units)",
                  statistic = NA_real_, df = NA_real_, p_value = NA_real_,
                  n_units = n_units))
    }
    if (balanced && k == 2L && nlevels(y) == 2L) {
      # Align the two arms by unit before cross-tabulating.
      a <- y[group == levels(group)[1L]][order(id[group == levels(group)[1L]])]
      b <- y[group == levels(group)[2L]][order(id[group == levels(group)[2L]])]
      mt <- stats::mcnemar.test(table(a, b), correct = FALSE)
      return(list(method = "McNemar's test (paired)",
                  statistic = unname(mt$statistic), df = unname(mt$parameter),
                  p_value = if (is.nan(mt$p.value)) 1 else mt$p.value,
                  n_units = n_units))
    }
    # k arms, a multi-level outcome, or repeated calls per unit and arm:
    # condition on the unit as a CMH stratum (McNemar / Cochran's Q
    # generalisation).
    tab <- table(y, group, id)
    ht <- tryCatch(stats::mantelhaen.test(tab, correct = FALSE, exact = FALSE),
                   error = function(e) refuse(paste0("the stratified (CMH) test failed: ",
                                                     conditionMessage(e), ".")))
    return(list(method = "Cochran-Mantel-Haenszel test stratified by unit (paired)",
                statistic = unname(ht$statistic), df = unname(ht$parameter),
                p_value = ht$p.value, n_units = n_units))
  }

  # continuous
  if (!balanced) refuse("some units have more than one row in a group, or miss a group; aggregate to one value per unit and group first.")
  y <- as.numeric(y)
  m <- tapply(y, list(id, group), function(v) v[1L])
  if (k == 2L) {
    wt <- suppressWarnings(stats::wilcox.test(m[, 1L], m[, 2L], paired = TRUE, exact = FALSE))
    return(list(method = "Wilcoxon signed-rank (paired)",
                statistic = unname(wt$statistic), df = NA_real_,
                p_value = if (is.nan(wt$p.value)) 1 else wt$p.value,
                n_units = n_units))
  }
  ft <- stats::friedman.test(m)
  list(method = "Friedman (related groups)",
       statistic = unname(ft$statistic), df = unname(ft$parameter),
       p_value = if (is.nan(ft$p.value)) 1 else ft$p.value, n_units = n_units)
}
