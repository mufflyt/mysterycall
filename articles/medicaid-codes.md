# Classify Medicaid Refusal from Codes, Not Labels

## The problem: a reworded label

In a real study the refusal flag was built as
`answer == "Does not accept Medicaid"`, matching the REDCap display
label. Midway through data collection the choice was reworded to “Does
not accept Medicaid insurance”. The code still ran, no error appeared,
and every refusal after the change was counted as a non-refusal. The
refusal rate fell, and the drop looked like a finding.

REDCap stores a stable code for each choice (1, 2, 3, 4) and a label
that anyone with design rights can edit. Classify from the code.

## The codebook

``` r

mysterycall_medicaid_codes()
#>          accepted           refused not_medicaid_call      undetermined 
#>               "1"               "2"               "3"               "4"
```

The defaults match the standard mystery-caller instrument:

| Code | Meaning                                 |
|------|-----------------------------------------|
| 1    | accepts Medicaid                        |
| 2    | does not accept Medicaid (refusal)      |
| 3    | not applicable, the call was commercial |
| 4    | no answer obtained                      |

If your instrument numbers the choices differently, say so once:

``` r

my_codes <- mysterycall_medicaid_codes(accepted = "A", refused = "R",
                                       not_medicaid_call = "N", undetermined = "U")
my_codes
#>          accepted           refused not_medicaid_call      undetermined 
#>               "A"               "R"               "N"               "U"
```

Every other Medicaid helper takes `codes =`, so the codebook is defined
in one place and passed everywhere.

## Label versus code, side by side

``` r

export <- data.frame(
  code  = c("2", "2", "1", "2", "4"),
  label = c("Does not accept Medicaid", "Does not accept Medicaid",
            "Accepts Medicaid", "Does not accept Medicaid insurance",
            "No answer"),
  insurance = "Medicaid"
)
export$by_label <- as.integer(export$label == "Does not accept Medicaid")
export$by_code  <- mysterycall_medicaid_refused(export$code, export$insurance)
export
#>   code                              label insurance by_label by_code
#> 1    2           Does not accept Medicaid  Medicaid        1       1
#> 2    2           Does not accept Medicaid  Medicaid        1       1
#> 3    1                   Accepts Medicaid  Medicaid        0       0
#> 4    2 Does not accept Medicaid insurance  Medicaid        0       1
#> 5    4                          No answer  Medicaid        0      NA
```

The fourth call is a refusal. The label rule misses it; the code rule
does not. The fifth call, with no answer, is `NA` under the code rule
rather than 0.

## How to read the output

[`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md)
returns a named character vector with elements `accepted`, `refused`,
`not_medicaid_call` and `undetermined`. Codes are compared as trimmed
character strings, so numeric `2` and `"2"` and `" 2 "` all match.

## Pitfalls

- Codes must be unique and non-missing; the codebook refuses duplicates.
- Export the raw codes from REDCap (“raw” data, not “labels”). If you
  only have labels, rebuild codes deliberately and check them against
  the data dictionary.
- A code outside the codebook means the instrument changed. Run
  [`mysterycall_validate_medicaid_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_medicaid_status.md)
  on every export, which fails on unknown codes instead of guessing.
