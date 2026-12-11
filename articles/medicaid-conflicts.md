# Surfacing Calls Where the Medicaid Code and Insurance Arm Disagree

## The problem: two fields, two answers

Each call records the insurance arm the caller used and, separately, the
Medicaid acceptance answer. Usually they agree. Sometimes a caller on a
Medicaid script hears “we only take commercial” before the question is
asked and records code 3, or a commercial caller records a Medicaid
answer by mistake. One script filtered on the insurance column, another
on the code, and the refusal counts in the manuscript and the supplement
differed by exactly those rows.

The fix is not to pick a field silently. It is to list the rows and
decide.

## A runnable example

``` r

status    <- c("3", "1", "2", "1", "3", "2", NA)
insurance <- c("Medicaid", "BCBS", "Medicaid", "Medicaid", "BCBS", "BCBS", "Medicaid")
label     <- c("Not applicable", "Accepts Medicaid", "Does not accept Medicaid",
               "Accepts Medicaid", "Not applicable", "Does not accept Medicaid", NA)

mysterycall_medicaid_conflicts(status, insurance, label = label)
#>   row code insurance                    label
#> 1   1    3  Medicaid           Not applicable
#> 2   2    1      BCBS         Accepts Medicaid
#> 3   6    2      BCBS Does not accept Medicaid
#>                                                reason
#> 1     labelled Medicaid, coded as not a Medicaid call
#> 2 labelled non-Medicaid, coded with a Medicaid answer
#> 3 labelled non-Medicaid, coded with a Medicaid answer
```

Three rows conflict: row 1 is a Medicaid call coded as not a Medicaid
call, and rows 2 and 6 are commercial calls carrying a Medicaid answer.
Rows that agree, and rows with no code, are not listed.

## When nothing conflicts

``` r

res <- mysterycall_medicaid_conflicts(c("1", "2", "3"), c("Medicaid", "Medicaid", "BCBS"))
nrow(res)
#> [1] 0
```

A zero-row data frame with the same columns, so it can be written to a
review log or tested with `stopifnot(nrow(res) == 0)`.

## How to read the output

- `row`: position in the input vectors.
- `code`: the trimmed status code.
- `insurance`: the arm label.
- `label`: the display label, if you passed one (useful for the
  reviewer).
- `reason`: which way the disagreement runs.

## What the other helpers do with these rows

[`mysterycall_medicaid_refused()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refused.md)
treats a code 3 as commercial whatever the label, and scores a
commercial row as non-Medicaid whatever its code:

``` r

mysterycall_medicaid_refused(status, insurance, non_medicaid = "zero")
#> [1]  0  0  1  0  0  0 NA
```

That is a defensible default, not a review. Report how many conflicts
there were and how they were resolved.

## Pitfalls

- `medicaid_label` must match the insurance column exactly.
- Insurance `NA` is treated as non-Medicaid, so an `NA` arm with a code
  1 or 2 is listed as a conflict. That is intended: an unlabelled call
  should not carry a Medicaid answer.
- Run this on the full export before any filtering; after filtering on
  one field the conflicts are already gone from view.
