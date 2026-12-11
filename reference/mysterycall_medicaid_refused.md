# Medicaid refusal indicator from coded answers

Returns 1 for a refusal and 0 for acceptance among Medicaid calls with a
determinate answer. Calls with no recorded answer stay `NA`: "we never
found out" is not "they accepted".

## Usage

``` r
mysterycall_medicaid_refused(
  status,
  insurance,
  non_medicaid = c("na", "zero"),
  medicaid_label = "Medicaid",
  codes = mysterycall_medicaid_codes()
)
```

## Arguments

- status:

  Vector of Medicaid acceptance codes, one per call.

- insurance:

  Vector of insurance arms, one per call.

- non_medicaid:

  `"na"` or `"zero"`; see Details.

- medicaid_label:

  Character. The value of `insurance` that marks a Medicaid call.

- codes:

  Named codebook from
  [`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md).

## Value

Integer vector of 1, 0 or `NA`.

## Details

`non_medicaid` names the question being asked. For a refusal *rate*
among Medicaid callers a commercial call is undefined (`"na"`). In a
*disparity* comparison the commercial arm is the reference group that by
construction faces no Medicaid refusal, so it scores 0 (`"zero"`). A
call coded "not a Medicaid call" is treated as commercial whatever its
insurance label; use
[`mysterycall_medicaid_conflicts()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_conflicts.md)
to list those rows. A call with `NA` insurance stays `NA` under either
setting unless it is coded "not a Medicaid call": an unknown arm is not
evidence of a commercial call.

## See also

Other medicaid refusal:
[`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md),
[`mysterycall_medicaid_conflicts()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_conflicts.md),
[`mysterycall_medicaid_definite()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_definite.md),
[`mysterycall_medicaid_refusal_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refusal_rate.md),
[`mysterycall_validate_medicaid_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_medicaid_status.md)

## Examples

``` r
mysterycall_medicaid_refused(c("2", "1", "4", "3"),
                             c("Medicaid", "Medicaid", "Medicaid", "BCBS"))
#> [1]  1  0 NA NA
```
