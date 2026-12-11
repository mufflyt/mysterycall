# Is a two-arm comparison paired, independent, or mixed?

Mystery-caller studies often call the same physician (or practice) under
every insurance arm. Those calls are paired, and an independent-samples
test (Welch t, chi-square, Fisher, Kruskal-Wallis, two-proportion z)
treats them as if they came from different physicians, which misstates
the standard error. This function reads the design off the data instead
of trusting the analyst to remember it.

## Usage

``` r
mysterycall_check_design(data, unit_col, arm_col)
```

## Arguments

- data:

  A data frame, one row per call.

- unit_col:

  Character. Column identifying the unit that can be called more than
  once (physician NPI, practice ID).

- arm_col:

  Character. Column holding the arm (for example insurance).

## Value

A list with `design` (`"paired"` when every unit appears in two or more
arms, `"independent"` when every unit appears in exactly one arm,
`"mixed"` otherwise), `n_units`, `n_multi_arm_units`,
`n_single_arm_units`, `n_rows`, and `arms`. Rows with a missing unit or
arm are not counted.

## See also

[`mysterycall_paired_acceptance_mcnemar()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_paired_acceptance_mcnemar.md),
[`mysterycall_within_unit_difference()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_within_unit_difference.md),
[`mysterycall_paired_wait_within_practice()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_paired_wait_within_practice.md)
for paired analyses.

## Examples

``` r
d <- data.frame(npi = rep(c("a", "b", "c"), each = 2),
                insurance = rep(c("Medicaid", "BCBS"), 3))
mysterycall_check_design(d, "npi", "insurance")$design   # "paired"
#> [1] "paired"
```
