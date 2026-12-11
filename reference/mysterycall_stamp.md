# Stamp a reported value with the analysis run that produced it

Attaches a short hash of the model formula, the data snapshot date and
the business-day calendar to a value (a number, a table, a sentence).
Values printed in the abstract, tables and supplements can then be
checked with
[`mysterycall_check_stamps()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_stamps.md)
to show they came from the same run, which catches a supplement
regenerated from an older model.

## Usage

``` r
mysterycall_stamp(
  value,
  model_formula,
  data_date,
  calendar = NULL,
  data = NULL
)
```

## Arguments

- value:

  Any R object to be reported.

- model_formula:

  A formula or character string.

- data_date:

  Date (or string) of the data snapshot.

- calendar:

  Character name of the business-day calendar, or `NULL`.

- data:

  Optional analysis data frame. When supplied, its
  [`mysterycall_data_fingerprint()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_data_fingerprint.md)
  is recorded as `data_fingerprint`, so
  [`mysterycall_check_stamps()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_stamps.md)
  can tell two runs on the same snapshot date but different rows apart.
  The `hash` itself does not change, so stamps made before this argument
  existed still compare equal.

## Value

`value`, unchanged, with attribute `"mysterycall_stamp"`: a list of
`model_formula`, `data_date`, `calendar`, `hash` (12 hex characters)
and, when `data` is given, `data_fingerprint` (64 hex characters).

## See also

Other provenance:
[`mysterycall_check_stamps()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_stamps.md)

## Examples

``` r
irr <- mysterycall_stamp(1.30, days ~ insurance * scenario + (1 | npi),
                         "2026-08-01", "us_federal")
attr(irr, "mysterycall_stamp")$hash
#> [1] "db0e57f45325"
```
