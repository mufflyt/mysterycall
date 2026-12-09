# Internal-consistency checks for a ratio, its confidence interval and P value

For a ratio estimated on the log scale, the estimate should sit at the
geometric midpoint of its interval, and the interval should exclude 1
exactly when P is below `alpha`. A failure usually means a number was
copied from a different model or rounded by hand.

## Usage

``` r
mysterycall_check_ratio_ci(
  est,
  lower,
  upper,
  p = NULL,
  tol = 0.015,
  alpha = 0.05
)
```

## Arguments

- est, lower, upper:

  Numeric vectors: ratio and confidence limits.

- p:

  Numeric vector of P values, or `NULL` to skip that check.

- tol:

  Allowed gap between `est` and `sqrt(lower * upper)` (rounding).

- alpha:

  Significance level matching the interval. Default `0.05`.

## Value

Data frame with `midpoint_ok` and `ci_p_ok` (`NA` when `p` is `NULL`).

## See also

Other verification:
[`mysterycall_agrees_at_precision()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_agrees_at_precision.md),
[`mysterycall_audit_strobe_quotes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_audit_strobe_quotes.md),
[`mysterycall_verify_documents()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_documents.md)

## Examples

``` r
mysterycall_check_ratio_ci(1.30, 1.10, 1.53, p = 0.002)
#>   est lower upper midpoint_ok ci_p_ok
#> 1 1.3   1.1  1.53        TRUE    TRUE
```
