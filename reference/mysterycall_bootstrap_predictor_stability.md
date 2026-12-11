# Bootstrap Predictor-Retention Stability Analysis

Draws bootstrap resamples from the data, fits a model, and calculates
the percentage of times each predictor is retained as statistically
significant to assess model stability.

## Usage

``` r
mysterycall_bootstrap_predictor_stability(
  data,
  outcome,
  predictors,
  n_boot = 100,
  p_threshold = 0.05,
  family = "binomial",
  cluster = NULL,
  seed = NULL
)
```

## Arguments

- data:

  A data frame containing the call outcomes.

- outcome:

  Character. Column name of the dependent variable.

- predictors:

  Character vector of predictor candidates.

- n_boot:

  Integer. Number of bootstrap replicates. Default is 100.

- p_threshold:

  Numeric. Alpha level to define significance/retention (default is
  0.05).

- family:

  Character. Model family: `"binomial"` (default) or `"poisson"`.

- cluster:

  Character or `NULL`. Optional cluster column (e.g. practice or
  physician ID). When given, whole clusters are resampled with
  replacement instead of individual rows, so within-cluster correlation
  is preserved.

- seed:

  Integer or `NULL`. When given, the resampling is reproducible and the
  caller's random-number state is left untouched.

## Value

A data frame with `Predictor`, `Retention_Count`, `Retention_Frequency`
(percent of successful fits) and `N_Success`.

## Details

A predictor is "retained" in a replicate when its smallest coefficient
p-value is below `p_threshold`. Coefficients are matched to predictors
through the model's term mapping, so a factor's level coefficients count
for that factor only (`"age"` never matches `"age_cat"`). Replicates
whose fit fails are dropped, and retention is a percentage of the
successful fits (`N_Success`), not of `n_boot`.
