# Decode the REDCap `transfers` dropdown into a transfer count

The mystery-caller REDCap instrument records call transfers as a
dropdown, not as a number: code `1` means "No transfers", `2` "One
transfer", `3` "Two transfers" and `4` "More than two transfers".
Reading the stored code as the count is off by one on every row, and
code `4` is not a count at all: a call transferred three times and one
transferred seven times both store `4`.

## Usage

``` r
mysterycall_decode_redcap_transfers(x)
```

## Arguments

- x:

  Vector of dropdown codes: integer, numeric, character, or factor.
  Character input may hold the codes (`"1"` to `"4"`) or the REDCap
  labels (`"No transfers"`, `"One transfer"`, `"Two transfers"`,
  `"More than two transfers"`, matched ignoring case and surrounding
  whitespace), as produced by a raw or a labelled export. Factors are
  read by their labels, never by their internal integer codes. `NA` and
  blank strings are missing.

## Value

A data frame with one row per element of `x`:

- `transfers`:

  Integer: `0`, `1`, `2`, or `3` (meaning 3 or more), `NA` where `x` is
  missing.

- `transfers_censored`:

  Logical: `TRUE` where the code was `4`, so the true count may exceed
  3; `FALSE` otherwise, including missing rows (a missing row is
  missing, not censored).

## Details

This decodes the code to a count (`code - 1`) and caps the top category
at `3`, with a censoring flag so an analysis can tell "exactly 3" (never
recorded by this field) from "3 or more" (code `4`). The count is
therefore a lower bound wherever `transfers_censored` is `TRUE`.

## Errors

Any non-missing value that is not one of the four codes or labels is an
error naming the offending values. A value of `0`, `5`, or `2.5` means
the column is not this dropdown (often it is already a count), and
decoding it anyway would silently shift every row.

## See also

[`mysterycall_clean_data()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_data.md),
which applies this decode to `transfers_col` by default.

## Examples

``` r
mysterycall_decode_redcap_transfers(c(1, 2, 3, 4, NA))
#>   transfers transfers_censored
#> 1         0              FALSE
#> 2         1              FALSE
#> 3         2              FALSE
#> 4         3               TRUE
#> 5        NA              FALSE

# A labelled export decodes to the same counts
mysterycall_decode_redcap_transfers(c("No transfers", "More than two transfers"))
#>   transfers transfers_censored
#> 1         0              FALSE
#> 2         3               TRUE
```
