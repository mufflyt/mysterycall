# Error class 6: wait-time arithmetic that hides errors (abs() on negative
# waits, a missing holiday calendar, weekend call dates relabelled, capped
# durations).

test_that("negative intervals are NA with a warning, never made positive", {
  expect_warning(r <- mysterycall_count_business_days("2024-03-12", "2024-03-05"),
                 "appointment_date < call_date")
  expect_true(is.na(r))
  expect_warning(r2 <- mysterycall:::.mc_count_business_days_base(as.Date("2024-03-12"),
                                                                    as.Date("2024-03-05")),
                 "appointment_date < call_date")
  expect_true(is.na(r2))
})

test_that("weekend call dates are flagged and not moved", {
  # 2024-03-09 is a Saturday.
  expect_warning(r <- mysterycall_count_business_days("2024-03-09", "2024-03-15"),
                 "1 call date\\(s\\) fall on a weekend")
  expect_identical(r, mysterycall_count_business_days("2024-03-11", "2024-03-15") + 0L)
  d <- data.frame(call_date = as.Date(c("2024-03-09", "2024-03-11")),
                  appointment_date = as.Date("2024-03-15"))
  expect_warning(out <- suppressMessages(mysterycall_business_days(d)), "weekend")
  expect_identical(out$call_date, d$call_date)   # not relabelled to Friday
})

test_that("weekday intervals raise nothing", {
  expect_silent(r <- mysterycall_count_business_days("2026-02-02", "2026-02-06"))
  expect_identical(r, 4L)
})

test_that("a calendar name that does not exist is an error", {
  skip_if_not_installed("bizdays")
  expect_error(mysterycall_count_business_days("2024-03-11", "2024-03-15", calendar = "US/NoSuch"),
               "not registered")
  d <- data.frame(call_date = as.Date("2024-03-11"), appointment_date = as.Date("2024-03-15"))
  expect_error(suppressMessages(mysterycall_business_days(d, calendar = "US/NoSuch")),
               "not registered")
})

test_that("a calendar without holidays is flagged", {
  skip_if_not_installed("bizdays")
  cal <- bizdays::create.calendar("mc_no_holidays", weekdays = c("saturday", "sunday"))
  expect_warning(mysterycall_count_business_days("2024-03-11", "2024-03-15", calendar = cal),
                 "no holidays")
  expect_warning(mysterycall_count_business_days("2024-03-11", "2024-03-15",
                                                 calendar = "mc_no_holidays"),
                 "no holidays")
})

test_that("Kaplan-Meier refuses negative waits and censors long ones out loud", {
  skip_if_not_installed("survival")
  d <- data.frame(days = c(5, 10, 200, 8, 3, 12), offered = c(1, 1, 1, 1, 0, 1),
                  insurance = rep(c("M", "B"), 3))
  expect_message(km <- mysterycall_kaplan_meier(d, time_col = "days", event_col = "offered",
                                                group_col = "insurance", plot = FALSE),
                 "1 row\\(s\\) with 'days' > 90 were censored at 90 \\(1 event")
  neg <- d; neg$days[2] <- -4
  expect_error(mysterycall_kaplan_meier(neg, time_col = "days", event_col = "offered",
                                        group_col = "insurance", plot = FALSE),
               "negative 'days'")
})

test_that("parse_duration does not cap long calls", {
  expect_equal(mysterycall_parse_duration("95 min", output_unit = "minutes"), 95)
  expect_equal(mysterycall_parse_duration("600"), 36000)
})
