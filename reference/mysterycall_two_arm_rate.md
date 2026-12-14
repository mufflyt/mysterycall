# Event rates in two arms over one shared denominator, with Fisher's exact test

Counts events in each arm over the rows flagged by a single logical
denominator column, so both arms use the same definition of "eligible".
Rates computed from two hand-built denominators (for example, all calls
in one arm but only connected calls in the other) are a common source of
misleading comparisons; this helper makes that impossible and refuses
data where the definition visibly differs.

## Usage

``` r
mysterycall_two_arm_rate(
  data,
  arm_col,
  event_col,
  denominator_col,
  digits = 1,
  unit_col = NULL
)
```

## Arguments

- data:

  A data frame, one row per call.

- arm_col:

  Character. Column with exactly two arms.

- event_col:

  Character. Logical event column.

- denominator_col:

  Character. Logical column; `TRUE` rows form the denominator in both
  arms.

- digits:

  Integer. Decimal places for the percentage label.

- unit_col:

  Optional character. Column identifying the physician or practice. When
  given, a paired or mixed design (any unit called in both arms; see
  [`mysterycall_check_design()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_design.md))
  is an error, because Fisher's test assumes the arms hold different
  units. Without it the function assumes the arms are independent: it is
  for unpaired designs only.

## Value

A data frame with one row per arm: `arm`, `events`, `denominator`,
`proportion`, `label` (for example `"59/324 (18.2%)"`), and the
two-sided Fisher exact `p_value` with `test` repeated on both rows.

## Details

An `NA` arm on an eligible row is an error rather than a silent drop,
and so is an arm with no eligible rows, since Fisher's test would report
P = 1 for a comparison that is undefined.

## See also

Other table helpers:
[`mysterycall_disparities_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_disparities_table.md),
[`mysterycall_format_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_ci.md),
[`mysterycall_format_p()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_p.md),
[`mysterycall_format_pct()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_pct.md),
[`mysterycall_max_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_max_table.md),
[`mysterycall_min_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_min_table.md),
[`mysterycall_model_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_model_table.md),
[`mysterycall_rate_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_rate_table.md),
[`mysterycall_table_percentages()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table_percentages.md),
[`mysterycall_table_proportion()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table_proportion.md),
[`print.mysterycall_disparities_table()`](https://mufflyt.github.io/mysterycall/reference/print.mysterycall_disparities_table.md)

## Examples

``` r
d <- data.frame(arm = rep(c("Medicaid", "BCBS"), c(330, 300)),
                referral = c(rep(TRUE, 59), rep(FALSE, 271), rep(FALSE, 300)),
                reached = c(rep(TRUE, 324), rep(FALSE, 6), rep(TRUE, 298), rep(FALSE, 2)))
mysterycall_two_arm_rate(d, "arm", "referral", "reached", digits = 0)
#>        arm events denominator proportion        label      p_value
#> 1     BCBS      0         298  0.0000000   0/298 (0%) 1.602188e-18
#> 2 Medicaid     59         324  0.1820988 59/324 (18%) 1.602188e-18
#>                  test
#> 1 Fisher's exact test
#> 2 Fisher's exact test
```
