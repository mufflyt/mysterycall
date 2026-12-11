# Which Calls Belong in the Refusal Denominator

## The problem: a denominator nobody wrote down

“18% of offices refused Medicaid” needs a denominator, and in the
revision behind this package there were three candidates in circulation:
all Medicaid calls, Medicaid calls that reached a person, and Medicaid
calls with a yes or no answer. Different scripts used different ones,
and the percentages in the abstract and the results did not match.

These two helpers name the two subsets that recur, so a filter is a
function call instead of a hand-written condition that drifts between
scripts.

## The two subsets

``` r

status <- c("1", "2", "3", "4", NA, " 2 ", "")
data.frame(
  status,
  definite         = mysterycall_medicaid_definite(status),
  disparity_scope  = mysterycall_medicaid_disparity_scope(status)
)
#>   status definite disparity_scope
#> 1      1     TRUE            TRUE
#> 2      2     TRUE            TRUE
#> 3      3    FALSE            TRUE
#> 4      4    FALSE           FALSE
#> 5   <NA>    FALSE           FALSE
#> 6     2      TRUE            TRUE
#> 7           FALSE           FALSE
```

- [`mysterycall_medicaid_definite()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_definite.md):
  codes 1 (accepts) and 2 (refuses). The denominator for a refusal rate.
- [`mysterycall_medicaid_disparity_scope()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_definite.md):
  those plus code 3 (not a Medicaid call). The rows a Medicaid versus
  commercial comparison uses, with the commercial rows as the
  zero-refusal reference.

Code 4 (no answer), `NA` and blank strings are in neither. Surrounding
whitespace is trimmed.

## In use

``` r

set.seed(7)
calls <- data.frame(
  insurance = rep(c("Medicaid", "BCBS"), each = 60),
  status = c(sample(c("1", "2", "4"), 60, TRUE, prob = c(0.7, 0.2, 0.1)),
             sample(c("3", "4"), 60, TRUE, prob = c(0.95, 0.05)))
)
den <- calls[mysterycall_medicaid_definite(calls$status), ]
c(refusals = sum(den$status == "2"), denominator = nrow(den),
  pct = round(100 * mean(den$status == "2"), 1))
#>    refusals denominator         pct 
#>        12.0        51.0        23.5

scope <- calls[mysterycall_medicaid_disparity_scope(calls$status), ]
table(scope$insurance, scope$status)
#>           
#>             1  2  3
#>   BCBS      0  0 59
#>   Medicaid 39 12  0
```

## How to read the output

Both return a logical vector the length of `status`, never `NA`, so they
are safe to use directly as a row filter or inside
[`sum()`](https://rdrr.io/r/base/sum.html).

## Pitfalls

- These look only at the code, not at the insurance arm. A
  Medicaid-labelled call coded 3 is in the disparity scope but not in
  the refusal denominator; list such rows with
  [`mysterycall_medicaid_conflicts()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_conflicts.md).
- They do not validate codes. Run
  [`mysterycall_validate_medicaid_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_medicaid_status.md)
  first, because an unknown code here is simply `FALSE`.
- For the rate itself, with the denominator reported alongside, use
  [`mysterycall_medicaid_refusal_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refusal_rate.md).
