# Fill missing values downward within each unit only

[`tidyr::fill()`](https://tidyr.tidyverse.org/reference/fill.html) run
over a whole sheet copies the last value seen into the next row whatever
that row is, so a physician with a blank insurance cell inherits the
previous physician's arm. This fills only within a unit (for example one
physician's repeated rows), in the order the rows already have, and
refuses to fill the arm column at all: a missing arm is unknown, not
inherited.

## Usage

``` r
mysterycall_fill_within(
  data,
  cols,
  by,
  arm_col = NULL,
  direction = c("down", "up", "downup", "updown")
)
```

## Arguments

- data:

  A data frame.

- cols:

  Character vector of columns to fill.

- by:

  Character vector of unit columns. Rows with a missing unit are left
  untouched.

- arm_col:

  Optional character. The arm column; listing it in `cols` is an error.
  Columns in `by` cannot be filled either.

- direction:

  `"down"` (default), `"up"`, `"downup"` or `"updown"`.

## Value

`data` with `cols` filled within each unit.

## Examples

``` r
d <- data.frame(npi = c("1", "1", "2"), practice = c("A", NA, NA))
mysterycall_fill_within(d, "practice", by = "npi")   # row 3 stays NA
#>   npi practice
#> 1   1        A
#> 2   1        A
#> 3   2     <NA>
```
