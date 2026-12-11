# Leave-one-cluster-out and cluster-bootstrap sensitivity of one model term

When units share a platform (one organization, one call center) a single
large cluster can drive an estimate. This refits the model once per
cluster with that cluster dropped and reports how far the term's
estimate and Wald 95% CI move, flagging clusters whose removal changes
the sign of the estimate or whether the CI excludes zero. With `B > 0`
it also resamples whole clusters with replacement and reports a
percentile CI.

## Usage

``` r
mysterycall_platform_sensitivity(
  fit_fun,
  data,
  cluster_col,
  term,
  B = 0,
  seed = NULL
)
```

## Arguments

- fit_fun:

  A function taking a data frame and returning a fitted model (`glm`,
  `lme4` `merMod`, `glmmTMB`, or anything whose `summary()$coefficients`
  is a matrix with estimate and SE in its first two columns). A failed
  refit gives `NA` rather than an error.

- data:

  A data frame.

- cluster_col:

  Character. Cluster (platform) column.

- term:

  Character. Fixed-effect term name, as in
  [`coef()`](https://rdrr.io/r/stats/coef.html).

- B:

  Integer. Cluster bootstrap replicates (0 skips it).

- seed:

  Optional integer. Seeds the bootstrap locally; the caller's RNG state
  is left unchanged.

## Value

A data frame, one row for the full fit (`dropped = NA`) then one per
cluster: `dropped`, `n`, `estimate`, `se`, `conf_low`, `conf_high`,
`delta`, `sign_change`, `significance_change`. `attr(, "bootstrap")`
holds `B`, `n_ok`, `conf_low`, `conf_high` when `B > 0`.

## Examples

``` r
set.seed(1)
d <- data.frame(platform = rep(c("A", "B", "C", "D"), c(40, 15, 15, 10)),
                x = rbinom(80, 1, 0.5))
d$y <- rbinom(80, 1, plogis(-0.5 + 0.8 * d$x))
mysterycall_platform_sensitivity(function(dd) glm(y ~ x, binomial, dd), d, "platform", "x")
#>   dropped  n  estimate        se    conf_low conf_high       delta sign_change
#> 1    <NA> 80 1.3662076 0.4798130  0.42579146  2.306624  0.00000000       FALSE
#> 2       A 40 2.6026897 0.8739550  0.88976936  4.315610  1.23648207       FALSE
#> 3       B 65 1.3291359 0.5341526  0.28221609  2.376056 -0.03707166       FALSE
#> 4       C 65 1.3397743 0.5243011  0.31216298  2.367386 -0.02643326       FALSE
#> 5       D 70 0.9387636 0.4989635 -0.03918683  1.916714 -0.42744401       FALSE
#>   significance_change
#> 1               FALSE
#> 2               FALSE
#> 3               FALSE
#> 4               FALSE
#> 5                TRUE
```
