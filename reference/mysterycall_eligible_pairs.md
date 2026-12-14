# Identify the pairs in which every member is eligible, before any row is removed

In a matched-pair study whose analytic population is "pairs in which
both members are eligible", eligibility is a property of the PAIR and
must be decided on the complete data. Decided after excluded calls have
been removed, a pair whose ineligible member has no surviving row looks
fully eligible and is let in. This function returns the eligible pairs
and, by requiring the number of rows every pair should contribute,
refuses data from which rows have already been removed.

## Usage

``` r
mysterycall_eligible_pairs(
  data,
  pair_col,
  eligible_col,
  rows_per_pair,
  expected_pairs = NULL
)
```

## Arguments

- data:

  A data frame with one row per call (or per member).

- pair_col:

  Character. Column identifying the matched pair.

- eligible_col:

  Character. Logical column (or `"TRUE"`/`"FALSE"` text); a pair is
  eligible only if it is `TRUE` on every one of its rows.

- rows_per_pair:

  Integer. Rows every pair contributes to the complete data (for example
  4: two members, two calls each). Required: it is what detects that
  rows were removed before this was called.

- expected_pairs:

  Optional integer. The number of eligible pairs the analysis plan
  declares; a different count is an error.

## Value

A vector of the eligible pair identifiers, in order of first appearance,
with attributes `n_pairs` (all pairs) and `n_eligible`. Restrict with
`data[data[[pair_col]] %in% pairs, ]` at any later stage.

## Details

In the study this was written for, restricting after the exclusion step
admitted 181 pairs where the analysis plan declared 156.

## See also

[`mysterycall_gate_sap()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md),
[`mysterycall_check_design()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_design.md)

Other quality control:
[`mysterycall_check_seeds()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_seeds.md),
[`mysterycall_clean_medicaid_col()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_medicaid_col.md),
[`mysterycall_dedup_by_insurance()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_dedup_by_insurance.md),
[`mysterycall_flag_excluded_with_appointments()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_excluded_with_appointments.md),
[`mysterycall_flag_exclusion_discrepancy()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_exclusion_discrepancy.md),
[`mysterycall_flag_included_na_appointments()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_included_na_appointments.md),
[`mysterycall_flag_repeat_physicians()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_repeat_physicians.md),
[`mysterycall_guard_contaminated_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_guard_contaminated_wait.md),
[`mysterycall_protocol_deviations()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_protocol_deviations.md)

## Examples

``` r
d <- data.frame(pair = rep(1:3, each = 4),
                eligible = c(rep(TRUE, 4), TRUE, TRUE, FALSE, FALSE, rep(TRUE, 4)))
keep <- mysterycall_eligible_pairs(d, "pair", "eligible", rows_per_pair = 4)
keep
#> [1] 1 3
#> attr(,"n_pairs")
#> [1] 3
#> attr(,"n_eligible")
#> [1] 2
# After removing the ineligible member's rows, pair 2 would look eligible:
try(mysterycall_eligible_pairs(d[-(7:8), ], "pair", "eligible", rows_per_pair = 4))
#> Error : 1 pair(s) do not have 4 rows (for example 2 has 2). Decide pair eligibility on the complete data, BEFORE any call is excluded.
```
