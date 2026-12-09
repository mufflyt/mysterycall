test_that("2026 federal holidays as observed", {
  h <- mysterycall_us_federal_holidays(2026)
  expect_length(h, 11L)
  expect_true(all(as.Date(c("2026-01-01", "2026-01-19", "2026-02-16", "2026-05-25",
                            "2026-06-19", "2026-07-03", "2026-09-07", "2026-10-12",
                            "2026-11-11", "2026-11-26", "2026-12-25")) %in% h))
  expect_false(as.Date("2026-07-04") %in% h)            # Saturday, observed Friday 3rd
  expect_true(as.Date("2027-07-05") %in% mysterycall_us_federal_holidays(2027))  # Sunday -> Monday
  expect_error(mysterycall_us_federal_holidays(2027, 2026), ">=")
})

test_that("calendar built from the shared holiday list is unchanged", {
  skip_if_not_installed("bizdays")
  cal <- mysterycall_us_federal_calendar(2025, 2027)
  expect_false(bizdays::is.bizday(as.Date("2026-11-26"), cal))
  expect_identical(mysterycall_count_business_days("2026-02-13", "2026-02-20", cal), 4L)
})

test_that("base-R counter matches bizdays on 300 random pairs", {
  skip_if_not_installed("bizdays")
  set.seed(3)
  a <- as.Date("2026-01-01") + sample(0:700, 300, TRUE)
  b <- a + sample(-2:90, 300, TRUE)
  cal <- mysterycall_us_federal_calendar(2025, 2029)
  ref <- suppressWarnings(mysterycall_count_business_days(a, b, cal))
  expect_identical(mysterycall:::.mc_count_business_days_base(a, b), ref)
  expect_identical(mysterycall:::.mc_count_business_days_base("2026-07-02", "2026-07-06"), 1L)
  expect_identical(mysterycall:::.mc_count_business_days_base(
    c("2026-06-13", "2026-06-13", "2026-06-19"), c("2026-06-15", "2026-06-16", "2026-06-22")), c(0L, 1L, 0L))
})
