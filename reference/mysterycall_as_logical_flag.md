# Convert a yes/no column to logical, keeping missing values missing

REDCap exports, spreadsheets and scraped registries spell the same
yes/no answer many ways: `"Yes"`, `"Y"`, `"TRUE"`, `"1"`, `1`, `TRUE`. A
common shortcut, `tolower(x) %in% c("yes", "true", "1")`, quietly turns
every missing or unreadable value into `FALSE`, so "not recorded" is
counted as "no" and the denominator of every rate built on the flag is
wrong. This converter keeps missing values `NA` and refuses values it
does not recognise.

## Usage

``` r
mysterycall_as_logical_flag(
  x,
  extra_true = character(0),
  extra_false = character(0)
)
```

## Arguments

- x:

  Vector to convert: logical, numeric, character, or factor (factors are
  read by their labels).

- extra_true, extra_false:

  Character vectors of additional tokens to accept as `TRUE` / `FALSE`
  (for example `extra_true = "accepted"`), matched ignoring case and
  surrounding whitespace.

## Value

Logical vector the same length as `x`.

## Details

Recognised tokens, ignoring case and surrounding whitespace:

- `TRUE`: `"1"`, `"true"`, `"t"`, `"yes"`, `"y"`, and numeric `1`.

- `FALSE`: `"0"`, `"false"`, `"f"`, `"no"`, `"n"`, and numeric `0`.

- `NA`: `NA`, `""`, `"na"`, `"n/a"`, `"unknown"`, `"missing"`, `"."`.

Logical input is returned unchanged.

## Unrecognised values

Any other value (`"maybe"`, `2`, `"yes please"`) is an error that names
the offending values. Mapping them to `FALSE` hides a coding problem as
a "no"; mapping them to `NA` hides it as missingness. Either silently
changes a rate. Add the token to `extra_true` / `extra_false` if it has
a real meaning, or recode it to `NA` first if it does not.

## Examples

``` r
mysterycall_as_logical_flag(c("Yes", "no", "", NA, "1", "unknown"))
#> [1]  TRUE FALSE    NA    NA  TRUE    NA
mysterycall_as_logical_flag(c(1, 0, NA))
#> [1]  TRUE FALSE    NA
mysterycall_as_logical_flag(c("accepted", "declined"),
                            extra_true = "accepted", extra_false = "declined")
#> [1]  TRUE FALSE
```
