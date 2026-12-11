# Medicaid acceptance codebook

The stable REDCap codes for the Medicaid acceptance question.
Classifying from these codes, rather than from the display label, means
rewording a choice in REDCap cannot silently turn refusals into
non-refusals.

## Usage

``` r
mysterycall_medicaid_codes(
  accepted = "1",
  refused = "2",
  not_medicaid_call = "3",
  undetermined = "4"
)
```

## Arguments

- accepted, refused, not_medicaid_call, undetermined:

  Character. The code for each answer. Defaults match the standard
  mystery-caller instrument: 1 = accepts Medicaid, 2 = does not accept
  Medicaid, 3 = not applicable because the call was commercial, 4 = no
  answer. Each must be a single, non-missing, non-empty value; a number
  is accepted and stored as text.

## Value

A named character vector with elements `accepted`, `refused`,
`not_medicaid_call` and `undetermined`.

## See also

Other medicaid refusal:
[`mysterycall_medicaid_conflicts()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_conflicts.md),
[`mysterycall_medicaid_definite()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_definite.md),
[`mysterycall_medicaid_refusal_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refusal_rate.md),
[`mysterycall_medicaid_refused()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refused.md),
[`mysterycall_validate_medicaid_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_medicaid_status.md)

## Examples

``` r
mysterycall_medicaid_codes()
#>          accepted           refused not_medicaid_call      undetermined 
#>               "1"               "2"               "3"               "4" 
```
