# Check that every quotation in a STROBE checklist occurs in the manuscript

Extracts each passage between curly or straight double quotes in the
checklist and searches for it in the manuscript, both with tracked
changes accepted and with quotes, dashes and whitespace normalised.
Catches a checklist that still quotes text the revision removed.

## Usage

``` r
mysterycall_audit_strobe_quotes(
  checklist_docx,
  manuscript_docx,
  min_chars = 15L
)
```

## Arguments

- checklist_docx, manuscript_docx:

  Paths to .docx (or text) files.

- min_chars:

  Ignore quoted passages shorter than this (labels like "yes"). Default
  `15`.

## Value

Data frame with `quote` and `found`; `attr(, "all_ok")` is `TRUE` when
every quote is found, `FALSE` when any is missing, and `NA` (with a
warning) when no quoted passage was extracted at all, since an empty
audit checks nothing.

## See also

Other verification:
[`mysterycall_agrees_at_precision()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_agrees_at_precision.md),
[`mysterycall_check_ratio_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_ratio_ci.md),
[`mysterycall_verify_documents()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_documents.md)

## Examples

``` r
if (FALSE) { # \dontrun{
mysterycall_audit_strobe_quotes("STROBE_checklist.docx", "manuscript.docx")
} # }
```
