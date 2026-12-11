# Error class 14: formatters that fail on their own default arguments.

test_that("every exported formatter runs with only its required arguments", {
  expect_identical(mysterycall_format_pct(0.123), "12.3%")
  expect_identical(mysterycall_format_pct(NA_real_), NA_character_)
  expect_type(mysterycall_format_ci(1.2, 3.4), "character")
  expect_type(mysterycall_format_p(0.0004), "character")
  expect_type(mysterycall_format_p(c(0.2, NA)), "character")
  expect_type(mysterycall_format_physician_name("Ann", "Lee"), "character")
  tab <- data.frame(term = "insuranceMedicaid", irr = 1.4, ci_lower = 1.1, ci_upper = 1.8,
                    p_value = 0.01)
  expect_s3_class(mysterycall_format_results_table(tab), "data.frame")
})

test_that("every exported mysterycall_format_* function is covered above", {
  ns <- getNamespaceExports("mysterycall")
  fmt <- sort(grep("^mysterycall_format_", ns, value = TRUE))
  expect_identical(fmt, c("mysterycall_format_ci", "mysterycall_format_p",
                          "mysterycall_format_pct", "mysterycall_format_physician_name",
                          "mysterycall_format_results_table"))
})
