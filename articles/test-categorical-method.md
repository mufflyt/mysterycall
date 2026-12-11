# Which Test Ran? Chi-Square, Fisher, and the Auto Switch

## The problem: a chi-square reported where Fisher was planned

The statistical analysis plan said “Fisher’s exact test for referral
rates”. The manuscript reported a chi-square statistic. The code had
called a chi-square test directly, and in another table the default
`"auto"` method had switched to Fisher for small cells, but the prose
still said chi-square. Three sources (plan, code, prose) each named a
different test.

[`mysterycall_test_categorical()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_test_categorical.md)
returns three fields that settle it:

- `method`: the test that actually produced `p_value`.
- `method_requested`: what you asked for (`"auto"`, `"chisq"`,
  `"fisher"`).
- `auto_switched`: `TRUE` when `"auto"` moved to an exact test because
  an expected count fell below `min_expected`.

## A runnable example

Large cells: `"auto"` keeps chi-square.

``` r

big <- data.frame(
  offered = c(rep("yes", 30), rep("no", 10), rep("yes", 18), rep("no", 22)),
  payer   = rep(c("commercial", "medicaid"), each = 40))
r1 <- mysterycall_test_categorical(big, "offered", "payer")
r1[c("method", "method_requested", "auto_switched")]
#> $method
#> [1] "Pearson's chi-squared (Yates' correction)"
#> 
#> $method_requested
#> [1] "auto"
#> 
#> $auto_switched
#> [1] FALSE
```

Rare event: an expected count below 5, so `"auto"` switches.

``` r

small <- data.frame(
  referral = c(rep("yes", 1), rep("no", 29), rep("yes", 6), rep("no", 24)),
  payer    = rep(c("commercial", "medicaid"), each = 30))
r2 <- mysterycall_test_categorical(small, "referral", "payer")
r2[c("method", "method_requested", "auto_switched", "min_expected")]
#> $method
#> [1] "Fisher's exact test"
#> 
#> $method_requested
#> [1] "auto"
#> 
#> $auto_switched
#> [1] TRUE
#> 
#> $min_expected
#> [1] 3.5
```

When the plan names Fisher, request it, and the result says so whatever
the cell counts:

``` r

r3 <- mysterycall_test_categorical(big, "offered", "payer", method = "fisher")
r3[c("method", "method_requested", "auto_switched")]
#> $method
#> [1] "Fisher's exact test"
#> 
#> $method_requested
#> [1] "fisher"
#> 
#> $auto_switched
#> [1] FALSE
mysterycall_format_p(r3$p_value, name = "P", test = r3$method)
#> [1] "P = 0.012, Fisher's exact test"
```

## How to read the output

- Report `method`, never `method_requested`. They differ exactly when
  `auto_switched` is `TRUE`.
- `auto_switched` is only ever `TRUE` for `method = "auto"`; a forced
  `"fisher"` is not a switch.
- `min_expected` shows the smallest expected count, the number that
  decided the switch.
- For tables larger than 2x2 the exact test is Fisher-Freeman-Halton,
  and the label says “(simulated)” if an exact computation was
  infeasible.

## Pitfalls

- **Match the plan.** If the protocol pre-specifies Fisher, pass
  `method = "fisher"`; `"auto"` is a data-driven choice a reviewer may
  question.
- **One sentence, one object.** Feed `res$method` to
  `mysterycall_format_p(test = )` so the name cannot drift.
- **Yates’ correction** is on by default for 2x2 chi-square and the
  label says so; set `correct = FALSE` if the plan says uncorrected.
