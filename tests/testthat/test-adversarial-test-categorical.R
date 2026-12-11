# Adversarial tests for mysterycall_test_categorical(), focused on
# method_requested and auto_switched so prose names the test that ran.

small_tab <- function() data.frame(  # expected counts below 5 -> exact test
  y = c(rep("yes", 3), rep("no", 7), rep("yes", 8), rep("no", 2)),
  g = rep(c("a", "b"), each = 10), stringsAsFactors = FALSE)
big_tab <- function() data.frame(    # all expected counts well above 5
  y = c(rep("yes", 30), rep("no", 10), rep("yes", 18), rep("no", 22)),
  g = rep(c("commercial", "medicaid"), each = 40), stringsAsFactors = FALSE)

test_that("auto with small expected counts switches to Fisher and says so", {
  r <- mysterycall_test_categorical(small_tab(), "y", "g")
  expect_identical(r$method_requested, "auto")
  expect_true(r$auto_switched)
  expect_identical(r$method, "Fisher's exact test")
  expect_equal(r$p_value, stats::fisher.test(table(small_tab()$y, small_tab()$g))$p.value)
  expect_true(is.na(r$statistic))
  expect_true(is.na(r$df))
})

test_that("auto with large expected counts stays chi-squared and is not switched", {
  r <- mysterycall_test_categorical(big_tab(), "y", "g")
  expect_identical(r$method_requested, "auto")
  expect_false(r$auto_switched)
  expect_identical(r$method, "Pearson's chi-squared (Yates' correction)")
  cs <- suppressWarnings(stats::chisq.test(table(big_tab()$y, big_tab()$g), correct = TRUE))
  expect_equal(r$p_value, cs$p.value)
  expect_equal(r$statistic, unname(cs$statistic))
  expect_equal(r$df, 1)
})

test_that("forced fisher is never reported as an auto switch", {
  for (d in list(small_tab(), big_tab())) {
    r <- mysterycall_test_categorical(d, "y", "g", method = "fisher")
    expect_identical(r$method_requested, "fisher")
    expect_false(r$auto_switched)
    expect_identical(r$method, "Fisher's exact test")
  }
})

test_that("forced chisq on sparse data runs chi-squared and does not switch", {
  r <- mysterycall_test_categorical(small_tab(), "y", "g", method = "chisq")
  expect_identical(r$method_requested, "chisq")
  expect_false(r$auto_switched)
  expect_match(r$method, "chi-squared")
  expect_false(is.na(r$statistic))
})

test_that("chisq without Yates is labelled plainly", {
  r <- mysterycall_test_categorical(big_tab(), "y", "g", correct = FALSE)
  expect_identical(r$method, "Pearson's chi-squared")
  expect_false(r$auto_switched)
  cs <- suppressWarnings(stats::chisq.test(table(big_tab()$y, big_tab()$g), correct = FALSE))
  expect_equal(r$p_value, cs$p.value)
})

test_that("min_expected threshold controls the switch, strictly below", {
  d <- big_tab()
  me <- min(suppressWarnings(stats::chisq.test(table(d$y, d$g))$expected))
  expect_false(mysterycall_test_categorical(d, "y", "g", min_expected = me)$auto_switched)
  expect_true(mysterycall_test_categorical(d, "y", "g", min_expected = me + 1e-6)$auto_switched)
  expect_false(mysterycall_test_categorical(small_tab(), "y", "g", min_expected = 0)$auto_switched)
  expect_true(mysterycall_test_categorical(big_tab(), "y", "g", min_expected = 1e6)$auto_switched)
})

test_that("auto_switched is a single non-NA logical and method_requested a string", {
  for (m in c("auto", "chisq", "fisher")) {
    r <- mysterycall_test_categorical(small_tab(), "y", "g", method = m)
    expect_type(r$auto_switched, "logical")
    expect_length(r$auto_switched, 1L)
    expect_false(is.na(r$auto_switched))
    expect_identical(r$method_requested, m)
  }
})

test_that("auto_switched is TRUE exactly when auto produced an exact test", {
  for (d in list(small_tab(), big_tab())) {
    r <- mysterycall_test_categorical(d, "y", "g")
    expect_identical(r$auto_switched, grepl("Fisher", r$method))
  }
})

test_that("larger than 2x2 sparse tables report Fisher-Freeman-Halton", {
  d <- data.frame(y = rep(c("yes", "no"), 9), g = rep(c("a", "b", "c"), each = 6))
  r <- mysterycall_test_categorical(d, "y", "g")
  expect_true(r$auto_switched)
  expect_match(r$method, "Fisher-Freeman-Halton")
  expect_equal(r$p_value, stats::fisher.test(table(d$y, d$g))$p.value)
})

test_that("partial matching of method works and bad method errors", {
  expect_identical(mysterycall_test_categorical(big_tab(), "y", "g", method = "fish")$method_requested,
                   "fisher")
  expect_error(mysterycall_test_categorical(big_tab(), "y", "g", method = "exact"))
  expect_error(mysterycall_test_categorical(big_tab(), "y", "g", method = NA))
})

test_that("factor and character inputs give identical results", {
  d <- small_tab()
  df <- d; df$y <- factor(df$y); df$g <- factor(df$g)
  a <- mysterycall_test_categorical(d, "y", "g")
  b <- mysterycall_test_categorical(df, "y", "g")
  expect_identical(a$method, b$method)
  expect_identical(a$auto_switched, b$auto_switched)
  expect_equal(a$p_value, b$p_value)
})

test_that("row permutation does not change the result (determinism)", {
  d <- big_tab(); set.seed(5)
  a <- mysterycall_test_categorical(d, "y", "g")
  b <- mysterycall_test_categorical(d[sample(nrow(d)), ], "y", "g")
  expect_equal(a$p_value, b$p_value)
  expect_identical(a$auto_switched, b$auto_switched)
  expect_equal(a$cramers_v, b$cramers_v)
})

test_that("rows with NA in either variable are excluded from n", {
  d <- small_tab(); d$y[1] <- NA; d$g[20] <- NA
  r <- mysterycall_test_categorical(d, "y", "g")
  expect_identical(r$n, 18L)
})

test_that("degenerate inputs are refused", {
  d <- small_tab()
  expect_error(mysterycall_test_categorical(d[d$g == "a", ], "y", "g"), "two observed levels")
  expect_error(mysterycall_test_categorical(transform(d, y = "yes"), "y", "g"), "two observed levels")
  expect_error(mysterycall_test_categorical(d[0, ], "y", "g"))
  expect_error(mysterycall_test_categorical(d, "y", "missing"))
  expect_error(mysterycall_test_categorical(d, c("y", "g"), "g"))
  expect_error(mysterycall_test_categorical(d, "y", "g", min_expected = -1))
  expect_error(mysterycall_test_categorical(as.list(d), "y", "g"))
})

test_that("unicode levels pass through to the table", {
  d <- big_tab(); d$g <- ifelse(d$g == "medicaid", "Medicaid é", "Commercial")
  r <- mysterycall_test_categorical(d, "y", "g")
  expect_true("Medicaid é" %in% colnames(r$table))
  expect_false(r$auto_switched)
})

test_that("method feeds mysterycall_format_p() so prose names the test that ran", {
  r <- mysterycall_test_categorical(small_tab(), "y", "g")
  expect_match(mysterycall_format_p(r$p_value, name = "p", test = r$method), "Fisher's exact test$")
  r2 <- mysterycall_test_categorical(big_tab(), "y", "g")
  expect_match(mysterycall_format_p(r2$p_value, name = "p", test = r2$method), "chi-squared")
})
