# Find random draws that are not reproducible

Scans R, R Markdown and Quarto sources for calls that draw random
numbers and reports those not covered by a seed: a file that draws and
never sets one, a top-level draw that comes before the first seed, a
`test_that()` block that draws without setting its own, and a call to a
function whose seed argument defaults to `NULL` without passing one. It
reads the files as text and runs nothing; comments and quoted strings
are ignored.

## Usage

``` r
mysterycall_check_seeds(
  path = ".",
  files = NULL,
  needs_seed_arg = c("mysterycall_bootstrap_predictor_stability",
    "mysterycall_bootstrap_ci", "mysterycall_icc", "mysterycall_adjusted_power"),
  exclude = NULL
)
```

## Arguments

- path:

  Directory to scan. In a git repository only tracked files are read;
  otherwise every file under `path`.

- files:

  Optional character vector of files (relative to `path`) to scan
  instead.

- needs_seed_arg:

  Names of functions whose seed defaults to `NULL`, so a call must pass
  `seed =`.

- exclude:

  Regular expression of file paths to skip.

## Value

A data frame with one row per problem: `file`, `line` and `problem`.
Zero rows when every draw is seeded.

## Details

Intended for a study repository's own test suite:
`expect_identical(nrow(mysterycall_check_seeds()), 0L)`.

This is a text scan. It cannot see a draw made inside a function from
another package that it does not list, and for draws inside function
bodies it checks only that the file sets a seed somewhere.

## See also

[`mysterycall_session_snapshot()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_session_snapshot.md),
[`mysterycall_check_dependencies()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_dependencies.md)

Other quality control:
[`mysterycall_clean_medicaid_col()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_medicaid_col.md),
[`mysterycall_dedup_by_insurance()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_dedup_by_insurance.md),
[`mysterycall_eligible_pairs()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_eligible_pairs.md),
[`mysterycall_flag_excluded_with_appointments()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_excluded_with_appointments.md),
[`mysterycall_flag_exclusion_discrepancy()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_exclusion_discrepancy.md),
[`mysterycall_flag_included_na_appointments()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_included_na_appointments.md),
[`mysterycall_flag_repeat_physicians()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_repeat_physicians.md),
[`mysterycall_guard_contaminated_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_guard_contaminated_wait.md),
[`mysterycall_protocol_deviations()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_protocol_deviations.md)

## Examples

``` r
dir <- tempfile(); dir.create(dir)
writeLines(c("x <- rnorm(10)", "set.seed(1)"), file.path(dir, "late.R"))
writeLines(c("set.seed(1)", "x <- rnorm(10)"), file.path(dir, "ok.R"))
mysterycall_check_seeds(dir)
#>     file line                              problem
#> 1 late.R    1 top-level draw before the first seed
```
