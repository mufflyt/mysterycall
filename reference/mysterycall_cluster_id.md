# Build a random-intercept clustering key by coalescing columns

The mixed-model fitters
([`mysterycall_logistic_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_logistic_model.md),
[`mysterycall_nb_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_model.md),
[`mysterycall_lmm()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_lmm.md),
...) all require a `random_intercept` column, but a geographic
mystery-caller study rarely has a single clean grouping key: a metro
(CBSA) code exists for urban practices, falls back to a county FIPS for
the rest, and some rows have neither. Leaving those rows blank or `NA`
is a quiet footgun – they collapse into one giant pseudo-cluster and
corrupt the estimated random-effect variance.

## Usage

``` r
mysterycall_cluster_id(
  data,
  cols,
  solo_prefix = "solo_",
  empty_as_missing = TRUE,
  phone_cols = character(0)
)
```

## Arguments

- data:

  A data frame.

- cols:

  Character vector of candidate key columns, most specific first (e.g.
  `c("cbsa_code", "county_fips")`). Each must exist in `data`.

- solo_prefix:

  Prefix for the singleton keys given to rows that no column resolves.
  Default `"solo_"`. Set to `NA` to instead leave those rows `NA` (and
  emit a warning naming how many) if you would rather drop or inspect
  them.

- empty_as_missing:

  Logical; treat empty strings (and, after trimming, whitespace-only
  strings) as missing. Default `TRUE`.

- phone_cols:

  Character vector: the subset of `cols` that hold phone numbers.
  Default `character(0)` (none). Each is normalised before coalescing,
  so `"(303) 555-1212"`, `"303.555.1212 x 40"` and `"+1 303 555 1212"`
  are one key: punctuation and a trailing extension are dropped, a
  leading country code `1` is removed (the same digit rule as
  [`mysterycall_validate_phone()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_phone.md)),
  and anything that is not then 10 digits counts as missing and falls
  through to the next column.

## Value

A character vector of length `nrow(data)`: the clustering key.

## Details

This helper coalesces an ordered list of candidate columns into one
grouping vector: for each row it takes the first non-missing, non-empty
value across `cols` (in order), and gives every row that is *still*
unresolved its own singleton cluster (`solo_<rownum>`) so it contributes
as an independent group rather than being merged.

## Shared scheduling lines

Physicians whose calls are answered by one central scheduler are not
independent observations, whatever their registered numbers say. Put the
practice (scheduling) phone first in `cols` and list it in `phone_cols`
so physicians sharing that line share a cluster, with an address or
geographic key as the fallback. Use the practice line, not the number
the caller dials: the dialed number is often a physician-specific NPPES
number that is distinct for every physician even when all of them route
to the same desk, so clustering on it finds no clusters at all.

## Examples

``` r
d <- data.frame(
  cbsa_code   = c("16980", "", NA, "31080"),
  county_fips = c("17031", "17097", "", "06037")
)
mysterycall_cluster_id(d, c("cbsa_code", "county_fips"))
#> [1] "16980"  "17097"  "solo_3" "31080" 
# -> c("16980", "17097", "solo_3", "31080")

# Physicians sharing a scheduling line share a cluster
docs <- data.frame(
  practice_phone = c("(612) 555-0100", "612.555.0100 x 22", NA, "612-555-0199"),
  office_key     = c("A", "B", "C", "D")
)
mysterycall_cluster_id(docs, c("practice_phone", "office_key"),
                       phone_cols = "practice_phone")
#> [1] "6125550100" "6125550100" "C"          "6125550199"
# -> c("6125550100", "6125550100", "C", "6125550199")
```
