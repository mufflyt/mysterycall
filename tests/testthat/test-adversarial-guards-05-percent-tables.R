# Error class 5: percent tables past 100% or with a stated n that is not the
# denominator.

reasons <- function() data.frame(
  no_medicaid = c(TRUE, TRUE, FALSE, FALSE, NA),
  not_taking  = c(TRUE, FALSE, TRUE, FALSE, FALSE),
  referral    = c(0, 0, 1, 0, 0))

test_that("a multi-response table must be labelled", {
  d <- reasons()
  expect_error(mysterycall_percent_table(d, c("no_medicaid", "not_taking", "referral")),
               "2 row\\(s\\) have more than one category")
  t <- mysterycall_percent_table(d, c("no_medicaid", "not_taking", "referral"),
                                 multi_response = TRUE)
  expect_true(attr(t, "multi_response"))
  expect_match(t$note[1], "more than 100%")
  expect_gt(sum(t$percent), 100)
  expect_true(all(t$denominator == 4L))     # row 5 has a missing indicator
})

test_that("a stated denominator must equal the one used", {
  d <- data.frame(arm = c("M", "M", "B", NA))
  expect_error(mysterycall_percent_table(d, "arm", denominator = 4), "Stated denominator 4.*3 row")
  t <- mysterycall_percent_table(d, "arm", denominator = 3)
  expect_equal(sum(t$percent), 100)
  expect_identical(t$label[t$category == "M"], "2/3 (66.7%)")
  expect_false(attr(t, "multi_response"))
})

test_that("single-response indicators pass without the multi-response label", {
  d <- data.frame(a = c(TRUE, FALSE), b = c(FALSE, TRUE))
  t <- mysterycall_percent_table(d, c("a", "b"))
  expect_equal(sum(t$percent), 100)
  expect_error(mysterycall_percent_table(data.frame(a = c("x", "y"), b = 1:2), c("a", "b")),
               "logical or 0/1")
})

test_that("format_pct refuses a numerator above its denominator", {
  expect_error(mysterycall_format_pct(n = 5, d = 4), "cannot pass 100%")
  expect_error(mysterycall_format_pct(n = c(1, 9), d = c(2, 3)), "1 element")
  expect_identical(mysterycall_format_pct(n = 4, d = 4, digits = 0), "4/4 (100%)")
  expect_identical(mysterycall_format_pct(n = 0, d = 0), "0/0 (NA)")
})

test_that("table1 shows the denominator when missing values shrink it", {
  d <- data.frame(arm = rep(c("M", "B"), each = 4),
                  x = c("a", "a", NA, "b", "a", "b", "b", "a"))
  t <- mysterycall_table1(d, "x", stratify_by = "arm", p_value = FALSE)$table
  m_col <- grep("^M ", names(t), value = TRUE)
  expect_identical(t[[m_col]][t$level == "a"], "2/3 (66.7%)")
  b_col <- grep("^B ", names(t), value = TRUE)
  expect_identical(t[[b_col]][t$level == "a"], "2 (50.0%)")   # complete column keeps the old form
})
