# Business Days Need Holidays: US Federal Holidays as Observed

## The problem: weekdays are not business days

The Methods of a submitted manuscript said waits were measured in
business days. The code counted Monday to Friday and nothing else. Calls
placed the week of Thanksgiving or between Christmas and New Year were
credited with business days on which no office was open, which shortens
apparent waits in exactly the weeks when access is worst. A reviewer
asked which holidays were excluded; the answer was none.

[`mysterycall_us_federal_holidays()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_us_federal_holidays.md)
gives the holiday list in base R, with no dependency on bizdays, so the
count can always exclude them.

## The holidays for one year

``` r

h <- mysterycall_us_federal_holidays(2026)
data.frame(date = h, weekday = weekdays(h))
#>          date   weekday
#> 1  2026-01-01  Thursday
#> 2  2026-01-19    Monday
#> 3  2026-02-16    Monday
#> 4  2026-05-25    Monday
#> 5  2026-06-19    Friday
#> 6  2026-07-03    Friday
#> 7  2026-09-07    Monday
#> 8  2026-10-12    Monday
#> 9  2026-11-11 Wednesday
#> 10 2026-11-26  Thursday
#> 11 2026-12-25    Friday
length(h)
#> [1] 11
```

Eleven holidays: New Year’s Day, Martin Luther King Jr. Day, Presidents
Day, Memorial Day, Juneteenth, Independence Day, Labor Day, Columbus
Day, Veterans Day, Thanksgiving and Christmas. Every date is a weekday.

## Observed dates

A fixed-date holiday on a Saturday is observed the Friday before; on a
Sunday, the Monday after. In 2026 July 4 is a Saturday, so the observed
holiday is Friday July 3. In 2027 Juneteenth (Saturday) moves to June
18, Independence Day (Sunday) to July 5 and Christmas (Saturday) to
December 24:

``` r

as.Date(c("2026-07-03", "2026-07-04")) %in% h
#> [1]  TRUE FALSE
h27 <- mysterycall_us_federal_holidays(2027)
as.Date(c("2027-06-18", "2027-07-05", "2027-12-24")) %in% h27
#> [1] TRUE TRUE TRUE
```

Ranges are inclusive:

``` r

length(mysterycall_us_federal_holidays(2024, 2027))
#> [1] 44
```

## Counting business days with it

``` r

call_date  <- as.Date("2026-11-23")   # Monday of Thanksgiving week
appt_date  <- as.Date("2026-12-04")
days <- seq(call_date + 1, appt_date, by = "day")
weekday_only <- sum(!format(days, "%u") %in% c("6", "7"))
business     <- sum(!format(days, "%u") %in% c("6", "7") &
                    !days %in% mysterycall_us_federal_holidays(2026))
c(weekdays = weekday_only, business_days = business)
#>      weekdays business_days 
#>             9             8
```

Thanksgiving costs one business day here. Over a cohort of calls in late
November and December the bias is systematic, not noise. In practice use
[`mysterycall_count_business_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_count_business_days.md)
or
[`mysterycall_business_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_business_days.md),
which use this list (through bizdays when it is installed).

## Pitfalls

- A holiday observed in the previous year belongs to the year it
  honours. New Year’s Day 2028 falls on a Saturday and is observed on
  Friday 2027-12-31, so that date appears in
  `mysterycall_us_federal_holidays(2028)` rather than `(2027)`. When
  counting days near a year boundary, request the following year as
  well:

``` r

as.Date("2027-12-31") %in% mysterycall_us_federal_holidays(2027)
#> [1] FALSE
as.Date("2027-12-31") %in% mysterycall_us_federal_holidays(2027, 2028)
#> [1] TRUE
```

- Only federal holidays are included. Offices that close the day after
  Thanksgiving or on state holidays are not modelled; say so in the
  Methods.
- Inauguration Day, a holiday only for federal workers in the Washington
  DC area, is not included.
- Name the calendar in the Methods (“business days excluding US federal
  holidays as observed”) and in `mysterycall_stamp(calendar = )`.
