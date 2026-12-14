# Apply signed adjudication ledgers to call records

Resolves duplicate records and undeterminable outcomes only on the
authority of a signed ledger entry, never by a rule buried in code. A
RETIRED record is removed (one of two records entered for the same
call). An EXCLUDED call stays in the data with its exclusion code
replaced by `adjudicated_code`, and the original code is kept beside it.
Every entry must say why, who decided, and when; an unsigned entry stops
the import, and so does a duplicate that no entry resolves.

## Usage

``` r
mysterycall_apply_adjudication(
  data,
  record_col,
  key_col,
  retired = NULL,
  excluded = NULL,
  exclusion_col = NULL,
  adjudicated_code = 99L,
  include_codes = c(0L, 7L, 9L, 10L)
)
```

## Arguments

- data:

  A data frame, one row per record.

- record_col:

  Character. Column with the unique record identifier.

- key_col:

  Character. Column with the call the record describes (for example a
  call slot); after retirement it must be unique.

- retired:

  Optional data frame of records to remove, with columns `record`,
  `key`, `reason`, `decided_by`, `decided_on`. `key` must be the key
  that record carries, so an entry cannot retire the wrong record.

- excluded:

  Optional data frame of calls to exclude, with columns `key`, `reason`,
  `decided_by`, `decided_on`.

- exclusion_col:

  Character. Column holding the exclusion code; needed when `excluded`
  is given.

- adjudicated_code:

  The code written to `exclusion_col` for excluded calls. It must not be
  one of `include_codes`.

- include_codes:

  Codes that mark a call as included in the analysis.

## Value

`data` without the retired records. When `excluded` is given, the
original codes are in `<exclusion_col>_original`.
`attr(, "adjudication")` lists what was applied.

## See also

[`mysterycall_check_duplicates()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_duplicates.md),
[`mysterycall_apply_exclusion_crosswalk()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_apply_exclusion_crosswalk.md)

Other data integrity:
[`.mc_age_impute()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_age_impute.md),
[`.mc_age_key()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_age_key.md),
[`.mc_check_acs_vintage()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_check_acs_vintage.md),
[`.mc_data()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_data.md),
[`.mc_geo_layer()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_geo_layer.md),
[`.mc_geocode_point()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_geocode_point.md),
[`.mc_healthgrades_ages()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_healthgrades_ages.md),
[`.mc_state_to_abbr()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_state_to_abbr.md),
[`mc-census-vintage`](https://mufflyt.github.io/mysterycall/reference/mc-census-vintage.md),
[`mysterycall_assign_area_covariates()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_assign_area_covariates.md),
[`mysterycall_categorize_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_categorize_wait.md),
[`mysterycall_clean_zip()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_zip.md),
[`mysterycall_flag_near_duplicate_keys()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_near_duplicate_keys.md),
[`mysterycall_link_physicians()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_link_physicians.md),
[`mysterycall_lookup_age()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_lookup_age.md),
[`mysterycall_parse_duration()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_parse_duration.md)

## Examples

``` r
rec <- data.frame(record = 1:5, slot = c(1, 2, 2, 3, 4), exclusions = c(0, 3, 3, NA, 0))
retired <- data.frame(record = 3, key = 2, reason = "double entry",
                      decided_by = "PI", decided_on = "2026-12-13")
excluded <- data.frame(key = 3, reason = "no exclusion code recorded",
                       decided_by = "PI", decided_on = "2026-12-13")
mysterycall_apply_adjudication(rec, "record", "slot", retired, excluded,
                               exclusion_col = "exclusions")
#>   record slot exclusions exclusions_original
#> 1      1    1          0                   0
#> 2      2    2          3                   3
#> 4      4    3         99                  NA
#> 5      5    4          0                   0
```
