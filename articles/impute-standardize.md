# Median Imputation and Standardisation, Reported

## The problem

Continuous covariates (practice density, a fee index, a vulnerability
score) are usually put on a z-score scale before a regression so their
coefficients are comparable. The familiar one-liner is

``` r

v[is.na(v)] <- median(v, na.rm = TRUE)
as.numeric(scale(v))
```

It works, but it throws away two things the methods section has to
report: how many values were imputed, and the centre and scale used.
Without the scale there is no way to turn “per 1 SD” back into original
units, and without the centre there is no way to score new data on the
same scale.

## The function

[`mysterycall_impute_standardize()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_impute_standardize.md)
does the same computation and keeps both as attributes.

``` r

set.seed(11)
svi <- round(runif(12, 0, 1), 2)
svi[c(3, 8)] <- NA
z <- mysterycall_impute_standardize(svi)
round(as.numeric(z), 2)
#>  [1]  0.01 -0.86 -0.39 -0.83 -0.67  2.09 -0.58 -0.39  1.88 -0.48 -0.30  0.51
attributes(z)[c("n_imputed", "impute_value", "center", "scale")]
#> $n_imputed
#> [1] 2
#> 
#> $impute_value
#> [1] 0.15
#> 
#> $center
#> [1] 0.2758333
#> 
#> $scale
#> [1] 0.3218542
```

## Reading the output

- `n_imputed`: values that were missing and filled with the median. Two
  here, which goes in the methods (“two of twelve values were
  median-imputed”).
- `impute_value`: the observed median used to fill them.
- `center` and `scale`: the mean and standard deviation of the imputed
  vector, exactly what [`scale()`](https://rdrr.io/r/base/scale.html)
  would subtract and divide by.

A coefficient estimated per 1 SD converts back to original units with
the scale:

``` r

beta_per_sd <- 0.30            # e.g. a log-IRR from a fitted model
beta_per_sd / attr(z, "scale") # per one unit of the original covariate
#> [1] 0.932099
```

The original value of any non-imputed row is recovered with
`z * attr(z, "scale") + attr(z, "center")`:

``` r

all.equal(as.numeric(z * attr(z, "scale") + attr(z, "center"))[-c(3, 8)],
          svi[-c(3, 8)])
#> [1] TRUE
```

Character input (as from `read.csv(colClasses = "character")`) is
accepted and blank strings count as missing:

``` r

attr(mysterycall_impute_standardize(c("10", "", "30", " 20 ")), "n_imputed")
#> [1] 1
```

## Pitfalls

- **Text that is not a number is an error**, not a missing value.
  Imputing `"12a"` would hide a parsing problem:

  ``` r

  try(mysterycall_impute_standardize(c("10", "12a", "30")))
  #> Error : 1 value(s) are not numbers: 12a.
  ```

- **A constant covariate cannot be standardised.** Fewer than two
  distinct observed values gives a zero or undefined standard deviation,
  and the function stops rather than returning `NaN`.

- **Imputation shrinks the spread.** Imputed rows sit at the median, so
  the standard deviation is a little smaller than among observed values.
  With many missing values, consider a missingness indicator or multiple
  imputation instead.
