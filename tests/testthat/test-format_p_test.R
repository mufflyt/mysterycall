test_that("test = NULL leaves the output unchanged", {
  expect_identical(mysterycall_format_p(c(0.0431, 0.0004, NA)),
                   c("0.043", "< 0.001", NA))
  expect_identical(mysterycall_format_p(0.0431, name = "p", test = NULL), "p = 0.043")
})

test_that("test names the test after the value", {
  expect_identical(mysterycall_format_p(0.07, digits = 2, name = "P", test = "Fisher exact"),
                   "P = 0.07, Fisher exact")
  expect_identical(mysterycall_format_p(c(0.0004, NA), name = "P", test = "Fisher exact"),
                   c("P < 0.001, Fisher exact", NA))
})

test_that("categorical test reports the test used and any auto switch", {
  d <- data.frame(arm = rep(c("A", "B"), c(20, 20)),
                  y = c(rep("yes", 3), rep("no", 17), rep("yes", 0), rep("no", 20)))
  r <- mysterycall_test_categorical(d, "y", "arm")
  expect_identical(r$method, "Fisher's exact test")
  expect_identical(r$method_requested, "auto")
  expect_true(r$auto_switched)
  expect_match(mysterycall_format_p(r$p_value, name = "P", test = r$method), "Fisher")
  r2 <- mysterycall_test_categorical(d, "y", "arm", method = "chisq")
  expect_false(r2$auto_switched)
  expect_match(r2$method, "chi-squared")
})
