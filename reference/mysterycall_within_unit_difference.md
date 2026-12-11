# Paired within-unit differences between two arms

For designs where each unit (physician, office) is called under both
arms, computes the difference `treatment - reference` within each unit,
the "each office is its own control" contrast. Repeat calls in one
design cell are averaged first, so a repeat attempt cannot enter a pair
twice.

## Usage

``` r
mysterycall_within_unit_difference(
  data,
  outcome,
  arm_col,
  unit_col,
  arms,
  by = NULL,
  conf_level = 0.95
)
```

## Arguments

- data:

  A data frame, one row per call.

- outcome:

  Character. Numeric outcome column (for example business days).

- arm_col:

  Character. Arm column.

- unit_col:

  Character. Unit identifier column.

- arms:

  Character of length 2: `c(treatment, reference)`.

- by:

  Optional character. Stratum column (for example scenario).

- conf_level:

  Confidence level for the t interval.

## Value

A data frame, one row per stratum plus `"overall"`: `stratum`,
`n_units`, `mean_treatment`, `mean_reference`, `mean_diff`, `conf_low`,
`conf_high`, `p_t` (one-sample t), `p_wilcoxon` (signed rank) and
`p_sign` (exact sign test). Tests are `NA` with fewer than 3 pairs. The
unit-level pairs are in `attr(, "pairs")`.

## Details

Each `by` stratum is summarised over its unit-level pairs. The
`"overall"` row first collapses each unit to the mean of its stratum
differences, so a unit contributing three strata still counts once. A
unit whose `by` value is `NA` is left out of the stratum rows, with a
warning giving the count, but still counts in `"overall"`.

## Examples

``` r
d <- data.frame(npi = rep(1:6, each = 2), ins = rep(c("Medicaid", "BCBS"), 6),
                days = c(30, 20, 25, 25, 40, 31, 12, 10, 33, 30, 50, 41))
mysterycall_within_unit_difference(d, "days", "ins", "npi", c("Medicaid", "BCBS"))
#>   stratum n_units mean_treatment mean_reference mean_diff  conf_low conf_high
#> 1 overall       6       31.66667       26.16667       5.5 0.9618733  10.03813
#>          p_t p_wilcoxon p_sign
#> 1 0.02638831 0.05790727 0.0625
```
