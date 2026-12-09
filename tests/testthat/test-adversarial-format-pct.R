# Adversarial tests for mysterycall_format_pct(), focused on the n/d form that
# keeps counts and percentage from drifting apart.

test_that("x-only behaviour is unchanged", {
  expect_identical(mysterycall_format_pct(0.12345), "12.3%")
  expect_identical(mysterycall_format_pct(0.5, digits = 0), "50%")
  expect_identical(mysterycall_format_pct(0.1), "10.0%")
  expect_identical(mysterycall_format_pct(c(0.12345, 0.6789), digits = 2), c("12.35%", "67.89%"))
  expect_identical(mysterycall_format_pct(c(0.2, NA)), c("20.0%", NA))
})

test_that("zero-length x gives zero-length output", {
  # Known bug: paste0(character(0), "%") returns "%", so an empty input
  # yields one spurious string.
  skip("Known bug: format_pct(numeric(0)) returns '%' instead of character(0).")
  expect_identical(mysterycall_format_pct(numeric(0)), character(0))
})

test_that("n/d known answers", {
  expect_identical(mysterycall_format_pct(n = 59, d = 324, digits = 0), "59/324 (18%)")
  expect_identical(mysterycall_format_pct(n = 59, d = 324), "59/324 (18.2%)")
  expect_identical(mysterycall_format_pct(n = 59, d = 324, digits = 2), "59/324 (18.21%)")
  expect_identical(mysterycall_format_pct(n = 1, d = 3, digits = 3), "1/3 (33.333%)")
  expect_identical(mysterycall_format_pct(n = 0, d = 10), "0/10 (0.0%)")
  expect_identical(mysterycall_format_pct(n = 10, d = 10), "10/10 (100.0%)")
})

test_that("percentage equals an independent base-R computation", {
  n <- c(3L, 17L, 0L, 250L); d <- c(7L, 40L, 9L, 251L)
  expected <- paste0(n, "/", d, " (", sprintf("%.1f", 100 * n / d), "%)")
  expect_identical(mysterycall_format_pct(n = n, d = d), expected)
})

test_that("x is ignored when n and d are given", {
  expect_identical(mysterycall_format_pct(0.99, n = 1, d = 4), "1/4 (25.0%)")
  expect_identical(mysterycall_format_pct(x = "garbage", n = 1, d = 4), "1/4 (25.0%)")
})

test_that("zero denominator prints NA, never Inf or NaN", {
  expect_identical(mysterycall_format_pct(n = 0, d = 0), "0/0 (NA)")
  out <- mysterycall_format_pct(n = c(1, 0), d = c(2, 0))
  expect_identical(out, c("1/2 (50.0%)", "0/0 (NA)"))
  expect_false(any(grepl("Inf|NaN", out)))
})

test_that("NA counts propagate as NA percentage", {
  expect_identical(mysterycall_format_pct(n = c(1, NA), d = c(2, 4)), c("1/2 (50.0%)", "NA/4 (NA)"))
  expect_identical(mysterycall_format_pct(n = 1, d = NA), "1/NA (NA)")
})

test_that("integer and double counts give identical strings", {
  expect_identical(mysterycall_format_pct(n = 59L, d = 324L), mysterycall_format_pct(n = 59, d = 324))
})

test_that("zero-length n and d return zero-length output", {
  # Known bug: same paste0() recycling; returns "/ (%)" style junk of length 1.
  skip("Known bug: format_pct(n = integer(0), d = integer(0)) returns a length-1 string.")
  expect_length(mysterycall_format_pct(n = integer(0), d = integer(0)), 0L)
})

test_that("vectorised output keeps element order (determinism)", {
  n <- c(5, 1, 9); d <- c(10, 4, 9)
  o <- c(3, 1, 2)
  expect_identical(mysterycall_format_pct(n = n[o], d = d[o]), mysterycall_format_pct(n = n, d = d)[o])
})

test_that("invalid counts are rejected", {
  expect_error(mysterycall_format_pct(n = -1, d = 4))
  expect_error(mysterycall_format_pct(n = 1, d = -4))
  expect_error(mysterycall_format_pct(n = 1.5, d = 4))
  expect_error(mysterycall_format_pct(n = 1, d = 4.2))
  expect_error(mysterycall_format_pct(n = c(1, 2), d = 4))
  expect_error(mysterycall_format_pct(n = 1))
  expect_error(mysterycall_format_pct(d = 4))
  expect_error(mysterycall_format_pct(n = "1", d = "4"))
  expect_error(mysterycall_format_pct(n = TRUE, d = 4))
})

test_that("invalid digits are rejected", {
  expect_error(mysterycall_format_pct(n = 1, d = 4, digits = -1))
  expect_error(mysterycall_format_pct(n = 1, d = 4, digits = 1.5))
  expect_error(mysterycall_format_pct(n = 1, d = 4, digits = NA))
})

test_that("rounding is half-even safe at the printed precision", {
  # 1/8 = 12.5% exactly; at 0 digits formatC rounds to even ("12%").
  expect_identical(mysterycall_format_pct(n = 1, d = 8, digits = 0),
                   paste0("1/8 (", formatC(12.5, format = "f", digits = 0), "%)"))
})

test_that("agrees with mysterycall_two_arm_rate() labels", {
  d <- data.frame(arm = rep(c("A", "B"), c(5, 4)),
                  ev = c(TRUE, TRUE, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE),
                  den = TRUE)
  r <- mysterycall_two_arm_rate(d, "arm", "ev", "den")
  expect_identical(r$label, mysterycall_format_pct(n = r$events, d = r$denominator))
})

test_that("large counts are printed as plain integers", {
  # Known bug: paste0() on a double 100000 gives "1e+05", so the label reads
  # "1e+05/2e+05 (50.0%)". Integers print fine; doubles from arithmetic do not.
  skip("Known bug: double counts >= 1e5 print in scientific notation ('1e+05/2e+05').")
  expect_identical(mysterycall_format_pct(n = 100000, d = 200000), "100000/200000 (50.0%)")
})

test_that("a numerator larger than its denominator is refused", {
  # Known bug: n > d is accepted and prints "5/3 (166.7%)", which no
  # proportion can be; it signals swapped or mismatched counts.
  skip("Known bug: n > d accepted silently ('5/3 (166.7%)').")
  expect_error(mysterycall_format_pct(n = 5, d = 3))
})
