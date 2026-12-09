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
mysterycall_stamp(value, model_formula, data_date, calendar = NULL)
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

## Value

`value`, unchanged, with attribute `"mysterycall_stamp"`: a list of
`model_formula`, `data_date`, `calendar` and `hash` (12 hex characters).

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
