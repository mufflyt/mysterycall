# Adversarial tests for the univariate screens.
# Rule: the keep/drop p-value is a term-level test over every contrast, so
# relevelling a 3-level factor cannot change it; a 2-level factor gives the
# same p-value as the old single-coefficient test.

screen_data <- function() {
  set.seed(11)
  n <- 180
  g <- factor(sample(c("a", "b", "c"), n, TRUE))
  # a and b are equal, c differs: the b-vs-a contrast is null while b-vs-c
  # is strong, so a one-contrast rule depends on the reference level
  mu <- c(a = 6, b = 6, c = 8)[as.character(g)]
  data.frame(
    y    = rpois(n, mu),
    grp3 = g,
    sex  = sample(c("F", "M"), n, TRUE),
    doc  = rep(paste0("d", 1:30), each = 6),
    stringsAsFactors = FALSE
  )
}

test_that("poisson screen: relevelling a 3-level factor leaves p and df unchanged", {
  d <- screen_data()
  r1 <- mysterycall_univariate_poisson_screen(d[c("y", "grp3")], "y", output_dir = NA)$results
  d$grp3 <- stats::relevel(d$grp3, ref = "c")
  r2 <- mysterycall_univariate_poisson_screen(d[c("y", "grp3")], "y", output_dir = NA)$results
  expect_equal(r1$Term_DF, 2L)
  expect_equal(r1$P_Value, r2$P_Value, tolerance = 1e-8)
  expect_identical(r1$Direction, "Joint")
  # the old rule (coef row 2) would have disagreed across references
  old <- function(lev) {
    dd <- d; dd$grp3 <- factor(dd$grp3, levels = lev)
    summary(glm(y ~ grp3, poisson, dd))$coefficients[2, 4]
  }
  expect_true((old(c("a", "b", "c")) < 0.2) != (old(c("c", "b", "a")) < 0.2))
})

test_that("poisson screen: 2-level factor matches the old coefficient z-test", {
  d <- screen_data()
  r <- mysterycall_univariate_poisson_screen(d[c("y", "sex")], "y", output_dir = NA)$results
  old <- summary(glm(y ~ sex, poisson, d))$coefficients[2, 4]
  expect_equal(r$P_Value, old, tolerance = 1e-10)
  expect_equal(r$Term_DF, 1L)
  expect_true(r$Direction %in% c("Higher", "Lower"))
})

test_that("lmm screen: relevelling a 3-level factor leaves p and df unchanged", {
  skip_if_not_installed("lmerTest")
  d <- screen_data()
  run <- function(dd) suppressMessages(mysterycall_univariate_lmm_screen(
    dd[c("y", "grp3", "doc")], outcome_col = "y", random_effect = "doc",
    output_dir = NA))$results
  r1 <- run(d)
  d$grp3 <- stats::relevel(d$grp3, ref = "c")
  r2 <- run(d)
  expect_equal(r1$Term_DF, 2L)
  expect_equal(r1$P_Value, r2$P_Value, tolerance = 1e-6)
  expect_false(identical(r1$Contrast, r2$Contrast))
})

test_that("lmm screen: 2-level factor matches the old coefficient t-test", {
  skip_if_not_installed("lmerTest")
  d <- screen_data()
  r <- suppressMessages(mysterycall_univariate_lmm_screen(
    d[c("y", "sex", "doc")], outcome_col = "y", random_effect = "doc",
    output_dir = NA))$results
  m <- suppressMessages(lmerTest::lmer(y ~ sex + (1 | doc), data = d, REML = FALSE))
  expect_equal(r$P_Value, summary(m)$coefficients[2, "Pr(>|t|)"], tolerance = 1e-6)
  expect_equal(r$Term_DF, 1L)
})
