# Bugs in mysterycall_bootstrap_predictor_stability():
# * grep(pred, rownames(coefs)) let "age" match "age_cat..." and "language...";
# * failed fits stayed in the n_boot denominator;
# * rows were resampled even for clustered data (no cluster argument);
# * no seed argument.

run_stab <- function(...) {
  out <- NULL
  utils::capture.output(out <- mysterycall_bootstrap_predictor_stability(...))
  out
}

stab_data <- function(n = 300, seed = 11) {
  set.seed(seed)
  d <- data.frame(
    age      = rnorm(n),
    age_cat  = sample(c("young", "mid", "old"), n, replace = TRUE),
    language = sample(c("English", "Spanish"), n, replace = TRUE)
  )
  lp <- -0.5 + 2 * (d$age_cat == "old") + 1.5 * (d$language == "Spanish")
  d$y <- rbinom(n, 1, plogis(lp))
  # Noise orthogonal to everything in-sample, so its full-data p-value is ~1
  # and only a matching bug can make it look "retained".
  d$age <- as.numeric(resid(lm(rnorm(n) ~ y + age_cat + language, data = d)))
  d
}

test_that("'age' does not borrow significance from 'age_cat' or 'language' (exact case)", {
  d <- stab_data()
  out <- run_stab(d, "y", c("age", "age_cat", "language"), n_boot = 40, seed = 1)
  freq <- setNames(out$Retention_Frequency, out$Predictor)
  expect_equal(freq[["age_cat"]], 100)
  expect_equal(freq[["language"]], 100)
  # Pure noise: retained at roughly the alpha rate, never ~100%.
  expect_lt(freq[["age"]], 40)
})

test_that("a noise predictor that prefixes a strong one is not always retained", {
  d <- stab_data()
  d$lang <- d$age  # orthogonal noise; "lang" is a prefix of "language"
  out <- run_stab(d, "y", c("lang", "language"), n_boot = 30, seed = 2)
  expect_lt(out$Retention_Frequency[out$Predictor == "lang"], 50)
})

test_that("denominator is successful fits and N_Success is reported", {
  set.seed(5)
  n <- 40
  d <- data.frame(x = rnorm(n), rare = c("b", "b", rep("a", n - 2)))
  d$y <- rbinom(n, 1, plogis(2 * d$x))
  # A resample without both "rare" levels makes glm() error (single-level
  # contrasts), so some fits fail.
  out <- run_stab(d, "y", c("x", "rare"), n_boot = 60, seed = 3)
  expect_true(all(out$N_Success < 60))
  expect_true(all(out$N_Success > 0))
  expect_equal(out$Retention_Frequency,
               round(out$Retention_Count / out$N_Success * 100, 1))
})

test_that("all fits failing gives a warning and NA frequencies", {
  d <- data.frame(y = c(0, 1, 0, 1), x = c("a", "a", "a", "a"))
  expect_warning(
    out <- run_stab(d, "y", "x", n_boot = 5, seed = 1),
    "No bootstrap fit succeeded"
  )
  expect_equal(out$N_Success, 0L)
  expect_true(is.na(out$Retention_Frequency))
})

test_that("cluster = resamples whole clusters", {
  # Two clusters, each constant in x: drawing the same cluster twice leaves x
  # with one level and the fit fails. Row resampling of 40 rows essentially
  # never does that.
  set.seed(8)
  d <- data.frame(
    clinic = rep(c("A", "B"), each = 20),
    x      = rep(c("p", "q"), each = 20),
    y      = rbinom(40, 1, 0.5)
  )
  by_row <- suppressWarnings(run_stab(d, "y", "x", n_boot = 40, seed = 4))
  by_cluster <- suppressWarnings(
    run_stab(d, "y", "x", n_boot = 40, seed = 4, cluster = "clinic"))
  expect_equal(by_row$N_Success, 40L)
  expect_lt(by_cluster$N_Success, 35L)
})

test_that("cluster must name a column", {
  d <- stab_data(60)
  expect_error(run_stab(d, "y", "age", n_boot = 2, cluster = "nope"))
})

test_that("seed makes results reproducible and leaves caller RNG untouched", {
  d <- stab_data(120)
  set.seed(99)
  before <- .Random.seed
  a <- run_stab(d, "y", c("age", "age_cat"), n_boot = 15, seed = 7)
  expect_identical(.Random.seed, before)
  b <- run_stab(d, "y", c("age", "age_cat"), n_boot = 15, seed = 7)
  expect_identical(a, b)
})

test_that("factor and character predictors give the same retention", {
  d <- stab_data(150)
  d2 <- d; d2$age_cat <- factor(d2$age_cat)
  a <- run_stab(d, "y", c("age", "age_cat"), n_boot = 10, seed = 3)
  b <- run_stab(d2, "y", c("age", "age_cat"), n_boot = 10, seed = 3)
  expect_equal(a, b)
})

test_that("invariant: retention counts never exceed successful fits", {
  d <- stab_data(100)
  out <- run_stab(d, "y", c("age", "age_cat", "language"), n_boot = 12, seed = 5)
  expect_true(all(out$Retention_Count <= out$N_Success))
  expect_true(all(out$Retention_Frequency >= 0 & out$Retention_Frequency <= 100))
})
