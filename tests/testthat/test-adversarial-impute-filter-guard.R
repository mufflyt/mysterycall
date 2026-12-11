test_that("private_equity failure: median fill then !is.na() drops nothing", {
  d <- data.frame(svi = c(0.1, NA, 0.5, NA, 0.9))
  filled <- transform(d, svi = ifelse(is.na(svi), stats::median(svi, na.rm = TRUE), svi))
  expect_equal(nrow(filled[!is.na(filled$svi), , drop = FALSE]), 5L) # the bug
  m <- mysterycall_mark_imputed(d, "svi", "median")
  expect_error(mysterycall_check_impute_then_filter(m, "svi"), "imputed column")
  cc <- mysterycall_complete_case(m, "svi")
  expect_equal(nrow(cc), 3L)
  expect_equal(cc$svi, c(0.1, 0.5, 0.9))
})

test_that("mark_imputed fills, marks and records the indicator", {
  m <- mysterycall_mark_imputed(data.frame(x = c(1, NA, 3, 10)), "x", "mean")
  expect_equal(as.vector(m$x), c(1, 14 / 3, 3, 10))
  expect_equal(m$x_imputed, c(FALSE, TRUE, FALSE, FALSE))
  expect_equal(attr(m$x, "mysterycall_imputed"), "mean")
  m2 <- mysterycall_mark_imputed(data.frame(x = c(1, NA)), "x", function(v) 0)
  expect_equal(m2$x[2], 0)
})

test_that("guard survives row subsetting that drops the attribute", {
  m <- mysterycall_mark_imputed(data.frame(x = c(1, NA, 3), g = 1:3), "x")
  sub <- m[m$g > 1, ]
  expect_error(mysterycall_check_impute_then_filter(sub, "x"))
  expect_equal(nrow(mysterycall_complete_case(sub, "x")), 1L)
})

test_that("unmarked columns filter normally and pass the check", {
  d <- data.frame(x = c(1, NA, 3), y = c(NA, 2, 3))
  expect_invisible(mysterycall_check_impute_then_filter(d, c("x", "y")))
  expect_equal(nrow(mysterycall_complete_case(d, c("x", "y"))), 1L)
})

test_that("mixed imputed and raw columns", {
  d <- mysterycall_mark_imputed(data.frame(x = c(1, NA, 3, 4), y = c(1, 2, NA, 4)), "x")
  expect_equal(nrow(mysterycall_complete_case(d, c("x", "y"))), 2L)
  expect_error(mysterycall_check_impute_then_filter(d, c("y", "x")), "`x`")
})

test_that("hostile inputs", {
  expect_error(mysterycall_mark_imputed(data.frame(x = c(NA_real_, NA)), "x"), "no observed")
  expect_error(mysterycall_mark_imputed(data.frame(x = c("a", NA)), "x"), "numeric")
  expect_error(mysterycall_mark_imputed(data.frame(x = 1, x_imputed = 2), "x"), "already exists")
  m <- mysterycall_mark_imputed(data.frame(x = c(1, NA)), "x")
  expect_error(mysterycall_mark_imputed(m, "x"), "already marked")
  expect_error(mysterycall_mark_imputed(data.frame(x = c(1, NA)), "x", "mode"))
  expect_error(mysterycall_mark_imputed(data.frame(x = c(1, NA)), "x", function(v) NA))
  expect_error(mysterycall_complete_case(data.frame(x = 1), "z"))
  m$x_imputed <- NULL
  expect_error(mysterycall_complete_case(m, "x"), "cannot recover")
  none <- mysterycall_mark_imputed(data.frame(x = c(1, 2)), "x")
  expect_equal(nrow(mysterycall_complete_case(none, "x")), 2L)
  expect_equal(nrow(mysterycall_complete_case(data.frame(x = numeric(0)), "x")), 0L)
})
