# Median-impute then standardise a numeric covariate

The usual one-liner for putting continuous covariates on a comparable
scale before a regression,
`v[is.na(v)] <- median(v, na.rm = TRUE); as.numeric(scale(v))`, hides
two numbers a methods section has to report: how many values were
imputed, and the centre and scale used (needed to put a coefficient back
into original units, or to score new data on the same scale). This does
the same computation and records both.

## Usage

``` r
mysterycall_impute_standardize(x)
```

## Arguments

- x:

  Numeric vector, or character holding numbers (as read with
  `colClasses = "character"`). Blank strings are missing.

## Value

Numeric vector of z-scores, the same length as `x`, with attributes:

- `n_imputed`:

  Integer: number of values that were missing and replaced.

- `impute_value`:

  The observed median used to fill them.

- `center`:

  Mean of the imputed vector (subtracted).

- `scale`:

  Standard deviation of the imputed vector (divided by).

`x_original = z * attr(z, "scale") + attr(z, "center")` for the
non-imputed rows.

## Details

Missing values are replaced by the median of the observed values; the
result is then centred on its mean and divided by its standard
deviation, exactly as [`scale()`](https://rdrr.io/r/base/scale.html)
does after imputation. Imputing before standardising pulls the standard
deviation in a little (imputed rows sit at the median), which is why the
imputed count belongs in the methods.

## Errors

- A character value that is neither blank nor a number (`"12a"`) is an
  error: silently imputing it would hide a parsing problem as
  missingness.

- Fewer than two distinct observed values is an error: the standard
  deviation is zero (or undefined) and a z-score has no meaning.

- Non-finite values (`Inf`) are an error.

## Examples

``` r
z <- mysterycall_impute_standardize(c(10, 20, NA, 40, 30))
z
#> [1] -1.3416408 -0.4472136  0.0000000  1.3416408  0.4472136
#> attr(,"n_imputed")
#> [1] 1
#> attr(,"impute_value")
#> [1] 25
#> attr(,"center")
#> [1] 25
#> attr(,"scale")
#> [1] 11.18034
attr(z, "n_imputed")
#> [1] 1

# A coefficient per 1 SD converts back to original units with attr(, "scale")
attr(z, "scale")
#> [1] 11.18034
```
