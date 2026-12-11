# Printing Counts and Percentages Together

## The problem: a percentage that does not match its counts

In a journal revision the abstract said 18% of Medicaid calls ended in a
referral, the table said 59 of 330, and 59/330 is 17.9%. The percentage
had been computed over calls that reached a person (324) while the table
showed all calls. Each number was right for some denominator; together
they were inconsistent, and a reviewer noticed.

Passing the counts makes the label a function of one numerator and one
denominator:

## A runnable example

``` r

mysterycall_format_pct(n = 59, d = 324)
#> [1] "59/324 (18.2%)"
mysterycall_format_pct(n = 59, d = 324, digits = 0)
#> [1] "59/324 (18%)"
mysterycall_format_pct(n = c(59, 12, 0), d = c(324, 298, 0))
#> [1] "59/324 (18.2%)" "12/298 (4.0%)"  "0/0 (NA)"
```

The old interface is unchanged:

``` r

mysterycall_format_pct(0.1821)
#> [1] "18.2%"
mysterycall_format_pct(c(0.5, NA), digits = 0)
#> [1] "50%" NA
```

In a table, build the label from the same columns you report:

``` r

tab <- data.frame(arm = c("Medicaid", "BCBS"), referrals = c(59L, 12L),
                  reached = c(324L, 298L))
tab$label <- mysterycall_format_pct(n = tab$referrals, d = tab$reached)
tab
#>        arm referrals reached          label
#> 1 Medicaid        59     324 59/324 (18.2%)
#> 2     BCBS        12     298  12/298 (4.0%)
```

## How to read the output

- `"59/324 (18.2%)"`: the counts are printed verbatim, the percentage is
  `100 * n / d` rounded to `digits`.
- A zero denominator prints `"0/0 (NA)"`, not `"NaN%"` or `"0%"`, so an
  empty cell is visible.
- When `n` or `d` is supplied, `x` is ignored.

## Pitfalls

- **`n` and `d` must be the same length** and non-negative whole
  numbers; mismatches are errors rather than silent recycling.
- **The denominator is your decision.** This helper keeps the label
  consistent with the counts you pass; it cannot tell you whether “all
  calls” or “calls reaching a person” is right. For two arms, use
  [`mysterycall_two_arm_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_two_arm_rate.md)
  so both arms share one denominator definition.
- **Trailing zeros are kept** (`"10.0%"`), so columns align.
