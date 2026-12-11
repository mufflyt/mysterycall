test_that("format_pct is unchanged without n and d", {
  expect_identical(mysterycall_format_pct(c(0.12345, NA)), c("12.3%", NA))
  expect_identical(mysterycall_format_pct(0.5, digits = 0), "50%")
})

test_that("format_pct prints counts with the percentage", {
  expect_identical(mysterycall_format_pct(n = 59, d = 324, digits = 0), "59/324 (18%)")
  expect_identical(mysterycall_format_pct(n = c(0, 0), d = c(298, 0), digits = 1),
                   c("0/298 (0.0%)", "0/0 (NA)"))
  # n > d (including 1/0) cannot be a proportion and is refused.
  expect_error(mysterycall_format_pct(n = 1, d = 0), "exceeds")
})

d <- data.frame(arm = rep(c("Medicaid", "BCBS"), c(330, 300)),
                referral = c(rep(TRUE, 59), rep(FALSE, 271), rep(FALSE, 300)),
                reached = c(rep(TRUE, 324), rep(FALSE, 6), rep(TRUE, 298), rep(FALSE, 2)))

test_that("two-arm rate reproduces 59/324 vs 0/298 with Fisher", {
  r <- mysterycall_two_arm_rate(d, "arm", "referral", "reached", digits = 0)
  r <- r[match(c("Medicaid", "BCBS"), r$arm), ]
  expect_identical(r$label, c("59/324 (18%)", "0/298 (0%)"))
  expect_equal(r$p_value[1], stats::fisher.test(matrix(c(59, 265, 0, 298), 2))$p.value)
  expect_identical(r$test[1], "Fisher's exact test")
})

test_that("events outside the denominator are refused", {
  bad <- d; bad$referral[325] <- TRUE   # an unreached Medicaid call counted as a referral
  expect_error(mysterycall_two_arm_rate(bad, "arm", "referral", "reached"), "outside the denominator")
  three <- d; three$arm[1] <- "Other"
  expect_error(mysterycall_two_arm_rate(three, "arm", "referral", "reached"), "exactly two")
})
