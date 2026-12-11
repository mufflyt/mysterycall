# Guard against filtering on a column that was already imputed

Filtering `!is.na(x)` after `x` has been filled drops nothing, so a
"complete-case" sensitivity analysis silently equals the imputed one.
`mysterycall_mark_imputed()` fills a column and records which values
were imputed, both as an attribute and as a logical companion column
`<col>_imputed` (the companion survives row subsetting; the attribute
may not). `mysterycall_check_impute_then_filter()` errors when any of
`cols` is marked imputed. `mysterycall_complete_case()` keeps rows
observed on every column in `cols`, using the companion for imputed
columns.

## Usage

``` r
mysterycall_mark_imputed(data, col, method = "median")

mysterycall_check_impute_then_filter(data, cols)

mysterycall_complete_case(data, cols)
```

## Arguments

- data:

  A data frame.

- col:

  Character. Column to fill.

- method:

  `"median"`, `"mean"`, or a function of the observed values returning
  one fill value.

- cols:

  Character vector of columns.

## Value

`mysterycall_mark_imputed()` and `mysterycall_complete_case()` return a
data frame. `mysterycall_check_impute_then_filter()` returns `data`
invisibly or errors.

## Details

A column derived from an imputed one (for example a z-score) is not
marked automatically: derive it before filling, or mark it as well.

## Examples

``` r
d <- data.frame(svi = c(0.2, NA, 0.8, NA))
d <- mysterycall_mark_imputed(d, "svi", "median")
nrow(mysterycall_complete_case(d, "svi"))
#> [1] 2
try(mysterycall_check_impute_then_filter(d, "svi"))
#> Error : Complete-case filter on imputed column(s): `svi`. `!is.na()` drops nothing after imputation; use mysterycall_complete_case().
```
