# Check that printed numbers appear in every document and match the analysis

Two independent checks per claim. **Found**: the claim's regular
expression occurs in the named document's text (for .docx, with tracked
changes accepted). **Agrees**: the printed value equals the analysis
value at the printed precision
([`mysterycall_agrees_at_precision()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_agrees_at_precision.md)).
Run it on the abstract, manuscript, tables and supplements together so a
supplement built from an older model run is caught before submission.

## Usage

``` r
mysterycall_verify_documents(claims, documents)
```

## Arguments

- claims:

  Data frame with columns `id`, `printed` (character), `value` (numeric,
  from the analysis), `document` (a name in `documents`) and `pattern`
  (a regular expression, perl syntax, or `NA` to skip the search). Curly
  quotes and dashes are normalised in the text before searching, so
  write patterns with straight quotes and `-`.

- documents:

  Named character vector of file paths (.docx, .md, .txt).

## Value

`claims` with logical columns `found`, `agrees` and `ok`.
`attr(result, "all_ok")` is `TRUE` only when every row passes (and
`TRUE` for a zero-row `claims`, which returns zero rows).

## See also

Other verification:
[`mysterycall_agrees_at_precision()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_agrees_at_precision.md),
[`mysterycall_audit_strobe_quotes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_audit_strobe_quotes.md),
[`mysterycall_check_ratio_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_ratio_ci.md)

## Examples

``` r
f <- tempfile(fileext = ".txt")
writeLines("Medicaid callers waited longer (IRR 1.30; 95% CI 1.10-1.53).", f)
claims <- data.frame(id = "irr", printed = "1.30", value = 1.2971,
                     document = "ms", pattern = "IRR 1\\.30")
mysterycall_verify_documents(claims, c(ms = f))
#>    id printed  value document    pattern found agrees   ok
#> 1 irr    1.30 1.2971       ms IRR 1\\.30  TRUE   TRUE TRUE
```
