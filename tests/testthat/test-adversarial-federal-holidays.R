# Adversarial tests for mysterycall_us_federal_holidays().
# Known answers are the OPM federal holiday schedules for 2024 to 2027
# (https://www.opm.gov/policy-data-oversight/pay-leave/federal-holidays/),
# including the observed Friday/Monday dates when a fixed holiday falls on a
# weekend.

opm <- list(
  `2024` = c("2024-01-01", "2024-01-15", "2024-02-19", "2024-05-27", "2024-06-19",
             "2024-07-04", "2024-09-02", "2024-10-14", "2024-11-11", "2024-11-28",
             "2024-12-25"),
  `2025` = c("2025-01-01", "2025-01-20", "2025-02-17", "2025-05-26", "2025-06-19",
             "2025-07-04", "2025-09-01", "2025-10-13", "2025-11-11", "2025-11-27",
             "2025-12-25"),
  `2026` = c("2026-01-01", "2026-01-19", "2026-02-16", "2026-05-25", "2026-06-19",
             "2026-07-03", "2026-09-07", "2026-10-12", "2026-11-11", "2026-11-26",
             "2026-12-25"),
  `2027` = c("2027-01-01", "2027-01-18", "2027-02-15", "2027-05-31", "2027-06-18",
             "2027-07-05", "2027-09-06", "2027-10-11", "2027-11-11", "2027-11-25",
             "2027-12-24")
)

for (yr in names(opm)) {
  local({
    y <- as.integer(yr)
    test_that(paste("holidays match the OPM schedule for", y), {
      h <- mysterycall_us_federal_holidays(y)
      expect_s3_class(h, "Date")
      expect_identical(h, as.Date(opm[[yr]]))
      expect_length(h, 11L)
    })
  })
}

test_that("a multi-year range is the union of the single years", {
  h <- mysterycall_us_federal_holidays(2024, 2027)
  expect_identical(h, as.Date(unlist(opm, use.names = FALSE)))
  expect_length(h, 44L)
  expect_false(is.unsorted(h, strictly = TRUE))
})

test_that("observed shifts: Saturday goes to Friday, Sunday goes to Monday", {
  h <- mysterycall_us_federal_holidays(2026, 2027)
  # 2026-07-04 is a Saturday -> Friday 2026-07-03
  expect_identical(weekdays(as.Date("2026-07-04")), "Saturday")
  expect_true(as.Date("2026-07-03") %in% h)
  expect_false(as.Date("2026-07-04") %in% h)
  # 2027-06-19 Saturday -> 2027-06-18
  expect_true(as.Date("2027-06-18") %in% h)
  expect_false(as.Date("2027-06-19") %in% h)
  # 2027-07-04 Sunday -> 2027-07-05
  expect_identical(weekdays(as.Date("2027-07-04")), "Sunday")
  expect_true(as.Date("2027-07-05") %in% h)
  expect_false(as.Date("2027-07-04") %in% h)
  # 2027-12-25 Saturday -> 2027-12-24
  expect_true(as.Date("2027-12-24") %in% h)
  expect_false(as.Date("2027-12-25") %in% h)
})

test_that("New Year's Day on a Saturday is observed on the prior December 31", {
  # 2022-01-01 is a Saturday; OPM lists Friday 2021-12-31.
  h22 <- mysterycall_us_federal_holidays(2022)
  expect_identical(h22[1], as.Date("2021-12-31"))
  expect_false(as.Date("2022-01-01") %in% h22)
  # 2028-01-01 is a Saturday; its observed date belongs to the 2028 list.
  h28 <- mysterycall_us_federal_holidays(2028)
  expect_identical(h28[1], as.Date("2027-12-31"))
  # Design: holidays are listed under the year of the holiday, so the 2027
  # list does not hold the observed date of New Year 2028 (OPM does the same).
  expect_false(as.Date("2027-12-31") %in% mysterycall_us_federal_holidays(2027))
  expect_true(as.Date("2027-12-31") %in% mysterycall_us_federal_holidays(2027, 2028))
})

test_that("every observed holiday falls on a weekday, 11 per year, for 1990 to 2060", {
  h <- mysterycall_us_federal_holidays(1990, 2060)
  wd <- as.POSIXlt(h)$wday
  expect_false(any(wd %in% c(0L, 6L)))
  expect_length(h, 11L * 71L)
  expect_false(is.unsorted(h, strictly = TRUE))
  expect_false(anyDuplicated(h) > 0L)
})

test_that("floating holidays land on the right weekday and week", {
  h <- mysterycall_us_federal_holidays(2000, 2040)
  lt <- as.POSIXlt(h)
  mon <- lt$mon + 1L; mday <- lt$mday; wday <- lt$wday
  # MLK: Monday 15-21 January
  # (New Year observed on Monday 2 January is excluded by mday > 2)
  mlk <- h[mon == 1L & wday == 1L & mday > 2L]
  expect_true(all(as.POSIXlt(mlk)$mday >= 15L & as.POSIXlt(mlk)$mday <= 21L))
  expect_length(mlk, 41L)
  # Memorial Day: Monday 25-31 May
  mem <- h[mon == 5L]
  expect_length(mem, 41L)
  expect_true(all(as.POSIXlt(mem)$wday == 1L & as.POSIXlt(mem)$mday >= 25L))
  # Thanksgiving: Thursday 22-28 November
  tg <- h[mon == 11L & wday == 4L & mday >= 22L]
  expect_length(tg, 41L)
  expect_true(all(as.POSIXlt(tg)$mday <= 28L))
  # Labor Day: Monday 1-7 September
  lab <- h[mon == 9L]
  expect_true(all(as.POSIXlt(lab)$wday == 1L & as.POSIXlt(lab)$mday <= 7L))
  # Columbus Day: Monday 8-14 October
  col <- h[mon == 10L]
  expect_true(all(as.POSIXlt(col)$wday == 1L & as.POSIXlt(col)$mday %in% 8:14))
})

test_that("Juneteenth is absent from no year (the function applies it every year)", {
  h <- mysterycall_us_federal_holidays(2024, 2030)
  jt <- h[format(h, "%m") == "06"]
  expect_length(jt, 7L)
  expect_true(all(format(jt, "%d") %in% c("18", "19", "20")))
})

test_that("results are deterministic and integer-valued years behave like doubles", {
  expect_identical(mysterycall_us_federal_holidays(2026),
                   mysterycall_us_federal_holidays(2026L))
  expect_identical(mysterycall_us_federal_holidays(2026, 2026),
                   mysterycall_us_federal_holidays(2026))
  expect_identical(mysterycall_us_federal_holidays(2025, 2026),
                   mysterycall_us_federal_holidays(2025, 2026))
})

test_that("input validation rejects bad years", {
  expect_error(mysterycall_us_federal_holidays("2026"), "single number")
  expect_error(mysterycall_us_federal_holidays(c(2025, 2026)), "single number")
  expect_error(mysterycall_us_federal_holidays(2026, c(2027, 2028)), "single number")
  expect_error(mysterycall_us_federal_holidays(2027, 2026), ">=")
  expect_error(mysterycall_us_federal_holidays(numeric(0)), "single number")
  expect_error(mysterycall_us_federal_holidays(NA_real_))
  expect_error(mysterycall_us_federal_holidays(NULL), "single number")
})

test_that("the business-day counter uses the observed dates", {
  # Thu 2026-07-02 to Mon 2026-07-06: Fri 07-03 is the observed holiday,
  # so only Monday counts.
  expect_identical(
    mysterycall:::.mc_count_business_days_base(as.Date("2026-07-02"), as.Date("2026-07-06")),
    1L)
  # Thu 2027-12-30 to Mon 2028-01-03: Fri 2027-12-31 is observed New Year.
  expect_identical(
    mysterycall:::.mc_count_business_days_base(as.Date("2027-12-30"), as.Date("2028-01-03")),
    1L)
  # Thu 2027-12-23 to Mon 2027-12-27: Fri 12-24 is observed Christmas.
  expect_identical(
    mysterycall:::.mc_count_business_days_base(as.Date("2027-12-23"), as.Date("2027-12-27")),
    1L)
})
