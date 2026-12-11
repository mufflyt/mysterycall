# Keep one primary call per unit and design cell

Reduces a call log with repeat attempts to one row per `unit` x `cell`
(for example physician x insurance scenario) without losing cells whose
attempts all failed. With `rule = "first_valid"` a cell with at least
one valid (completed) call keeps its first valid call; a cell whose
attempts all failed keeps its first attempt, flagged
`.failed_only = TRUE`. That row is the cell's outcome ("not reached")
and must stay in the analysis: dropping failed-only cells removes
exactly the units that were hardest to reach and, in a paired design,
silently unpairs the other arm. With `rule = "first"` every cell keeps
its first attempt whatever its validity.

## Usage

``` r
mysterycall_select_primary_call(
  data,
  unit,
  cell,
  valid_col,
  order_col = NULL,
  rule = c("first_valid", "first")
)
```

## Arguments

- data:

  A data frame of call attempts.

- unit:

  Name of the unit id column (for example `"npi"`). No `NA`.

- cell:

  Name of the design-cell column (for example `"insurance"`). No `NA`.

- valid_col:

  Name of a logical column, `TRUE` for a valid (completed) call. No
  `NA`: decide whether an unknown call counts before calling.

- order_col:

  Optional name of a column giving attempt order (a date, time or
  attempt number). No `NA`.

- rule:

  `"first_valid"` (default) or `"first"`.

## Value

The selected rows of `data` with row names reset and two added columns:
`.n_attempts` (integer, attempts in the cell) and `.failed_only`
(logical, `TRUE` when no attempt in the cell was valid). Never fewer
rows than distinct unit x cell pairs.

## Details

"First" means smallest `order_col` (ties and `order_col = NULL` fall
back to row order). Output rows follow the first appearance of each unit
x cell in `data`.

## Examples

``` r
calls <- data.frame(
  npi       = c(1, 1, 1, 2, 2),
  insurance = c("Medicaid", "Medicaid", "Private", "Medicaid", "Private"),
  attempt   = c(1, 2, 1, 1, 1),
  completed = c(FALSE, TRUE, TRUE, FALSE, TRUE)
)
mysterycall_select_primary_call(calls, "npi", "insurance", "completed",
                                order_col = "attempt")
#>   npi insurance attempt completed .n_attempts .failed_only
#> 1   1  Medicaid       2      TRUE           2        FALSE
#> 2   1   Private       1      TRUE           1        FALSE
#> 3   2  Medicaid       1     FALSE           1         TRUE
#> 4   2   Private       1      TRUE           1        FALSE
```
