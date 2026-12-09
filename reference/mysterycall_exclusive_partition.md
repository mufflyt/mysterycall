# Assign each row to exactly one flow-diagram category, by precedence

Flow diagrams go wrong when a call that was both a refusal and a
referral is counted in both boxes. Give the flag columns in precedence
order; each row is assigned to the first category whose flag is `TRUE`,
rows with no flag go to `remainder`, and the counts are checked to sum
to the total with no row counted twice.

## Usage

``` r
mysterycall_exclusive_partition(
  data,
  categories,
  remainder = "included",
  sidecar = NULL
)
```

## Arguments

- data:

  A data frame, one row per unit (call, physician).

- categories:

  Character vector of logical column names in precedence order. Names,
  if given, are used as labels.

- remainder:

  Label for rows with no flag. Default `"included"`.

- sidecar:

  Optional path; when given, the counts are written there as CSV.

## Value

A list: `category` (one label per row, a factor in precedence order) and
`counts`, a data frame with `category`, `n` (exclusive), `n_flagged`
(rows with the flag, before precedence) and `n_reassigned` (flagged rows
counted under an earlier category).

## Examples

``` r
d <- data.frame(refused = c(TRUE, TRUE, FALSE, FALSE),
                referral = c(TRUE, FALSE, TRUE, FALSE))
mysterycall_exclusive_partition(d, c(Refusal = "refused", Referral = "referral"))$counts
#>   category n n_flagged n_reassigned
#> 1  Refusal 2         2            0
#> 2 Referral 1         2            1
#> 3 included 1        NA           NA
```
