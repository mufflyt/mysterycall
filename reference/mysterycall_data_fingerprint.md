# SHA-256 fingerprint of an analysis dataset

Hashes the analysis columns of a data frame so a reported result can be
tied to the exact data it came from. The fingerprint changes when any
value, the column order, the row order, a column name or a column's type
changes (integer vs double, factor vs character, Date vs number, and the
levels of a factor). It ignores what does not change the data: row
names, the data-frame class (`tibble` and `data.frame` agree), and
attributes other than class and factor levels (for example a `POSIXct`
time zone, labels from haven). It is stable across sessions and
platforms because it hashes a version-2 serialization with the R version
header skipped.

## Usage

``` r
mysterycall_data_fingerprint(data, cols = NULL)
```

## Arguments

- data:

  A data frame.

- cols:

  Optional character vector of columns to hash, in the order given (the
  order matters). `NULL` hashes every column.

## Value

A 64-character lowercase hex string.

## See also

[`mysterycall_stamp()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_stamp.md),
which records the fingerprint when given `data`.

## Examples

``` r
mysterycall_data_fingerprint(mtcars)
#> [1] "40acfcaf14f9dd9ac2a6664a1aff7226758ca64529b4b544ebd4bf47c1040a43"
mysterycall_data_fingerprint(mtcars, cols = c("mpg", "cyl"))
#> [1] "17332156cd1ce88ea22716618376bea06bc5af70ea70ea3b1f986d7996212c37"
```
