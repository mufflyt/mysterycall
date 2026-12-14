# Flag protocol deviations in a two-call crossover audit

For a study in which each unit (clinician or practice) receives two
calls, one per arm, flags per call the ways fielding can depart from the
protocol: the arm called first was not the arm assigned to go first, the
two calls were on the same day or closer together than the protocol's
minimum gap, no call time or caller was recorded, or the call was placed
outside the calling window. Nothing is dropped: the calls come back with
flag columns and a ledger that counts each deviation.

## Usage

``` r
mysterycall_protocol_deviations(
  data,
  unit_col,
  arm_col,
  call_time_col,
  assigned_first_col = NULL,
  caller_col = NULL,
  group_col = NULL,
  min_gap_days = 2L,
  window_start = 8L,
  window_end = 17L,
  excluded_hours = integer(0)
)
```

## Arguments

- data:

  A data frame, one row per call.

- unit_col:

  Character. Column identifying the unit called twice.

- arm_col:

  Character. Column with the arm of each call (two arms).

- call_time_col:

  Character. Column with the call date, or date and time, as text
  (`"2026-08-24"` or `"2026-08-24 14:05"`) or `Date`/`POSIXct`.

- assigned_first_col:

  Optional character. Column with the arm assigned to be called first
  for the unit. Without it, order adherence is not assessed and
  `dev_order_reversed` is omitted.

- caller_col:

  Optional character. Column with the caller's identity.

- group_col:

  Optional character. Column (for example, the exposure group) by which
  the ledger also counts calls.

- min_gap_days:

  Integer. Minimum days between a unit's two calls.

- window_start, window_end:

  Integer hours (0 to 24). Calls before `window_start` or at or after
  `window_end` are outside the window.

- excluded_hours:

  Integer vector of hours inside the window during which calls should
  not be placed (for example `12` for a lunch hour).

## Value

`data` with the columns above added. `attr(, "ledger")` is a data frame
with one row per deviation: `deviation`, `calls`, `units`, and one
`calls_<level>` column per arm and per `group_col` level.

## Details

Run it DURING fielding, not after. In the study this was written for,
the randomised order of the two insurance presentations was never used
(the same arm was called first for every unit), and that was found only
when the data were being accepted for analysis.

Flags, all logical and never `NA`:

- `dev_order_reversed`:

  the unit's two calls fell on different days and the arm called first
  is not `assigned_first_col`. `FALSE` when the order cannot be
  determined; see `order_actual_first`.

- `dev_same_day`:

  both calls on one date.

- `dev_under_min_gap`:

  fewer than `min_gap_days` days apart (includes same-day calls).

- `dev_call_time_missing`:

  the call has a date but no clock time.

- `dev_outside_window`:

  a clock time before `window_start`, at or after `window_end`, or in
  `excluded_hours`.

- `dev_caller_missing`:

  no caller recorded.

Also added: `interval_days`, `order_actual_first` (the arm called first,
or `NA` when the calls were on one day or a date is missing) and
`called_second`. Clock times are read as stored; no time zone is
resolved.

## See also

[`mysterycall_check_design()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_design.md),
[`mysterycall_caller_drift()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_caller_drift.md)

Other quality control:
[`mysterycall_check_seeds()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_seeds.md),
[`mysterycall_clean_medicaid_col()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_medicaid_col.md),
[`mysterycall_dedup_by_insurance()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_dedup_by_insurance.md),
[`mysterycall_eligible_pairs()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_eligible_pairs.md),
[`mysterycall_flag_excluded_with_appointments()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_excluded_with_appointments.md),
[`mysterycall_flag_exclusion_discrepancy()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_exclusion_discrepancy.md),
[`mysterycall_flag_included_na_appointments()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_included_na_appointments.md),
[`mysterycall_flag_repeat_physicians()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_repeat_physicians.md),
[`mysterycall_guard_contaminated_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_guard_contaminated_wait.md)

## Examples

``` r
calls <- data.frame(
  npi = rep(c("A", "B", "C"), each = 2),
  insurance = rep(c("Medicaid", "Commercial"), 3),
  called = c("2026-08-24 09:10", "2026-08-26 10:00",   # A: Medicaid first
             "2026-08-24 12:30", "2026-08-24 16:00",   # B: same day
             "2026-08-26", "2026-08-24"),              # C: Commercial first, no times
  assigned_first = rep(c("Commercial", "Medicaid", "Commercial"), each = 2),
  caller = c("TG", "TG", "TG", NA, NA, NA)
)
out <- mysterycall_protocol_deviations(calls, "npi", "insurance", "called",
  assigned_first_col = "assigned_first", caller_col = "caller", excluded_hours = 12)
attr(out, "ledger")
#>               deviation calls units calls_Commercial calls_Medicaid
#> 1    dev_order_reversed     2     1                1              1
#> 2          dev_same_day     2     1                1              1
#> 3     dev_under_min_gap     2     1                1              1
#> 4 dev_call_time_missing     2     1                1              1
#> 5    dev_outside_window     1     1                0              1
#> 6    dev_caller_missing     3     2                2              1
```
