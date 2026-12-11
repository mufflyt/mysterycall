# Adversarial tests for mysterycall_check_resamples()

test_that("returns the success fraction invisibly", {
  expect_invisible(mysterycall_check_resamples(2000, 1985))
  expect_identical(mysterycall_check_resamples(2000, 1985), 1985 / 2000)
  expect_identical(mysterycall_check_resamples(10, 10), 1)
  expect_identical(mysterycall_check_resamples(5L, 4L), 0.8)
})

test_that("warns below the minimum, errors when strict", {
  expect_warning(mysterycall_check_resamples(100, 79), "79 of 100")
  expect_error(mysterycall_check_resamples(100, 79, strict = TRUE), "79 of 100")
  expect_silent(mysterycall_check_resamples(100, 80))
  expect_warning(mysterycall_check_resamples(100, 0), "0 of 100")
  expect_silent(mysterycall_check_resamples(100, 0, min_fraction = 0))
  expect_warning(mysterycall_check_resamples(100, 99, min_fraction = 1))
})

test_that("the boundary is exact: fraction equal to min_fraction passes", {
  expect_silent(mysterycall_check_resamples(3, 2, min_fraction = 2 / 3))
})

test_that("refuses impossible counts", {
  expect_error(mysterycall_check_resamples(10, 11), "exceeds")
  expect_error(mysterycall_check_resamples(0, 0))
  expect_error(mysterycall_check_resamples(-5, 0))
  expect_error(mysterycall_check_resamples(10, -1))
  expect_error(mysterycall_check_resamples(10.5, 1))
  expect_error(mysterycall_check_resamples(10, 1.5))
  expect_error(mysterycall_check_resamples(NA, 1))
  expect_error(mysterycall_check_resamples(10, NA))
  expect_error(mysterycall_check_resamples(Inf, 1))
  expect_error(mysterycall_check_resamples(c(10, 10), 1))
  expect_error(mysterycall_check_resamples("10", 1))
  expect_error(mysterycall_check_resamples(10, integer(0)))
})

test_that("refuses bad min_fraction and strict", {
  expect_error(mysterycall_check_resamples(10, 9, min_fraction = 1.1))
  expect_error(mysterycall_check_resamples(10, 9, min_fraction = -0.1))
  expect_error(mysterycall_check_resamples(10, 9, min_fraction = NA))
  expect_error(mysterycall_check_resamples(10, 9, strict = NA))
  expect_error(mysterycall_check_resamples(10, 9, strict = "yes"))
})

test_that("large counts work", {
  expect_identical(mysterycall_check_resamples(1e6, 999999), 0.999999)
})
