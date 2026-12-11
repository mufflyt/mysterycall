# Decoding the REDCap Transfers Dropdown

## The problem

The mystery-caller REDCap instrument records how many times a call was
transferred as a dropdown:

| Stored code | Label                   |
|-------------|-------------------------|
| 1           | No transfers            |
| 2           | One transfer            |
| 3           | Two transfers           |
| 4           | More than two transfers |

The stored value is a code, not a count. Summing or averaging it
directly reports one extra transfer for every call, and code 4 is not a
number at all: a call transferred three times and a call transferred
seven times both store `4`.

``` r

raw <- c(1, 1, 2, 4, 3, 1, NA)
mean(raw, na.rm = TRUE)   # reads the codes as counts: wrong
#> [1] 2
```

## The function

[`mysterycall_decode_redcap_transfers()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_decode_redcap_transfers.md)
subtracts one from each code, caps the top category at 3, and adds a
flag that marks the rows where the true count could be higher.

``` r

dec <- mysterycall_decode_redcap_transfers(raw)
dec
#>   transfers transfers_censored
#> 1         0              FALSE
#> 2         0              FALSE
#> 3         1              FALSE
#> 4         3               TRUE
#> 5         2              FALSE
#> 6         0              FALSE
#> 7        NA              FALSE
mean(dec$transfers, na.rm = TRUE)
#> [1] 1
```

## Reading the output

- `transfers` is `0`, `1`, `2`, or `3`. A `3` always means “3 or more”,
  because the dropdown has no “exactly three” option.
- `transfers_censored` is `TRUE` only for code 4. Where it is `TRUE`,
  the count is a lower bound, so the mean above is a lower bound too.
  Report the share of censored calls next to any mean.
- A missing code stays `NA` and is not censored: a missing row is
  missing.

A labelled export decodes to the same counts, and factors are read by
their labels rather than their internal integer codes:

``` r

mysterycall_decode_redcap_transfers(
  factor(c("No transfers", "Two transfers", "More than two transfers"))
)
#>   transfers transfers_censored
#> 1         0              FALSE
#> 2         2              FALSE
#> 3         3               TRUE
```

## Inside the cleaning pipeline

[`mysterycall_clean_data()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_data.md)
applies the same decode to `transfers_col` by default
(`transfers_coding = "redcap"`) and adds a `<transfers_col>_censored`
column. If your column already holds a real count, pass
`transfers_coding = "count"` to keep it as it is.

``` r

calls <- data.frame(
  phone = c("303-555-0101", "303-555-0102", "303-555-0103"),
  transfers = c(1, 2, 4)
)
cleaned <- suppressMessages(
  mysterycall_clean_data(calls, age_col = NULL, transfers_col = "transfers")
)
cleaned[, c("transfers", "transfers_censored")]
#>   transfers transfers_censored
#> 1         0              FALSE
#> 2         1              FALSE
#> 3         3               TRUE
```

## Pitfalls

- **A column that is already a count.** Values such as `0`, `5`, or
  `2.5` cannot be dropdown codes, so the decode stops with an error
  instead of shifting every row:

  ``` r

  try(mysterycall_decode_redcap_transfers(c(0, 1, 2)))
  #> Error : transfers has 1 value(s) outside the documented 1-4 dropdown range: 0. If the column already holds a count, do not decode it.
  ```

  The dangerous case is a count column that happens to contain only 1
  to 4. The decode cannot tell that apart from codes, so check the data
  dictionary before decoding.

- **Treating 3 as exact.** Models that use `transfers` as a count should
  either treat the top category as censored or collapse to “any
  transfer”.
