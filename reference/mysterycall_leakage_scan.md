# Scan predictors for outcome leakage

Flags predictors that duplicate or deterministically encode a binary
outcome. A model given such a predictor reports near-perfect fit, which
reads as success. Four patterns are checked, on rows where the outcome
is observed:

## Usage

``` r
mysterycall_leakage_scan(data, outcome, predictors = NULL, min_n = 10L)
```

## Arguments

- data:

  A data frame.

- outcome:

  Name of the binary outcome column: logical, numeric 0/1, or a factor
  or character with exactly two observed values (the second sorted
  value, or second factor level, is the event).

- predictors:

  Character vector of predictor columns. `NULL` scans every column
  except `outcome`.

- min_n:

  Fewest rows with both values observed for a predictor to be judged.
  Default `10`.

## Value

A data frame with columns `variable` and `reason`, one row per finding
(zero rows when nothing is flagged).

## Details

- `"copy_of_outcome"`: the predictor takes exactly two observed values
  and is the outcome up to recoding (including its complement, or
  `"Yes"`/`"No"` for `1`/`0`).

- `"missingness_encodes_outcome"`: the predictor is missing exactly when
  the outcome is one class, for example `appointment_date` recorded only
  when an appointment was obtained.

- `"perfect_separation"`: every observed level of a categorical
  predictor falls in one outcome class (at least one level must hold two
  or more rows, so a unique-per-row id is not reported), or a numeric
  predictor has a threshold with every event on one side.

A predictor is only judged when at least `min_n` rows have both values
observed and both outcome classes occur. Perfect separation in a small
cohort can be chance rather than leakage, and no comparison of columns
can tell whether a predictor was measured after the outcome: treat every
row as something to check, not proof.

## See also

[`mysterycall_logistic_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_logistic_model.md),
which runs this scan.

## Examples

``` r
d <- data.frame(
  got_appt  = rep(c(1, 0), 10),
  appt_date = rep(c("2026-01-05", NA), 10),
  insurance = rep(c("Medicaid", "Medicaid", "Private", "Private"), 5)
)
mysterycall_leakage_scan(d, "got_appt")
#>    variable                      reason
#> 1 appt_date missingness_encodes_outcome
```
