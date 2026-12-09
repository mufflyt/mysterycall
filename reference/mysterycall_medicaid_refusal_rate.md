# Medicaid refusal rate, on one or two denominators

The refusal rate among Medicaid calls with a determinate answer. When
`reached` is given, also the rate among Medicaid calls that reached a
live person, a denominator the commercial arm shares; reviewers may ask
for both.

## Usage

``` r
mysterycall_medicaid_refusal_rate(
  status,
  insurance,
  reached = NULL,
  medicaid_label = "Medicaid",
  codes = mysterycall_medicaid_codes()
)
```

## Arguments

- status:

  Vector of Medicaid acceptance codes, one per call.

- insurance:

  Vector of insurance arms, one per call.

- reached:

  Optional logical vector, `TRUE` where the call reached a live person.
  A refusal outside it is an error.

- medicaid_label:

  Character. The value of `insurance` that marks a Medicaid call.

- codes:

  Named codebook from
  [`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md).

## Value

A list with `numerator`, `denominator` and `pct` (determinate answers),
plus `reached_denominator` and `reached_pct` when `reached` is supplied.

## See also

Other medicaid refusal:
[`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md),
[`mysterycall_medicaid_conflicts()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_conflicts.md),
[`mysterycall_medicaid_definite()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_definite.md),
[`mysterycall_medicaid_refused()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refused.md),
[`mysterycall_validate_medicaid_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_medicaid_status.md)

## Examples

``` r
st <- c("2", "1", "1", "4", "3")
ins <- c("Medicaid", "Medicaid", "Medicaid", "Medicaid", "BCBS")
mysterycall_medicaid_refusal_rate(st, ins, reached = c(TRUE, TRUE, TRUE, TRUE, TRUE))
#> $numerator
#> [1] 1
#> 
#> $denominator
#> [1] 3
#> 
#> $pct
#> [1] 33.33333
#> 
#> $reached_denominator
#> [1] 4
#> 
#> $reached_pct
#> [1] 25
#> 
```
