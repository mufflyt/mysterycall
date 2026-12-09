# Account for every planned cell and every completed call in a call grid

Reconciles the planned grid (physician x scenario) with the calls
actually made, so the Methods and flow diagram can state exactly where
each completed call went. The closure check requires
`cells completed + repeat calls + unlabelled calls + off-grid calls == completed calls`;
a failure means a call is unaccounted for.

## Usage

``` r
mysterycall_call_grid_accounting(
  planned,
  calls,
  id_col,
  scenario_col,
  completed_col
)
```

## Arguments

- planned:

  Data frame of planned cells, one row per `id_col` x `scenario_col`.

- calls:

  Data frame of call attempts. A missing or empty scenario means the
  call was not labelled.

- id_col, scenario_col:

  Column names shared by `planned` and `calls`.

- completed_col:

  Logical column in `calls`: `TRUE` for a completed call.

## Value

A list:

- `cells`:

  `planned` with `n_attempts`, `n_completed` and `status`
  (`"completed"`, `"attempted, not completed"`, `"never called"`).

- `totals`:

  One-row data frame: `n_planned`, `n_cells_completed`,
  `n_cells_attempted_only`, `n_cells_never_called`, `n_completed_calls`,
  `n_repeat_calls` (completed calls beyond the first in a cell),
  `n_unlabelled`, `n_off_grid` (completed, labelled, not a planned
  cell), `closure_ok`, and physicians `n_sampled`, `n_reached` (any
  completed call) and `n_contributing` (a completed call in a planned
  cell).

## See also

[`mysterycall_scenario_coverage()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_scenario_coverage.md)

Other descriptive helpers:
[`mysterycall_demographics_sentence()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_demographics_sentence.md),
[`mysterycall_descriptive_stats()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_descriptive_stats.md),
[`mysterycall_distribution_summary()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_distribution_summary.md),
[`mysterycall_facet_histogram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_facet_histogram.md),
[`mysterycall_log_histogram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_log_histogram.md),
[`mysterycall_physicians_with_detail()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_physicians_with_detail.md),
[`mysterycall_scenario_coverage()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_scenario_coverage.md),
[`mysterycall_scenario_summary()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_scenario_summary.md),
[`mysterycall_sensitivity_both_insurance()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sensitivity_both_insurance.md)

## Examples

``` r
planned <- expand.grid(npi = 1:2, scenario = c("A", "B"), stringsAsFactors = FALSE)
calls <- data.frame(npi = c(1, 1, 1, 2, 2), scenario = c("A", "A", "B", NA, "B"),
                    done = c(TRUE, TRUE, TRUE, TRUE, FALSE))
mysterycall_call_grid_accounting(planned, calls, "npi", "scenario", "done")$totals
#>   n_planned n_cells_completed n_cells_attempted_only n_cells_never_called
#> 1         4                 2                      1                    1
#>   n_completed_calls n_repeat_calls n_unlabelled n_off_grid closure_ok n_sampled
#> 1                 4              1            1          0       TRUE         2
#>   n_reached n_contributing
#> 1         2              1
```
