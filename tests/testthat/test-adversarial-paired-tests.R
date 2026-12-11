# Paired-data routing (id_col) and the smaller statistical fixes that ship
# with it. Synthetic data only.

paired_binary <- function(n = 40, seed = 1) {
  set.seed(seed)
  a <- rbinom(n, 1, 0.75)
  b <- ifelse(runif(n) < 0.6, a, 1 - a)
  data.frame(npi = rep(sprintf("u%02d", seq_len(n)), 2),
             arm = rep(c("BCBS", "Medicaid"), each = n),
             offered = c(a, b), wait = c(rexp(n, 1 / 10), rexp(n, 1 / 20)),
             stringsAsFactors = FALSE)
}

# ---- .mc_paired_test ---------------------------------------------------------

test_that(".mc_paired_test returns NULL for independent data and NULL id", {
  expect_null(.mc_paired_test(NULL, c("A", "B"), c(1, 0)))
  expect_null(.mc_paired_test(1:4, c("A", "B", "A", "B"), c(1, 0, 1, 1)))
  expect_null(.mc_paired_test(c(NA, NA), c("A", "B"), c(1, 0)))
  expect_null(.mc_paired_test(character(0), character(0), numeric(0)))
})

test_that("McNemar for balanced binary pairs equals stats::mcnemar.test", {
  d <- paired_binary()
  pt <- .mc_paired_test(d$npi, d$arm, d$offered, "categorical")
  ref <- stats::mcnemar.test(table(d$offered[d$arm == "BCBS"],
                                   d$offered[d$arm == "Medicaid"]),
                             correct = FALSE)
  expect_match(pt$method, "McNemar")
  expect_equal(pt$p_value, ref$p.value)
  # Row order must not matter (pairs aligned by unit, not by position).
  sh <- d[sample(nrow(d)), ]
  expect_equal(.mc_paired_test(sh$npi, sh$arm, sh$offered, "categorical")$p_value,
               ref$p.value)
})

test_that("no discordant pairs gives p = 1, constant outcome gives NA", {
  id <- rep(1:5, 2)
  g <- rep(c("A", "B"), each = 5)
  expect_equal(.mc_paired_test(id, g, c(1, 0, 1, 0, 1, 1, 0, 1, 0, 1),
                               "categorical")$p_value, 1)
  expect_true(is.na(.mc_paired_test(id, g, rep(1, 10), "categorical")$p_value))
})

test_that("continuous: signed-rank for 2 groups, Friedman for 3", {
  d <- paired_binary()
  pt <- .mc_paired_test(d$npi, d$arm, d$wait, "continuous")
  ref <- suppressWarnings(stats::wilcox.test(d$wait[d$arm == "BCBS"],
                                             d$wait[d$arm == "Medicaid"],
                                             paired = TRUE, exact = FALSE))
  expect_equal(pt$p_value, ref$p.value)
  set.seed(2)
  id <- rep(1:8, 3)
  g <- rep(c("A", "B", "C"), each = 8)
  y <- rnorm(24)
  ft <- .mc_paired_test(id, factor(g), y, "continuous")
  expect_match(ft$method, "Friedman")
  expect_equal(ft$p_value, stats::friedman.test(matrix(y, ncol = 3))$p.value)
})

test_that("three arms, binary outcome: CMH stratified by unit", {
  set.seed(3)
  id <- rep(1:30, 3)
  g <- rep(c("A", "B", "C"), each = 30)
  y <- rbinom(90, 1, rep(c(0.8, 0.5, 0.3), each = 30))
  pt <- .mc_paired_test(id, g, y, "categorical")
  expect_match(pt$method, "Mantel-Haenszel")
  expect_true(pt$p_value >= 0 && pt$p_value <= 1)
})

test_that("mixed designs and repeated continuous rows are refused", {
  expect_error(.mc_paired_test(c(1, 1, 2), c("A", "B", "A"), c(1, 0, 1)),
               "mixed design")
  expect_error(.mc_paired_test(c(1, 1, 1, 2, 2), c("A", "B", "B", "A", "B"),
                               c(1, 2, 3, 4, 5), "continuous"),
               "aggregate")
})

# ---- callers: same physicians in two arms must not get the independent p ----

test_that("test_categorical routes paired data to McNemar", {
  d <- paired_binary()
  indep <- mysterycall_test_categorical(d, "offered", "arm")
  paired <- mysterycall_test_categorical(d, "offered", "arm", id_col = "npi")
  expect_false(isTRUE(all.equal(indep$p_value, paired$p_value)))
  expect_true(paired$paired)
  expect_false(indep$paired)
  expect_match(paired$method, "McNemar")
  expect_output(print(paired), "McNemar")
  expect_error(mysterycall_test_categorical(d, "offered", "arm", id_col = "nope"))
  # Independent ids leave the result unchanged.
  d$uid <- seq_len(nrow(d))
  expect_equal(mysterycall_test_categorical(d, "offered", "arm", id_col = "uid")$p_value,
               indep$p_value)
})

test_that("compare_ranks routes paired data to signed-rank", {
  d <- paired_binary()
  indep <- mysterycall_compare_ranks(d, "wait", "arm")
  paired <- mysterycall_compare_ranks(d, "wait", "arm", id_col = "npi")
  expect_match(indep$method, "rank-sum")
  expect_match(paired$method, "signed-rank")
  expect_false(isTRUE(all.equal(indep$p_value, paired$p_value)))
  expect_output(print(paired), "signed-rank")
})

test_that("acceptance_rate and wait_time_summary route paired data", {
  d <- paired_binary()
  a0 <- mysterycall_acceptance_rate(d, "offered", group_by = "arm")
  a1 <- mysterycall_acceptance_rate(d, "offered", group_by = "arm", id_col = "npi")
  expect_match(a1$test_name, "McNemar")
  expect_null(a1$test)
  expect_false(isTRUE(all.equal(a0$p_value, a1$p_value)))
  w1 <- mysterycall_wait_time_summary(d, "wait", group_by = "arm", id_col = "npi")
  expect_match(w1$test_name, "signed-rank")
  d2 <- d[-1, ]
  expect_error(mysterycall_acceptance_rate(d2, "offered", group_by = "arm", id_col = "npi"),
               "mixed design")
})

test_that("compare_waves uses McNemar when the same physicians are re-called", {
  d <- paired_binary()
  names(d)[names(d) == "arm"] <- "wave"
  r0 <- mysterycall_compare_waves(d, "wave", "offered")
  r1 <- mysterycall_compare_waves(d, "wave", "offered", id_col = "npi")
  expect_false(isTRUE(all.equal(r0$p_vs_ref[2], r1$p_vs_ref[2])))
  ref <- stats::mcnemar.test(table(d$offered[d$wave == "BCBS"],
                                   d$offered[d$wave == "Medicaid"]),
                             correct = FALSE)$p.value
  expect_equal(r1$p_vs_ref[2], ref)
  expect_true(is.na(r1$p_vs_ref[1]))
  rc <- mysterycall_compare_waves(d, "wave", "wait", id_col = "npi")
  expect_false(is.na(rc$p_vs_ref[2]))
})

# ---- small-cell rule on expected counts --------------------------------------

test_that("acceptance_rate small-cell rule uses expected counts", {
  # Observed 4 in one cell but every expected count >= 5: chi-square.
  d <- data.frame(acc = c(rep(1, 4), rep(0, 26), rep(1, 16), rep(0, 14)),
                  g = rep(c("A", "B"), each = 30))
  r <- mysterycall_acceptance_rate(d, "acc", group_by = "g")
  expect_identical(r$test_name, "chi-square")
  # 3 groups with small expected counts: simulated p, not a relabel.
  d3 <- data.frame(acc = c(1, 0, 0, 0, 1, 1, 1, 0, 1, 1, 1, 1),
                   g = rep(c("A", "B", "C"), each = 4))
  set.seed(1)
  r3 <- mysterycall_acceptance_rate(d3, "acc", group_by = "g")
  expect_match(r3$test_name, "Monte Carlo")
  expect_match(r3$test$method, "simulated")
  d2 <- data.frame(acc = c(1, 1, 0, 0, 1, 0), g = rep(c("A", "B"), each = 3))
  expect_identical(mysterycall_acceptance_rate(d2, "acc", group_by = "g")$test_name,
                   "Fisher's exact")
})

# ---- Kaplan-Meier censoring --------------------------------------------------

test_that("an offer after max_days is censored, not an event at max_days", {
  skip_if_not_installed("survival")
  d <- data.frame(days = c(10, 20, 30, 200, 15, 25, 35, 45),
                  offered = c(1, 1, 1, 1, 1, 1, 1, 1),
                  ins = rep(c("A", "B"), each = 4))
  expect_message(
    km <- mysterycall_kaplan_meier(d, "days", "offered", "ins",
                                   max_days = 90, plot = FALSE),
    "censored at 90")
  s <- summary(km$survfit)
  # Group A never reaches 0: the day-200 offer is censored.
  expect_gt(min(s$surv[s$strata == "group=A"]), 0)
  expect_equal(sum(km$survfit$n.event), 7)
})

test_that("a refusal with time 0 is censored at max_days, not at 0", {
  skip_if_not_installed("survival")
  d <- data.frame(days = c(0, 0, 20, 30, 10, 0, 25, 40),
                  offered = c(0, 0, 1, 1, 1, 0, 1, 1),
                  ins = rep(c("A", "B"), each = 4))
  km <- suppressMessages(mysterycall_kaplan_meier(d, "days", "offered", "ins",
                                                  max_days = 90, plot = FALSE))
  # Censored rows still at risk at the last event time (day 40).
  expect_equal(summary(km$survfit, times = 39)$n.risk, c(2, 2))
  expect_error(mysterycall_kaplan_meier(transform(d, days = c(-1, d$days[-1])),
                                        "days", "offered", "ins", plot = FALSE),
               "negative")
})

# ---- caller reliability CIs --------------------------------------------------

test_that("percent agreement CI is Wilson: non-degenerate at 100%, within [0,100]", {
  d <- data.frame(caller = rep(c("c1", "c2"), each = 10),
                  pair = rep(1:10, 2),
                  outcome = rep(c("yes", "no", "yes", "no", "yes"), 4))
  r <- suppressMessages(mysterycall_caller_reliability(d, "caller", "outcome",
                                                       pair_col = "pair"))
  expect_equal(r$statistic, 100)
  expect_lt(r$lower_ci, 100)
  expect_lte(r$upper_ci, 100)
  expect_gte(r$lower_ci, 0)
})

test_that("kappa CI is clamped to [-1, 1]", {
  # kappa = -0.667 with SE 0.37: the Wald lower limit is about -1.4.
  d <- data.frame(caller = rep(c("c1", "c2"), each = 5),
                  pair = rep(1:5, 2),
                  outcome = c(1, 1, 0, 0, 1, 0, 0, 1, 1, 1))
  r <- suppressMessages(mysterycall_caller_reliability(d, "caller", "outcome",
                                                       pair_col = "pair"))
  expect_lt(r$statistic, -0.6)
  expect_identical(r$lower_ci, -1)
  expect_lte(r$upper_ci, 1)
})

# ---- multiple comparison stars ----------------------------------------------

test_that("stars agree with `significant` for any alpha", {
  p <- c(0.0005, 0.004, 0.02, 0.04, 0.07, 0.5, NA)
  for (a in c(0.01, 0.05, 0.1)) {
    r <- suppressWarnings(mysterycall_multiple_comparison_adjust(p, "holm", alpha = a))
    ok <- !is.na(r$p_adjusted)
    expect_identical(r$stars[ok] != "ns", r$significant[ok])
  }
  # Significant at alpha = 0.1 but above 0.05: starred, not "ns".
  expect_identical(mysterycall_multiple_comparison_adjust(0.07, alpha = 0.1)$stars, "*")
  expect_identical(mysterycall_multiple_comparison_adjust(0.02, alpha = 0.01)$stars, "ns")
})

# ---- GEE positive_values -----------------------------------------------------

test_that("gee errors when positive_values matches nothing, naming the values", {
  skip_if_not_installed("geepack")
  set.seed(4)
  d <- data.frame(y = sample(c("Yes", "No"), 60, TRUE),
                  arm = rep(c("A", "B"), 30), clinic = rep(1:15, each = 4))
  expect_error(mysterycall_gee(d, "y", "arm", "clinic"), "No, Yes")
  d$y2 <- "Yes"
  expect_error(mysterycall_gee(d, "y2", "arm", "clinic", positive_values = "Yes"),
               "matched all")
  fit <- mysterycall_gee(d, "y", "arm", "clinic", positive_values = "Yes")
  expect_true(is.list(fit))
})
