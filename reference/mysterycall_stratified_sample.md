# Draw a balanced stratified sample from a data frame

Samples exactly `n_per_group` rows from each stratum, where a stratum is
a level of `group_col` or, when several columns are given, a combination
of their levels that occurs in the data. Rows are drawn uniformly at
random within each stratum: no row is preferred for having more
non-missing values.

## Usage

``` r
mysterycall_stratified_sample(
  data,
  group_col,
  n_per_group,
  seed = NULL,
  dedup_col = NULL
)
```

## Arguments

- data:

  A data frame.

- group_col:

  Character vector naming one or more stratification columns.

- n_per_group:

  Integer. Target sample size per stratum.

- seed:

  Optional integer random seed for reproducibility. The caller's random
  number stream is restored afterwards.

- dedup_col:

  Optional column name; keep one random row per value before sampling.

## Value

A data frame with rows in original row-number order, with attribute
`"shortfall"`.

## Details

**Shortfall.** A stratum with fewer than `n_per_group` rows is returned
in full and is not topped up from other strata, so each stratum's share
is never inflated by a neighbour's rows. The strata that fell short are
listed in the `"shortfall"` attribute (a data frame of the strata
columns plus `available` and `requested`; zero rows when none fell
short).

**Deduplication.** With `dedup_col` (for example an NPI or cluster id),
one row per id is kept before sampling, chosen at random, so an id
cannot be drawn twice or count twice towards a stratum. Rows whose
`dedup_col` is `NA` are each treated as distinct.

Rows with `NA` in any stratum column belong to no stratum and are
dropped, with a warning.

## See also

Other data management:
[`mysterycall_check_duplicates()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_duplicates.md),
[`mysterycall_check_generalist_presence()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_generalist_presence.md),
[`mysterycall_extract_zip5()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_extract_zip5.md),
[`mysterycall_luhn_check()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_luhn_check.md),
[`mysterycall_merge_with_prefix()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_merge_with_prefix.md),
[`mysterycall_prepare_table1_vars()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_prepare_table1_vars.md),
[`mysterycall_rename_columns()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_rename_columns.md)

## Examples

``` r
df <- data.frame(
  specialty = rep(c("Otolaryngology", "Urology", "Dermatology"), c(100, 80, 60)),
  x         = rnorm(240)
)
out <- mysterycall_stratified_sample(df, group_col = "specialty",
                                     n_per_group = 30L, seed = 42L)
table(out$specialty)
#> 
#>    Dermatology Otolaryngology        Urology 
#>             30             30             30 

df$region <- rep(c("West", "East"), 120)
df$npi    <- rep(1:200, length.out = 240)
out2 <- mysterycall_stratified_sample(df, c("specialty", "region"), 40L,
                                      seed = 1L, dedup_col = "npi")
attr(out2, "shortfall")
#>     specialty region available requested
#> 1 Dermatology   East        20        40
#> 2 Dermatology   West        20        40
```
