# US federal holidays as observed, in base R

The 11 federal holidays (New Year's Day, Martin Luther King Jr. Day,
Presidents Day, Memorial Day, Juneteenth, Independence Day, Labor Day,
Columbus Day, Veterans Day, Thanksgiving, Christmas) for each year, with
fixed-date holidays observed on Friday when they fall on Saturday and
Monday when they fall on Sunday. Needs no other package, so business
days can be counted when bizdays is unavailable.

## Usage

``` r
mysterycall_us_federal_holidays(start_year, end_year = start_year)
```

## Arguments

- start_year, end_year:

  Single integers, inclusive.

## Value

A sorted `Date` vector.

## See also

Other business days:
[`mysterycall_appointment_obtained()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_appointment_obtained.md),
[`mysterycall_business_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_business_days.md),
[`mysterycall_count_business_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_count_business_days.md),
[`mysterycall_us_federal_calendar()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_us_federal_calendar.md)

## Examples

``` r
h <- mysterycall_us_federal_holidays(2026, 2026)
as.Date(c("2026-06-19", "2026-07-03", "2026-11-26")) %in% h
#> [1] TRUE TRUE TRUE
```
