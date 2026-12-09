d <- data.frame(
  npi = rep(1:5, each = 4),
  sc  = rep(c("a", "a", "b", "b"), 5),
  ins = rep(c("M", "B"), 10),
  days = c(30, 20, 15, 10,  25, 25, 12, 10,  40, 31, 20, 20,  12, 10, 9, 8,  33, 30, 22, 12))

test_that("per-stratum differences and the overall row counting each unit once", {
  r <- mysterycall_within_unit_difference(d, "days", "ins", "npi", c("M", "B"), by = "sc")
  expect_identical(r$stratum, c("a", "b", "overall"))
  expect_equal(r$mean_diff[1], mean(c(10, 0, 9, 2, 3)))
  expect_equal(r$mean_diff[2], mean(c(5, 2, 0, 1, 10)))
  expect_identical(r$n_units, c(5L, 5L, 5L))
  per_unit <- c(mean(c(10, 5)), mean(c(0, 2)), mean(c(9, 0)), mean(c(2, 1)), mean(c(3, 10)))
  expect_equal(r$mean_diff[3], mean(per_unit))
  expect_equal(r$p_t[3], t.test(per_unit)$p.value)
})

test_that("repeat calls in one cell are averaged before differencing", {
  rep_call <- rbind(d, data.frame(npi = 1, sc = "a", ins = "M", days = 50))
  r <- mysterycall_within_unit_difference(rep_call, "days", "ins", "npi", c("M", "B"), by = "sc")
  p <- attr(r, "pairs")
  expect_equal(p$diff[p$unit == "1" & p$stratum == "a"], mean(c(30, 50)) - 20)
  expect_identical(r$n_units[1], 5L)
})

test_that("units without both arms are dropped; small n gives NA tests", {
  one_arm <- d[!(d$npi == 1 & d$ins == "B"), ]
  r <- mysterycall_within_unit_difference(one_arm, "days", "ins", "npi", c("M", "B"))
  expect_identical(r$n_units, 4L)
  r2 <- mysterycall_within_unit_difference(d[d$npi %in% 1:2, ], "days", "ins", "npi", c("M", "B"))
  expect_true(is.na(r2$p_t))
  expect_error(mysterycall_within_unit_difference(d, "days", "ins", "npi", c("M", "Z")), "not found")
})
