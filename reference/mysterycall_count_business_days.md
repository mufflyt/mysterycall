# Count business days between two dates (vectorized)

Returns the number of Mon-Fri working days, excluding US federal
holidays, between `start_date` (exclusive) and `end_date` (inclusive).
This matches the `business_days_until_appointment` convention used in
mystery caller studies: a call made on Monday for an appointment on
Friday of the same week returns 4.

## Usage

``` r
mysterycall_count_business_days(start_date, end_date, calendar = NULL)
```

## Arguments

- start_date:

  Date of the mystery call. Accepts `Date`, `POSIXct`, or a character
  vector in `"YYYY-MM-DD"` format. Vectorised.

- end_date:

  Date of the offered appointment. Same types accepted.

- calendar:

  A `bizdays` calendar from
  [`mysterycall_us_federal_calendar()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_us_federal_calendar.md),
  or the name of a registered `bizdays` calendar. A name that is not
  registered is an error, and a calendar with no holidays (such as
  `"weekends"`) raises a warning. When `NULL` (default) a US federal
  holiday calendar covering 2021 - 2036 is built automatically.

## Value

Integer vector the same length as `start_date`.

## Details

Pairs where `end_date < start_date` or either date is `NA` return `NA`;
a negative interval also raises a warning with its count (it is never
turned positive). Pairs where `end_date == start_date` return `0`. A
call date on a Saturday or Sunday raises a warning (calls are made on
weekdays, so it is probably a data-entry error) but is not moved: the
count starts from the next business day, as `bizdays` does.

## See also

[`mysterycall_business_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_business_days.md),
[`mysterycall_us_federal_calendar()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_us_federal_calendar.md)

Other business days:
[`mysterycall_appointment_obtained()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_appointment_obtained.md),
[`mysterycall_business_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_business_days.md),
[`mysterycall_us_federal_calendar()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_us_federal_calendar.md),
[`mysterycall_us_federal_holidays()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_us_federal_holidays.md)

## Examples

``` r
# Monday to Friday of the same week = 4 business days
mysterycall_count_business_days("2026-02-02", "2026-02-06")
#> [1] 4

# Spans Presidents Day 2026 (Mon Feb 16) = 4, not 5
mysterycall_count_business_days("2026-02-13", "2026-02-20")
#> [1] 4
```
