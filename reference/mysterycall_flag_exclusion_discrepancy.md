# Flag Records Whose Exclusion Label Contradicts the Outcome

A quality-control check for three contradictions between the exclusion
reason and the call outcome, each a data-entry error that changes a
denominator if left in:

1.  an exclusion reason (anything other than `contact_value`) on a call
    that has a wait time, i.e. an appointment was obtained;

2.  an appointment recorded as offered (in `offered_col`) with no wait
    time; checked only when `offered_col` is given, because a reached
    office that offers no appointment is a valid outcome, not a
    contradiction;

3.  a Medicaid-specific reason (matching `medicaid_reason_pattern`) on a
    call in a non-Medicaid arm, when `arm_col` is given.

## Usage

``` r
mysterycall_flag_exclusion_discrepancy(
  data,
  days_col = "business_days_until_appointment",
  exclusion_col = "reason_for_exclusions",
  contact_value = "Able to contact",
  select_cols = c("physician_information", "id_number", "notes", "reason_for_exclusions",
    "business_days_until_appointment"),
  min_days = 0,
  output_dir = NULL,
  filename = "discrepancy_rows.csv",
  arm_col = NULL,
  offered_col = NULL,
  medicaid_label = "Medicaid",
  medicaid_reason_pattern = "medicaid"
)
```

## Arguments

- data:

  A data frame of mystery-caller records.

- days_col:

  Character scalar. Name of the wait-time column. Default
  `"business_days_until_appointment"`.

- exclusion_col:

  Character scalar. Name of the exclusion-reason column. Default
  `"reason_for_exclusions"`.

- contact_value:

  Character scalar. The value in `exclusion_col` that means the call
  succeeded (no exclusion). Default `"Able to contact"`.

- select_cols:

  Character vector of extra columns to include in the returned table.
  Default returns a standard audit set.

- min_days:

  Numeric scalar. Lower bound for the wait-time comparison (inclusive).
  Default `0` (any non-negative value is flagged).

- output_dir:

  Character scalar or `NULL`. Directory for the CSV output. `NULL`
  (default) writes to a session temp directory via
  [`mysterycall_tempdir()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_tempdir.md).
  Pass `NA` to skip writing entirely.

- filename:

  Character scalar. Output CSV file name. Default
  `"discrepancy_rows.csv"`.

- arm_col:

  Character scalar or `NULL`. Insurance-arm column; enables check 3.
  Default `NULL`.

- offered_col:

  Optional character scalar. Column recording whether an appointment was
  offered (yes/no). When given, rule 2 flags offered appointments with
  no wait time. Default `NULL` (rule 2 off).

- medicaid_label:

  Value of `arm_col` that marks the Medicaid arm.

- medicaid_reason_pattern:

  Regular expression (case-insensitive) that identifies a
  Medicaid-specific exclusion reason. Default `"medicaid"`.

## Value

A
[`tibble::tibble()`](https://tibble.tidyverse.org/reference/tibble.html)
of discrepant rows, sorted descending by the id column (if present),
with a `rule` column naming the contradiction (a row breaking two rules
appears twice). Returns a zero-row tibble (invisibly) when no
discrepancies are found. Blank reasons count as no reason. Earlier
versions ran only check 1.

## What this detects

If a call is logged as excluded (e.g.
`reason_for_exclusions == "Physician not available"`) but also has a
non-negative `business_days_until_appointment`, the record is
contradictory – an excluded call should not have a valid appointment
wait time. These rows must be resolved before analysis.

## See also

[`mysterycall_flag_repeat_physicians()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_repeat_physicians.md)
for duplicate-entry checks;
[`mysterycall_preflight_check()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_preflight_check.md)
for broader pre-analysis validation.

Other quality control:
[`mysterycall_check_seeds()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_seeds.md),
[`mysterycall_clean_medicaid_col()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_medicaid_col.md),
[`mysterycall_dedup_by_insurance()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_dedup_by_insurance.md),
[`mysterycall_eligible_pairs()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_eligible_pairs.md),
[`mysterycall_flag_excluded_with_appointments()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_excluded_with_appointments.md),
[`mysterycall_flag_included_na_appointments()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_included_na_appointments.md),
[`mysterycall_flag_repeat_physicians()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_repeat_physicians.md),
[`mysterycall_guard_contaminated_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_guard_contaminated_wait.md),
[`mysterycall_protocol_deviations()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_protocol_deviations.md)

## Examples

``` r
df <- data.frame(
  physician_information          = c("Dr A", "Dr B", "Dr C"),
  id_number                      = c("001", "002", "003"),
  notes                          = c("Called twice", NA, "Left VM"),
  reason_for_exclusions          = c("Physician not available",
                                     "Able to contact",
                                     "Number disconnected"),
  business_days_until_appointment = c(5, 3, 0),
  stringsAsFactors = FALSE
)
# Dr A and Dr C are flagged: excluded but have a wait time >= 0
result <- mysterycall_flag_exclusion_discrepancy(df, output_dir = NA)
#> Quality check: 2 contradiction(s) between exclusion label and outcome (exclusion reason but appointment obtained: 2).
result
#> # A tibble: 2 × 6
#>   physician_information id_number notes        reason_for_exclusions  
#>   <chr>                 <chr>     <chr>        <chr>                  
#> 1 Dr C                  003       Left VM      Number disconnected    
#> 2 Dr A                  001       Called twice Physician not available
#> # ℹ 2 more variables: business_days_until_appointment <dbl>, rule <chr>
```
