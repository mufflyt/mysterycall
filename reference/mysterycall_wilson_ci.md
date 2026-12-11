# Wilson score confidence interval for a binomial proportion

Vectorized Wilson score interval (no continuity correction). Unlike the
Wald interval it stays inside `[0, 1]` and keeps sensible coverage at
proportions near 0 or 1 and at small `n`, which is the usual situation
for per-stratum acceptance rates in a mystery-caller study.

## Usage

``` r
mysterycall_wilson_ci(x, n, conf_level = 0.95)
```

## Arguments

- x:

  Number of successes. Whole, non-negative numbers; `NA` allowed.

- n:

  Number of trials. Whole, non-negative numbers, each `>= x`; `NA`
  allowed.

- conf_level:

  Confidence level, a single number strictly between 0 and

  1.  Default `0.95`.

## Value

A data frame with one row per element and columns `x`, `n`, `proportion`
(`x / n`), `lower` and `upper`.

## Details

`x` and `n` are recycled to a common length (each must have length 1 or
the common length). A row with `n = 0` has no defined proportion and is
returned with `proportion`, `lower` and `upper` all `NA` rather than
raising an error, so a table of strata can include empty cells. An `NA`
in `x` or `n` likewise gives an `NA` row. Values are not rounded; the
bounds are exactly 0 when `x = 0` and exactly 1 when `x = n`.

## See also

[`mysterycall_bootstrap_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_bootstrap_ci.md)
for resampling intervals.

## Examples

``` r
mysterycall_wilson_ci(c(0, 12, 40), c(10, 40, 40))
#>    x  n proportion     lower     upper
#> 1  0 10        0.0 0.0000000 0.2775328
#> 2 12 40        0.3 0.1807485 0.4543002
#> 3 40 40        1.0 0.9123784 1.0000000
mysterycall_wilson_ci(0, 0)   # empty cell -> NA row
#>   x n proportion lower upper
#> 1 0 0         NA    NA    NA
```
