# Bug: mysterycall_prevalence_ci() used table(x), so a logical variable with
# zero events returned only the FALSE row and the zero-event TRUE row (with
# its Wilson upper bound) disappeared.

test_that("zero events in a logical var still yields a TRUE row (exact case)", {
  out <- mysterycall_prevalence_ci(data.frame(y = c(FALSE, FALSE, FALSE)), "y")
  expect_equal(nrow(out), 2L)
  expect_equal(out$category, c("FALSE", "TRUE"))
  tr <- out[out$category == "TRUE", ]
  expect_equal(tr$n, 0L)
  expect_equal(tr$proportion, 0)
  expect_equal(tr$ci_lower, 0)
  expect_equal(tr$ci_upper, 0.561, tolerance = 1e-3)
})

test_that("all events in a logical var still yields a FALSE row", {
  out <- mysterycall_prevalence_ci(data.frame(y = rep(TRUE, 5)), "y")
  expect_equal(out$category, c("FALSE", "TRUE"))
  expect_equal(out$n, c(0L, 5L))
})

test_that("clopper-pearson and wald also keep the zero-event row", {
  for (m in c("clopper-pearson", "wald")) {
    out <- mysterycall_prevalence_ci(data.frame(y = c(FALSE, FALSE)), "y",
                                     method = m)
    expect_equal(nrow(out), 2L, info = m)
    expect_equal(out$ci_lower[out$category == "TRUE"], 0, info = m)
  }
})

test_that("factor input keeps unused levels; character keeps observed values", {
  f <- factor(c("a", "a"), levels = c("a", "b", "c"))
  out <- mysterycall_prevalence_ci(data.frame(x = f), "x")
  expect_equal(out$category, c("a", "b", "c"))
  expect_equal(out$n, c(2L, 0L, 0L))
  out_chr <- mysterycall_prevalence_ci(data.frame(x = c("b", "a", "a")), "x")
  expect_equal(out_chr$category, c("a", "b"))
})

test_that("NA is excluded from the denominator and counted in n_missing", {
  out <- mysterycall_prevalence_ci(data.frame(y = c(TRUE, FALSE, NA, NA)), "y")
  expect_equal(unique(out$total), 2L)
  expect_equal(unique(out$n_missing), 2L)
  expect_equal(sum(out$proportion), 1)
})

test_that("all-NA logical input gives NA proportions, not an error", {
  out <- mysterycall_prevalence_ci(data.frame(y = c(NA, NA)), "y")
  expect_equal(out$category, c("FALSE", "TRUE"))
  expect_true(all(is.na(out$proportion)))
  expect_true(all(is.na(out$ci_lower)))
  expect_equal(unique(out$total), 0L)
})

test_that("grouped path: a group with zero events keeps both logical rows", {
  d <- data.frame(y = c(TRUE, FALSE, FALSE, FALSE), g = c("a", "a", "b", "b"))
  out <- mysterycall_prevalence_ci(d, "y", "g")
  expect_equal(nrow(out), 4L)
  b_true <- out[out$group == "b" & out$category == "TRUE", ]
  expect_equal(b_true$n, 0L)
  expect_equal(b_true$total, 2L)
})

test_that("grouped path: every group lists every category of the column", {
  d <- data.frame(x = c("p", "q", "r", "p"), g = c("a", "a", "a", "b"))
  out <- mysterycall_prevalence_ci(d, "x", "g")
  expect_equal(nrow(out), 6L)
  expect_equal(sort(out$category[out$group == "b"]), c("p", "q", "r"))
})

test_that("invariant: counts sum to total and n_missing + total = block size", {
  set.seed(1)
  y <- sample(c(TRUE, FALSE, NA), 50, replace = TRUE)
  g <- sample(c("a", "b", "c"), 50, replace = TRUE)
  out <- mysterycall_prevalence_ci(data.frame(y = y, g = g), "y", "g")
  for (grp in unique(out$group)) {
    blk <- out[out$group == grp, ]
    expect_equal(sum(blk$n), blk$total[1])
    expect_equal(blk$total[1] + blk$n_missing[1], sum(g == grp))
  }
})
