# Rows where the Medicaid code contradicts the insurance arm

Lists calls labelled Medicaid but coded "not a Medicaid call", and calls
labelled commercial but carrying a Medicaid answer. These are surfaced
for review rather than resolved by whichever field a script happens to
test first.

## Usage

``` r
mysterycall_medicaid_conflicts(
  status,
  insurance,
  label = NULL,
  medicaid_label = "Medicaid",
  codes = mysterycall_medicaid_codes()
)
```

## Arguments

- status:

  Vector of Medicaid acceptance codes, one per call.

- insurance:

  Vector of insurance arms, one per call.

- label:

  Optional vector of display labels to carry into the output.

- medicaid_label:

  Character. The value of `insurance` that marks a Medicaid call.

- codes:

  Named codebook from
  [`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md).

## Value

A data frame with `row`, `code`, `insurance`, `label` and `reason`; zero
rows when nothing conflicts.

## See also

Other medicaid refusal:
[`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md),
[`mysterycall_medicaid_definite()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_definite.md),
[`mysterycall_medicaid_refusal_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refusal_rate.md),
[`mysterycall_medicaid_refused()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refused.md),
[`mysterycall_validate_medicaid_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_medicaid_status.md)

## Examples

``` r
mysterycall_medicaid_conflicts(c("3", "1", "1"), c("Medicaid", "BCBS", "Medicaid"))
#>   row code insurance label                                              reason
#> 1   1    3  Medicaid  <NA>     labelled Medicaid, coded as not a Medicaid call
#> 2   2    1      BCBS  <NA> labelled non-Medicaid, coded with a Medicaid answer
```
