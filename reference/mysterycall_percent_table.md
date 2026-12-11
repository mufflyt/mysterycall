# Counts and percentages whose denominator is checked

Two table errors recur in mystery-caller reports: a reason table where a
call can carry several reasons, so the percentages sum past 100% without
saying so; and a stated n ("of 412 calls") that is not the denominator
the percentages were computed on. This builder computes every percentage
from one denominator, refuses a stated `denominator` that disagrees with
it, and refuses a multi-response table unless it is labelled as one.

## Usage

``` r
mysterycall_percent_table(
  data,
  cols,
  denominator = NULL,
  multi_response = FALSE,
  digits = 1L
)
```

## Arguments

- data:

  A data frame.

- cols:

  One categorical column (single response: one row, one value), or
  several logical / 0-1 indicator columns, one per category (for example
  one column per exclusion reason).

- denominator:

  Optional integer: the n the report states. It must equal the number of
  rows the percentages use (rows with no missing value in `cols`).

- multi_response:

  Logical. Required to be `TRUE` when any row has more than one
  indicator set; the result is then labelled multi-response.

- digits:

  Decimal places for `label`. Default `1`.

## Value

A data frame with `category`, `n`, `denominator`, `percent` and `label`
(for example `"59/324 (18.2%)"`). Attribute `multi_response` is `TRUE`
or `FALSE`; a multi-response table also has a `note` column saying that
percentages can sum to more than 100%.

## Examples

``` r
d <- data.frame(no_medicaid = c(TRUE, TRUE, FALSE), full = c(TRUE, FALSE, FALSE))
mysterycall_percent_table(d, c("no_medicaid", "full"), multi_response = TRUE)
#>      category n denominator  percent       label
#> 1 no_medicaid 2           3 66.66667 2/3 (66.7%)
#> 2        full 1           3 33.33333 1/3 (33.3%)
#>                                                                 note
#> 1 Multiple responses per row; percentages can sum to more than 100%.
#> 2 Multiple responses per row; percentages can sum to more than 100%.
```
