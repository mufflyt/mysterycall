# Most frequent level(s) of a categorical variable with percentage

Counts each level of a categorical variable, computes its share of the
**non-missing** rows, and returns **only the level(s) with the highest
count**. When multiple levels tie for the top count, all tied levels are
returned. `NA` values are excluded from both the counts and the
denominator, matching
[`mysterycall_table_proportion()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table_proportion.md),
[`mysterycall_distribution_summary()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_distribution_summary.md),
and
[`mysterycall_most_common_gender()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_most_common_gender.md).

## Usage

``` r
mysterycall_table_percentages(data_frame, variable)
```

## Arguments

- data_frame:

  A data frame containing the categorical variable.

- variable:

  A character string giving the column name of the categorical variable
  within `data_frame`.

## Value

A data frame with one row per level tied for the highest count. Columns:
the variable itself, `n` (count), and `percent` (exact percentage of
non-missing rows, not rounded).

## See also

[`mysterycall_table_proportion()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table_proportion.md),
[`mysterycall_most_common_gender()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_most_common_gender.md),
[`mysterycall_min_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_min_table.md),
[`mysterycall_max_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_max_table.md)

Other table helpers:
[`mysterycall_disparities_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_disparities_table.md),
[`mysterycall_format_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_ci.md),
[`mysterycall_format_p()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_p.md),
[`mysterycall_format_pct()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_pct.md),
[`mysterycall_max_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_max_table.md),
[`mysterycall_min_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_min_table.md),
[`mysterycall_model_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_model_table.md),
[`mysterycall_rate_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_rate_table.md),
[`mysterycall_table_proportion()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table_proportion.md),
[`mysterycall_two_arm_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_two_arm_rate.md),
[`print.mysterycall_disparities_table()`](https://mufflyt.github.io/mysterycall/reference/print.mysterycall_disparities_table.md)

## Examples

``` r
# "A" is most frequent: returns 1 row
data_frame <- data.frame(category = c("A", "B", "A", "C", "A", "B", "B", "A"))
mysterycall_table_percentages(data_frame, "category")
#>   category n percent
#> 1        A 4      50

# Three-way tie: all three returned
df_tie <- data.frame(category = c("A", "B", "A", "B", "C", "C", "C", "A", "B"))
mysterycall_table_percentages(df_tie, "category")
#>   category n  percent
#> 1        A 3 33.33333
#> 2        B 3 33.33333
#> 3        C 3 33.33333

# NAs are excluded; "A" is 3 of 6 non-missing rows = 50%
df_na <- data.frame(category = c("A", NA, "A", "C", "A", "B", "B", NA))
mysterycall_table_percentages(df_na, "category")
#>   category n percent
#> 1        A 3      50
```
