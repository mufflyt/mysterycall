# Bug: impute_calls.R claimed Barnard & Rubin (1999) degrees of freedom but
# computed Rubin's (1987) large-sample formula, which can exceed the
# complete-data df and so overstates precision in small samples.

test_that("Barnard-Rubin df matches a hand calculation", {
  m <- 5; B <- 0.04; U <- 0.10; nu_com <- 30
  T_var  <- U + (1 + 1 / m) * B          # 0.148
  lambda <- (1 + 1 / m) * B / T_var      # 0.3243243
  nu_old <- (m - 1) / lambda^2           # 38.02778
  nu_obs <- (nu_com + 1) / (nu_com + 3) * nu_com * (1 - lambda)  # 19.04177
  expected <- nu_old * nu_obs / (nu_old + nu_obs)                 # 12.68831
  expect_equal(.mc_barnard_rubin_df(m, B, U, nu_com), expected)
  expect_equal(.mc_barnard_rubin_df(m, B, U, nu_com), 12.68831, tolerance = 1e-5)
})

test_that("df never exceeds the complete-data df", {
  for (nu_com in c(5, 20, 100, 1000)) {
    for (B in c(1e-6, 0.01, 0.1, 1)) {
      expect_lte(.mc_barnard_rubin_df(10, B, 0.1, nu_com), nu_com)
    }
  }
})

test_that("nu_com = Inf reduces to Rubin 1987", {
  m <- 5; B <- 0.04; U <- 0.10
  rubin87 <- (m - 1) * (1 + U / ((1 + 1 / m) * B))^2
  expect_equal(.mc_barnard_rubin_df(m, B, U, Inf), rubin87)
})

test_that("B = 0 gives nu_obs (finite), not Inf, when nu_com is finite", {
  nu_com <- 30
  expect_equal(.mc_barnard_rubin_df(5, 0, 0.1, nu_com),
               (nu_com + 1) / (nu_com + 3) * nu_com)
  expect_equal(.mc_barnard_rubin_df(5, 0, 0.1, Inf), Inf)
})
