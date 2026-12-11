# Draw one cluster bootstrap resample

Samples whole clusters with replacement and returns every row of each
drawn cluster, which is the bootstrap unit when calls are nested in
physicians or practices. As many clusters are drawn as the data contain,
so the number of rows varies between resamples. A cluster drawn twice
appears twice, and the added column `.boot_cluster` (an integer `1..K`
numbering the draws) gives each copy its own id, for use as the grouping
variable in a model refitted on the resample.

## Usage

``` r
mysterycall_cluster_resample(data, cluster, seed = NULL)
```

## Arguments

- data:

  A data frame.

- cluster:

  Name of the cluster id column. `NA` ids are refused: a row with no
  cluster cannot be resampled as part of one.

- seed:

  Optional integer seed. When supplied the draw is reproducible and the
  caller's random number stream is left exactly as it was; when `NULL`
  the draw uses, and advances, the caller's stream.

## Value

A data frame with the columns of `data` plus `.boot_cluster`, and row
names reset.

## See also

[`mysterycall_bootstrap_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_bootstrap_ci.md),
whose `cluster` argument uses this draw.

## Examples

``` r
d <- data.frame(npi = c("a", "a", "b", "c"), y = c(1, 0, 1, 1))
mysterycall_cluster_resample(d, "npi", seed = 1)
#>   npi y .boot_cluster
#> 1   a 1             1
#> 2   a 0             1
#> 3   c 1             2
#> 4   a 1             3
#> 5   a 0             3
```
