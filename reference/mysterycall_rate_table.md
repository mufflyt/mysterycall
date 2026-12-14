# Event rates in every cell of a design over one shared, named denominator

Counts events in each cell of a two-way layout (for example, insurance
by practice ownership) over the rows flagged by a single logical
denominator column, and carries a plain-language description of that
denominator with the result. Every cell therefore uses the same
definition of "eligible", and the table cannot be printed without saying
what that definition is.

## Usage

``` r
mysterycall_rate_table(
  data,
  row_col,
  col_col,
  event_col,
  denominator_col,
  denominator_label,
  digits = 1
)

# S3 method for class 'mysterycall_rate_table'
print(x, ...)
```

## Arguments

- data:

  A data frame, one row per call.

- row_col:

  Character. Column whose levels form the table rows (for example, the
  insurance presented).

- col_col:

  Character. Column whose levels form the table columns (for example,
  the practice ownership group).

- event_col:

  Character. Logical event column (for example, refused).

- denominator_col:

  Character. Logical column; `TRUE` rows form the denominator in every
  cell.

- denominator_label:

  Character scalar. Plain-language description of the denominator, for
  example `"Calls that reached a live person"`. Required.

- digits:

  Integer. Decimal places for the percentage.

- x:

  A `mysterycall_rate_table`.

- ...:

  Ignored.

## Value

A data frame of class `mysterycall_rate_table`, one row per cell: `row`,
`col`, `events`, `denominator`, `proportion` and `label` (for example
`"40/148 (27.0%)"`). The denominator description is in
`attr(, "denominator_label")` and is printed above the table.

## Details

[`mysterycall_two_arm_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_two_arm_rate.md)
does this for exactly two arms and adds Fisher's exact test. This
function is for the layout a mystery-caller paper usually reports:
refusals for each insurance type within each practice group. A rate such
as "Medicaid refused on 40 of 148 calls" beside "no commercial caller
was refused" hides that the second statement has a denominator too; here
both are printed, on the same one.

The function refuses, with an error:

- a missing or blank `denominator_label`, because an unnamed denominator
  is the defect this function exists to prevent;

- an event on a row outside the denominator, which means the cells'
  denominators are not defined alike;

- an `NA` event, row group or column group inside the denominator;

- a cell with no eligible rows, where a rate is undefined.

No test is run: with a paired or crossover design the cells share units,
and the right test depends on the design. See
[`mysterycall_check_design()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_design.md).

## See also

[`mysterycall_two_arm_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_two_arm_rate.md)
for two arms with Fisher's exact test;
[`mysterycall_medicaid_refusal_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refusal_rate.md)
for the Medicaid refusal rate on one or two denominators.

Other table helpers:
[`mysterycall_disparities_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_disparities_table.md),
[`mysterycall_format_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_ci.md),
[`mysterycall_format_p()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_p.md),
[`mysterycall_format_pct()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_pct.md),
[`mysterycall_max_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_max_table.md),
[`mysterycall_min_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_min_table.md),
[`mysterycall_model_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_model_table.md),
[`mysterycall_table_percentages()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table_percentages.md),
[`mysterycall_table_proportion()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table_proportion.md),
[`mysterycall_two_arm_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_two_arm_rate.md),
[`print.mysterycall_disparities_table()`](https://mufflyt.github.io/mysterycall/reference/print.mysterycall_disparities_table.md)

## Examples

``` r
d <- data.frame(
  insurance = rep(c("Medicaid", "Commercial"), each = 312),
  ownership = rep(rep(c("PE-backed", "Non-PE"), each = 156), 2),
  reached   = c(rep(TRUE, 148), rep(FALSE, 8), rep(TRUE, 128), rep(FALSE, 28),
                rep(TRUE, 154), rep(FALSE, 2), rep(TRUE, 132), rep(FALSE, 24)),
  refused   = c(rep(TRUE, 40), rep(FALSE, 116), rep(TRUE, 23), rep(FALSE, 133),
                rep(FALSE, 312))
)
mysterycall_rate_table(d, "insurance", "ownership", "refused", "reached",
                       denominator_label = "Calls that reached a live person")
#> Denominator in every cell: Calls that reached a live person
#> Event: refused
#>   insurance         Non-PE      PE-backed
#>  Commercial   0/132 (0.0%)   0/154 (0.0%)
#>    Medicaid 23/128 (18.0%) 40/148 (27.0%)
```
