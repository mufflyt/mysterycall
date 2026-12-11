# Scoring Medicaid Refusal: Unknown Is Not Accepted

## The problem: two quiet miscodings

A refusal indicator written as `ifelse(answer == "2", 1, 0)` makes two
mistakes at once. Calls where the question was never answered become 0,
“accepted”, which deflates the refusal rate. And commercial calls become
0 as well, which is right for a disparity model and wrong for a refusal
rate among Medicaid callers. In the revision that motivated this package
both happened in different scripts, and the two refusal rates in the
paper disagreed.

[`mysterycall_medicaid_refused()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refused.md)
scores from the codebook and asks you to say which question you are
answering.

## Refusal rate among Medicaid callers

``` r

status    <- c("2", "1", "4", NA, "1", "3", "1")
insurance <- c("Medicaid", "Medicaid", "Medicaid", "Medicaid", "BCBS", "BCBS", "Medicaid")
d <- data.frame(status, insurance,
                refused = mysterycall_medicaid_refused(status, insurance))
d
#>   status insurance refused
#> 1      2  Medicaid       1
#> 2      1  Medicaid       0
#> 3      4  Medicaid      NA
#> 4   <NA>  Medicaid      NA
#> 5      1      BCBS      NA
#> 6      3      BCBS      NA
#> 7      1  Medicaid       0
mean(d$refused, na.rm = TRUE)
#> [1] 0.3333333
```

Only Medicaid calls with a determinate answer (codes 1 and 2) score. The
undetermined call (4) and the missing one stay `NA`; the commercial
calls are `NA` because the question does not apply.

## Disparity comparison

For a model comparing arms, the commercial arm is the reference that by
construction faces no Medicaid refusal, so it scores 0:

``` r

d$refused_disparity <- mysterycall_medicaid_refused(status, insurance,
                                                    non_medicaid = "zero")
d
#>   status insurance refused refused_disparity
#> 1      2  Medicaid       1                 1
#> 2      1  Medicaid       0                 0
#> 3      4  Medicaid      NA                NA
#> 4   <NA>  Medicaid      NA                NA
#> 5      1      BCBS      NA                 0
#> 6      3      BCBS      NA                 0
#> 7      1  Medicaid       0                 0
```

The unanswered Medicaid calls are still `NA`. Only the non-Medicaid rows
change.

## Code 3 overrides the label

A call coded 3, “not a Medicaid call”, is treated as commercial even
when the insurance column says Medicaid. The disagreement itself is
worth reviewing; list such rows with
[`mysterycall_medicaid_conflicts()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_conflicts.md).

``` r

mysterycall_medicaid_refused(c("3", "2"), c("Medicaid", "Medicaid"))
#> [1] NA  1
mysterycall_medicaid_refused(c("3", "2"), c("Medicaid", "Medicaid"), non_medicaid = "zero")
#> [1] 0 1
```

## How to read the output

An integer vector the length of `status`: `1` refusal, `0` acceptance
(or, with `"zero"`, a non-Medicaid call), `NA` undefined. Use
`mean(x, na.rm = TRUE)` for a rate, or pass it to
[`mysterycall_medicaid_refusal_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refusal_rate.md)
which also returns the numerator and denominator.

## Pitfalls

- Unknown codes are an error, not `NA`. Fix the codebook first.
- `medicaid_label` must match the insurance column exactly (`"Medicaid"`
  by default). A typo makes every call non-Medicaid.
- A missing insurance value is treated as non-Medicaid. Under `"zero"`
  it scores 0; drop or resolve those rows before modelling.
- Do not impute the `NA` rows as acceptances. If you must bound the
  estimate, report a sensitivity analysis that scores them both ways.
