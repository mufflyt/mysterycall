# Map raw exclusion codes to categories through an explicit crosswalk

Translates the free-form exclusion codes recorded by callers or data
managers into the categories reported in a flow diagram. Every code must
be mapped: a missing (`NA`) code or a code absent from the crosswalk is
an error that lists the offenders, never a silent "included". Treating
an unknown code as included is how excluded rows end up in the analysis
denominator.

## Usage

``` r
mysterycall_apply_exclusion_crosswalk(codes, crosswalk)
```

## Arguments

- codes:

  Vector of raw codes (character, factor or numeric).

- crosswalk:

  Either a named character vector (`names` are raw codes, values are
  categories) or a data frame with columns `code` and `category`. Codes
  must be unique and categories must not be `NA` or empty.

## Value

A character vector of categories, the same length as `codes`.

## Details

Matching is exact on `as.character(codes)` (case and spaces count), so a
crosswalk must list each spelling that occurs.

## Examples

``` r
cw <- c(WN = "Wrong number", DUP = "Duplicate", OK = "Included")
mysterycall_apply_exclusion_crosswalk(c("OK", "WN", "OK", "DUP"), cw)
#> [1] "Included"     "Wrong number" "Included"     "Duplicate"   
try(mysterycall_apply_exclusion_crosswalk(c("OK", NA, "XX"), cw))
#> Error : 1 exclusion code(s) are NA (positions 2); code them explicitly.
```
