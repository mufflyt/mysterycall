# Validating Medicaid Acceptance Codes Before Counting Refusals

## The problem: a silent change in the instrument

The refusal rate in a mystery-caller study was computed from a REDCap
field whose choices were edited during data collection. A new choice was
added and an old one renumbered. The analysis script matched on the
codes it knew and quietly ignored the rest, so the refusal denominator
shrank and nobody noticed until a reviewer asked why the counts did not
match the flow diagram.

Validation belongs before any counting, and it should stop the script
rather than warn.

## A clean export

``` r

status <- c("1", "2", "2", "3", "4", NA, "1")
mysterycall_validate_medicaid_status(status)
```

Nothing is printed; the function returns, invisibly, a table of the
codes it saw. Print it to log the distribution:

``` r

print(mysterycall_validate_medicaid_status(status))
#> s
#>    1    2    3    4 <NA> 
#>    2    2    1    1    1
```

Blank strings and surrounding whitespace are treated as missing and
trimmed, so `" 2"` is a refusal and `""` is `NA`.

## An unknown code

``` r

cat(tryCatch(mysterycall_validate_medicaid_status(c("1", "2", "5")),
             error = function(e) conditionMessage(e)))
#> Medicaid status has unrecognised code(s): '5'. Update the codebook deliberately and re-check the refusal denominator before trusting any estimate.
```

The error names the code. Update the codebook with
[`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md)
only after checking the REDCap data dictionary.

## No refusals at all

On a whole export, an absence of refusals is either a finding or a sign
that the refusal code moved, and either way a person should look:

``` r

cat(tryCatch(mysterycall_validate_medicaid_status(c("1", "1", "3", "4")),
             error = function(e) conditionMessage(e)))
#> Medicaid status contains no refusal code '2'. Either no office refused Medicaid, which would be a finding, or the coding moved.
```

On a subset, such as one practice or one scenario, nobody refusing is
ordinary. Turn the check off there:

``` r

one_practice <- c("1", "1", "3")
print(mysterycall_validate_medicaid_status(one_practice, require_refusal = FALSE))
#> s
#> 1 3 
#> 2 1
```

## How to read the output

- Silent return: every code is in the codebook (and, by default, at
  least one refusal is present). The invisible value is
  `table(status, useNA = "ifany")`.
- `unrecognised code(s)`: stop and reconcile the instrument.
- `contains no refusal code`: check whether that is real.

## Pitfalls

- Validate the raw export, not a recoded copy; recoding can hide the
  unknown values you are looking for.
- Use the same `codes =` you pass to the other Medicaid helpers.
- [`mysterycall_medicaid_refused()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refused.md)
  validates internally with `require_refusal = FALSE`; it still fails on
  unknown codes, but it does not replace the whole-export check
  described here.
