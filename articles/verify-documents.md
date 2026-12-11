# One Number, Every Document

## The problem: numbers disagreeing across documents

In a journal revision the abstract reported an incidence rate ratio of
1.30, Table 2 reported 1.30, and the supplement reported 1.28: the
supplement had been regenerated from an earlier model before a data
correction. Every file looked plausible on its own. Only reading them
side by side showed the disagreement, and the reviewer did that before
the authors did.

[`mysterycall_verify_documents()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_documents.md)
runs two checks per claim:

- **found**: the claim’s regular expression occurs in the named document
  (.docx files are read with tracked changes accepted; .txt and .md as
  is).
- **agrees**: the printed value equals the analysis value at the printed
  precision, via
  [`mysterycall_agrees_at_precision()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_agrees_at_precision.md).

## A runnable example

Three small documents, one of them stale:

``` r

dir <- tempfile("docs"); dir.create(dir)
docs <- c(manuscript = file.path(dir, "manuscript.txt"),
          table2     = file.path(dir, "table2.txt"),
          supplement = file.path(dir, "supplement.txt"))
writeLines("Medicaid callers waited longer (IRR 1.30; 95% CI 1.10 to 1.53).",
           docs[["manuscript"]])
writeLines("Insurance (Medicaid vs BCBS)  IRR 1.30  P = 0.002", docs[["table2"]])
writeLines("Primary model: IRR 1.28 (95% CI 1.08 to 1.51).", docs[["supplement"]])
```

One row per (number, document). `value` comes from the current model:

``` r

irr <- 1.2971
claims <- data.frame(
  id       = c("irr_ms", "irr_t2", "irr_supp"),
  printed  = "1.30",
  value    = irr,
  document = c("manuscript", "table2", "supplement"),
  pattern  = "IRR 1\\.30"
)
res <- mysterycall_verify_documents(claims, docs)
res[, c("id", "document", "found", "agrees", "ok")]
#>         id   document found agrees    ok
#> 1   irr_ms manuscript  TRUE   TRUE  TRUE
#> 2   irr_t2     table2  TRUE   TRUE  TRUE
#> 3 irr_supp supplement FALSE   TRUE FALSE
attr(res, "all_ok")
#> [1] FALSE
```

## How to read the output

- `found = FALSE` for the supplement: the text “IRR 1.30” is not there,
  because that file says 1.28.
- `agrees` compares `printed` with `value`; it is `TRUE` on every row
  here, because the claim table says 1.30. A printed `"1.28"` with
  `value = 1.2971` would give `agrees = FALSE`.
- `ok` requires both (a claim with `pattern = NA` skips the search).
- `attr(res, "all_ok")` is a single flag for a pre-submission script:
  `stopifnot(attr(res, "all_ok"))`.

## Pitfalls

- **Write patterns with straight quotes and `-`.** Curly quotes, en and
  em dashes, the minus sign and non-breaking spaces in the documents are
  normalised before searching, so a pattern typed with them would never
  match.
- **Escape the decimal point.** `"IRR 1.30"` as a regex also matches
  “IRR 1x30”; use `"IRR 1\\.30"`.
- **`value` must come from the analysis object**, not be typed. Typing
  it turns the check into a comparison of two hand-copied numbers.
- **Tracked changes are accepted** when reading .docx: a number deleted
  in review no longer counts as present.
