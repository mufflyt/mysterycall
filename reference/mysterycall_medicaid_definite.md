# Calls with a determinate Medicaid answer

`mysterycall_medicaid_definite()` flags calls answered "accepts" or
"does not accept": the refusal denominator.
`mysterycall_medicaid_disparity_scope()` adds calls coded "not a
Medicaid call", the rows a disparity comparison uses.

## Usage

``` r
mysterycall_medicaid_definite(status, codes = mysterycall_medicaid_codes())

mysterycall_medicaid_disparity_scope(
  status,
  codes = mysterycall_medicaid_codes()
)
```

## Arguments

- status:

  Vector of Medicaid acceptance codes, one per call.

- codes:

  Named codebook from
  [`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md).

## Value

Logical vector, never `NA`.

## See also

Other medicaid refusal:
[`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md),
[`mysterycall_medicaid_conflicts()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_conflicts.md),
[`mysterycall_medicaid_refusal_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refusal_rate.md),
[`mysterycall_medicaid_refused()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refused.md),
[`mysterycall_validate_medicaid_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_medicaid_status.md)

## Examples

``` r
mysterycall_medicaid_definite(c("1", "2", "3", "4", NA))
#> [1]  TRUE  TRUE FALSE FALSE FALSE
mysterycall_medicaid_disparity_scope(c("1", "2", "3", "4", NA))
#> [1]  TRUE  TRUE  TRUE FALSE FALSE
```
