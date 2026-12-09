# Does a printed number agree with the computed value at its printed precision?

`"0.18"` agrees with `0.1812`; `"<.001"` and `"< 0.001"` agree with any
value below 0.001. Vectorised.

## Usage

``` r
mysterycall_agrees_at_precision(printed, value)
```

## Arguments

- printed:

  Character vector of numbers as printed in a document.

- value:

  Numeric vector of values from the analysis.

## Value

Logical vector; `NA` where `value` is `NA`.

## See also

Other verification:
[`mysterycall_audit_strobe_quotes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_audit_strobe_quotes.md),
[`mysterycall_check_ratio_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_ratio_ci.md),
[`mysterycall_verify_documents()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_documents.md)

## Examples

``` r
mysterycall_agrees_at_precision(c("0.18", "<.001", "1.30"), c(0.1812, 0.0002, 1.2949))
#> [1]  TRUE  TRUE FALSE
```
