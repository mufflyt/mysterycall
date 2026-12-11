# Check that an assignment is balanced within strata

Alternating arm or scenario assignment numbered over the wrong group
(all physicians instead of within each specialty, say) produces arms of
136 and 185 that nobody notices until the analysis. This reports the
counts of each assigned value within each stratum and flags strata where
the largest and smallest count differ by more than `tolerance`.

## Usage

``` r
mysterycall_check_balance(
  data,
  assign_col,
  by = NULL,
  tolerance = 1L,
  strict = FALSE
)
```

## Arguments

- data:

  A data frame.

- assign_col:

  Character. The assigned arm or scenario column.

- by:

  Optional character vector of stratum columns. `NULL` checks the whole
  data set as one stratum.

- tolerance:

  Non-negative integer. Largest allowed difference between the most and
  least frequent assigned value within a stratum. Default `1`. Every
  value of `assign_col` seen anywhere counts in every stratum, so a
  stratum missing an arm entirely is imbalanced.

- strict:

  Logical. `TRUE` errors on imbalance; `FALSE` (default) warns.

## Value

Invisibly, a data frame with the stratum columns, one count column per
assigned value, `imbalance` and `balanced`.

## Examples

``` r
d <- data.frame(spec = rep(c("A", "B"), each = 4),
                arm = c("M", "B", "M", "B", "M", "M", "M", "B"))
mysterycall_check_balance(d, "arm", by = "spec")
#> Warning: 'arm' is imbalanced in 1 of 2 stratum/strata (tolerance 1); worst: B=1, M=3.
```
