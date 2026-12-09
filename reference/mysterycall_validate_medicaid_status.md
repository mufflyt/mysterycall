# Validate Medicaid acceptance codes

Fails closed on any code the codebook does not list, because an unknown
code means the instrument changed. With `require_refusal = TRUE` it also
fails when no refusal code appears at all: on a whole export that means
either no office refused (a finding) or the coding moved. On a subset
(one practice, one scenario) "nobody refused" is ordinary, so pass
`FALSE` there.

## Usage

``` r
mysterycall_validate_medicaid_status(
  status,
  codes = mysterycall_medicaid_codes(),
  require_refusal = TRUE
)
```

## Arguments

- status:

  Vector of Medicaid acceptance codes, one per call.

- codes:

  Named codebook from
  [`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md).

- require_refusal:

  Logical. Require at least one refusal code.

## Value

Invisibly, a table of the codes seen (including `NA`).

## See also

Other medicaid refusal:
[`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md),
[`mysterycall_medicaid_conflicts()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_conflicts.md),
[`mysterycall_medicaid_definite()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_definite.md),
[`mysterycall_medicaid_refusal_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refusal_rate.md),
[`mysterycall_medicaid_refused()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refused.md)

## Examples

``` r
mysterycall_validate_medicaid_status(c("1", "2", "3", NA))
try(mysterycall_validate_medicaid_status(c("1", "9")))
#> Error : Medicaid status has unrecognised code(s): '9'. Update the codebook deliberately and re-check the refusal denominator before trusting any estimate.
```
