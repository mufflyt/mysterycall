# Is This Ratio Consistent with Its Interval?

## The problem: an estimate, an interval and a P from different runs

In a revision a table row read “IRR 1.30 (95% CI 1.02 to 1.41), P =
0.20”. Each number had been copied at a different time. Two internal
checks would have flagged it without rerunning anything:

1.  A ratio estimated on the log scale sits at the **geometric
    midpoint** of its Wald interval: `est = sqrt(lower * upper)`. Here
    `sqrt(1.02 * 1.41)` is 1.20, not 1.30.
2.  The interval excludes 1 **exactly when** P is below 0.05. Here the
    interval excludes 1 and P is 0.20.

## A runnable example

``` r

tab <- data.frame(
  row   = c("consistent", "wrong estimate", "wrong P", "rounded"),
  est   = c(1.30, 1.30, 1.30, 1.31),
  lower = c(1.10, 1.02, 1.10, 1.10),
  upper = c(1.53, 1.41, 1.53, 1.53),
  p     = c(0.002, 0.03, 0.20, 0.002)
)
cbind(row = tab$row,
      mysterycall_check_ratio_ci(tab$est, tab$lower, tab$upper, p = tab$p))
#>              row  est lower upper midpoint_ok ci_p_ok
#> 1     consistent 1.30  1.10  1.53        TRUE    TRUE
#> 2 wrong estimate 1.30  1.02  1.41       FALSE    TRUE
#> 3        wrong P 1.30  1.10  1.53        TRUE   FALSE
#> 4        rounded 1.31  1.10  1.53        TRUE    TRUE
```

## How to read the output

- `midpoint_ok`: `|sqrt(lower * upper) - est| <= tol`. For the first
  row, `sqrt(1.10 * 1.53) = 1.297`, which rounds to the printed 1.30.
- The “rounded” row (1.31) passes too: `tol = 0.015` allows for
  two-decimal rounding of all three numbers. Tighten `tol` for numbers
  printed to three places.
- `ci_p_ok`: whether “interval excludes 1” and “P \< alpha” agree. It is
  `NA` when `p` is not supplied.
- Use the same `alpha` as the interval: `alpha = 0.01` for a 99%
  interval.

## Pitfalls

- **Only for log-scale ratios** (IRR, OR, HR, RR from log or logit links
  with Wald intervals). Profile-likelihood or bootstrap intervals are
  not symmetric on the log scale, and small mismatches there are
  expected.
- **Multiplicity-adjusted intervals** pair with adjusted P values.
  Checking an adjusted interval against a raw P will fail, correctly.
- **P exactly at alpha** counts as not significant (`p < alpha`), so a
  CI whose bound sits exactly on 1 is the edge case to check by hand.
- Inputs must be non-negative and the same length; a negative “ratio” is
  an error because it is not a ratio.
