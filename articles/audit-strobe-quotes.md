# Keeping the STROBE Checklist in Step with the Manuscript

## The problem: a checklist quoting text the revision removed

STROBE checklists are usually filled in by quoting the manuscript: item
12a, “Statistical methods”, page 8, “Wait times were modelled with
negative binomial mixed models”. In a journal revision the Methods
paragraph was rewritten and the checklist was not. It still quoted
sentences that no longer existed, which a reviewer read as carelessness
about the whole submission.

[`mysterycall_audit_strobe_quotes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_audit_strobe_quotes.md)
pulls every passage between double quotes (straight or curly) from the
checklist and searches the manuscript for it.

## A runnable example

The function reads .docx files (with tracked changes accepted) or plain
text. Plain text keeps this example small:

``` r

dir <- tempfile("strobe"); dir.create(dir)
checklist <- file.path(dir, "checklist.txt")
manuscript <- file.path(dir, "manuscript.txt")
writeLines(c(
  "4 Study design: \"We conducted a cross-sectional audit study\"",
  "12a Statistical methods: \"Wait times were modelled with Poisson regression\"",
  "13 Participants: \"Of 116 physicians sampled, 98 were reached\"",
  "Reported: \"yes\""
), checklist)
writeLines(c(
  "We conducted a cross-sectional audit study of gynecologic oncologists.",
  "Wait times were modelled with negative binomial mixed models.",
  "Of 116 physicians sampled, 98 were reached."
), manuscript)
```

``` r

res <- mysterycall_audit_strobe_quotes(checklist, manuscript)
res
#>                                              quote found
#> 1       We conducted a cross-sectional audit study  TRUE
#> 2 Wait times were modelled with Poisson regression FALSE
#> 3       Of 116 physicians sampled, 98 were reached  TRUE
attr(res, "all_ok")
#> [1] FALSE
```

## How to read the output

- One row per distinct quoted passage of at least `min_chars` characters
  (default 15), so labels such as “yes” are skipped.
- `found = FALSE` marks a quotation that is not in the manuscript. Here
  the Methods sentence changed from Poisson to negative binomial and the
  checklist was not updated.
- The study-design quotation is found even though it is only the start
  of the manuscript sentence: the search is for the quoted passage, not
  a whole sentence.
- `attr(res, "all_ok")` is one flag for a pre-submission script.

## Pitfalls

- **Matching is exact after normalisation.** Curly versus straight
  quotes, en or em dashes versus hyphens, non-breaking spaces and runs
  of whitespace are normalised; any other edit (a changed word, a
  citation number) makes the quote “not found”. That is the point, but
  it means abbreviated quotations with “…” will not match; quote whole
  phrases.
- **Line breaks inside the manuscript are joined** before searching, so
  a sentence split across paragraphs in the source still matches.
- **Curly quotes are recognised in .docx checklists only.** A .docx is
  normalised before quotations are extracted; a plain-text checklist is
  not, so passages wrapped in curly quotes there are silently skipped.
  Use straight quotes in text checklists, or audit the .docx.
- **A quote may not span a line break in the checklist**; one quoted
  passage per line or table cell.
- **Tracked changes are accepted** in .docx input, so a sentence deleted
  in review is already gone when the audit runs.
