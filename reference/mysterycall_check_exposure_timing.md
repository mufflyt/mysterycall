# Check that exposure preceded the call in an exposure study

In an exposure study (for example private-equity acquisition) a unit
counts as exposed only if it was exposed when it was called. This audits
each unit: an exposed unit must have an exposure date on or before its
first call, and a control unit must not have an exposure date on or
before its last call (that unit was already exposed when called and is a
misclassified control). Missing call dates are also flagged.

## Usage

``` r
mysterycall_check_exposure_timing(
  data,
  unit_col,
  arm_col,
  exposed_value,
  exposure_date_col,
  call_date_col
)
```

## Arguments

- data:

  A data frame, one row per call.

- unit_col:

  Character. Unit identifier column (for example NPI).

- arm_col:

  Character. Arm column.

- exposed_value:

  The value of `arm_col` that marks exposed units.

- exposure_date_col, call_date_col:

  Character. Date columns (Date or year-month-day character). A control
  unit may have a missing exposure date.

## Value

Invisibly, a data frame with one row per unit: `unit`, `exposed`,
`exposure_date`, `first_call`, `last_call`, `problem` (`NA` when the
unit passes). Errors, listing the units, when any unit fails.

## Examples

``` r
d <- data.frame(npi = c("a", "b"), pe = c(1, 0),
                acquired = as.Date(c("2025-01-01", NA)),
                called = as.Date(c("2025-06-01", "2025-06-02")))
mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called")
```
