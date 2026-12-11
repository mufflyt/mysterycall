# Naming the Test Next to the P Value

## The problem: a P value detached from its test

In a journal revision the Methods planned Fisher’s exact test for
referral rates, and the Results printed “P = 0.07 (chi-square)”. The
number came from one call and the test name was typed by hand in another
place. When the analysis changed, only one of them was updated.

`mysterycall_format_p(test = )` appends the test name to the formatted
value. Pass the `method` element of the test result so both come from
one object.

## A runnable example

``` r

mysterycall_format_p(0.0704, name = "P", test = "Fisher's exact test")
#> [1] "P = 0.070, Fisher's exact test"
mysterycall_format_p(0.0004, name = "P", test = "Fisher's exact test")
#> [1] "P < 0.001, Fisher's exact test"
mysterycall_format_p(c(0.21, NA), test = "Pearson's chi-squared")
#> [1] "0.210, Pearson's chi-squared" NA
```

With a test result, the name comes straight from the object:

``` r

d <- data.frame(referral = c(rep("yes", 4), rep("no", 26), rep("yes", 11), rep("no", 19)),
                arm = rep(c("Medicaid", "BCBS"), each = 30))
res <- mysterycall_test_categorical(d, "referral", "arm")
mysterycall_format_p(res$p_value, name = "P", test = res$method)
#> [1] "P = 0.074, Pearson's chi-squared (Yates' correction)"
```

## How to read the output

- Values at or above `threshold` (default 0.001) print to `digits`
  places: `"P = 0.070, Fisher's exact test"`.
- Smaller values print as an inequality:
  `"P < 0.001, Fisher's exact test"`.
- `NA` stays `NA`; the test name is not attached to a missing value.
- With `test = NULL` (the default) the output is exactly as before, so
  existing tables do not change.

## Pitfalls

- **Never type the test name.** `test = "Fisher exact"` written by hand
  reintroduces the original error. Use `res$method`.
- **`test` is recycled.** One name for many P values is fine; for a
  table of mixed tests pass one name per row.
- **The separator is a comma.** If a journal wants parentheses, wrap the
  output rather than editing the test string, so the name stays
  verbatim.
