# Error class 10: assignment imbalance from alternation numbered over the
# wrong group.

test_that("check_balance finds alternation numbered over the whole sheet", {
  # Specialty B ends up 5 Medicaid to 2 BCBS: alternation was not restarted
  # within it.
  d <- data.frame(spec = rep(c("A", "B"), c(3, 7)))
  d$arm <- rep(c("M", "B"), length.out = nrow(d))
  d$arm[d$spec == "B"] <- c("M", "M", "M", "M", "M", "B", "B")
  expect_warning(r <- mysterycall_check_balance(d, "arm", by = "spec"), "imbalanced in 1 of 2")
  expect_identical(r$imbalance[r$spec == "B"], 3L)
  expect_error(mysterycall_check_balance(d, "arm", by = "spec", strict = TRUE), "imbalanced")
})

test_that("check_balance passes within-stratum alternation", {
  d <- data.frame(spec = rep(c("A", "B"), c(4, 6)))
  d$arm <- ave(seq_len(nrow(d)), d$spec, FUN = function(i) c("M", "B")[(seq_along(i) - 1) %% 2 + 1])
  expect_silent(r <- mysterycall_check_balance(d, "arm", by = "spec"))
  expect_true(all(r$balanced))
  expect_silent(mysterycall_check_balance(d, "arm"))
})

test_that("a stratum missing an arm is imbalanced, and NA arms are refused", {
  d <- data.frame(spec = c("A", "A", "B", "B"), arm = c("M", "B", "M", "M"))
  expect_warning(mysterycall_check_balance(d, "arm", by = "spec"), "imbalanced")
  d$arm[1] <- NA
  expect_error(mysterycall_check_balance(d, "arm", by = "spec"), "missing value")
})

test_that("assign_blinded_slots output is parity-balanced within each arm", {
  pair <- rep(1:10, each = 2)
  group <- rep(c("PE", "Non-PE"), 10)
  slot <- mysterycall_assign_blinded_slots(pair, group, seed = 1)
  par <- table(group, slot %% 2)
  expect_true(all(par[, 1] == par[, 2]))
})
