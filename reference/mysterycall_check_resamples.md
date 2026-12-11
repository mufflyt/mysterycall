# Check that enough bootstrap or simulation replicates succeeded

Resampling loops usually skip replicates whose model fails to fit. A
percentile interval built from the survivors describes only the
resamples where the model happened to converge, so a low success rate
should be seen before the interval is reported. This refuses impossible
counts and warns (or, with `strict = TRUE`, errors) when the share of
successful replicates is below `min_fraction`.

## Usage

``` r
mysterycall_check_resamples(
  n_requested,
  n_success,
  min_fraction = 0.8,
  strict = FALSE
)
```

## Arguments

- n_requested:

  Number of replicates attempted: one whole number `>= 1`.

- n_success:

  Number that succeeded: one whole number between 0 and `n_requested`.

- min_fraction:

  Lowest acceptable success fraction, in `[0, 1]`. Default `0.8`.

- strict:

  If `TRUE`, a low success fraction is an error instead of a warning.
  Default `FALSE`.

## Value

Invisibly, the success fraction `n_success / n_requested`.

## See also

[`mysterycall_bootstrap_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_bootstrap_ci.md),
[`mysterycall_cluster_resample()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_cluster_resample.md).

## Examples

``` r
mysterycall_check_resamples(2000, 1985)
try(mysterycall_check_resamples(2000, 900, strict = TRUE))
#> Error : Only 900 of 2000 resamples succeeded (45.0%, below the 80.0% minimum); an interval from the survivors may not describe the full sampling distribution.
```
