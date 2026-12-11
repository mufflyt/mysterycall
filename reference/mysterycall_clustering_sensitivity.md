# Does an interaction survive clustering of units within practices?

When several physicians share a practice (and so a scheduler), the
primary physician random intercept may understate dependence. This
refits the full and reduced fixed-effect models under four random-effect
structures and reports the likelihood-ratio test of the full model in
each:

## Usage

``` r
mysterycall_clustering_sensitivity(
  data,
  full,
  reduced,
  unit_col,
  cluster_col,
  family = NULL
)
```

## Arguments

- data:

  A data frame, one row per call.

- full, reduced:

  Two-sided fixed-effect formulas without random terms, for example
  `bd ~ insurance * scenario` and `bd ~ insurance + scenario`.

- unit_col, cluster_col:

  Character. Unit and cluster identifier columns.

- family:

  A glmmTMB family. Default
  [`glmmTMB::nbinom2()`](https://rdrr.io/pkg/glmmTMB/man/nbinom2.html).

## Value

A data frame, one row per structure: `model`, `n`, `n_units`,
`n_clusters`, `lrt_p`, `aic_full`. `attr(, "sharing")` gives the number
of clusters, the number holding more than one unit, and the calls in
them; `attr(, "models")` holds the fitted full models.

## Details

- `primary`: `(1 | unit)`.

- `nested`: `(1 | cluster/unit)`, the correct check; it keeps both
  levels.

- `cluster_only`: `(1 | cluster)`. It replaces rather than nests the
  unit term, so it discards unit identity and usually fits worse. It is
  reported so that a worse-fitting model is not mistaken for a stricter
  one.

- `one_unit_per_cluster`: `(1 | unit)` on all calls of one unit per
  cluster (the unit with the most calls; ties broken by identifier).

## Examples

``` r
set.seed(1)
d <- data.frame(npi = rep(1:40, each = 4),
                practice = rep(rep(1:25, length.out = 40), each = 4),
                ins = rep(c("A", "B"), 80), sc = rep(c("x", "x", "y", "y"), 40))
d$bd <- stats::rnbinom(160, mu = 30, size = 3)
mysterycall_clustering_sensitivity(d, bd ~ ins * sc, bd ~ ins + sc, "npi", "practice")
#>                  model   n n_units n_clusters     lrt_p  aic_full
#> 1              primary 160      40         25 0.1582071 1340.7483
#> 2               nested 160      40         25 0.1582071 1342.7483
#> 3         cluster_only 160      40         25 0.1571278 1340.8912
#> 4 one_unit_per_cluster 100      25         25 0.2462284  855.2774
```
