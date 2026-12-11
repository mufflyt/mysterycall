# Check that what is reported still matches what the plan names

[`mysterycall_gate_sap()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md)
stops the analysis from fitting a formula the plan does not name. Three
other things can still drift between the plan, the analysis code, and
the manuscript, and none of them shows up in a model summary:

## Usage

``` r
mysterycall_estimand_drift(
  sap,
  source = NULL,
  manuscript = NULL,
  derived = NULL,
  sap_symbol = "SAP",
  scale_labels = c(OR = "odds ratio", IRR = "incidence rate ratio", RR = "risk ratio", HR
    = "hazard ratio")
)
```

## Arguments

- sap:

  The plan: a list from
  [`mysterycall_read_sap()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md)
  or a path to a lock file. Each prespecified analysis `<a>` is
  recognised by an `<a>_estimand` entry; `<a>_scale`, `<a>_family` and
  `<a>_subset` are read when present.

- source:

  Character vector of paths to the analysis code (`.R`, `.Rmd`, `.qmd`),
  or `NULL` to skip the code checks. An analysis counts as read when the
  code indexes the plan object by any of its keys, as in
  `SAP[["primary_scale"]]`.

- manuscript:

  Character vector of paths to manuscript text (`.md`, `.txt`, `.qmd`),
  or `NULL` to skip the label check.

- derived:

  Optional declared derived quantities: a data frame (or path to a CSV)
  with at least a `scale` column. A derived quantity is a reading of a
  prespecified model that the plan does not name as its own analysis
  (for example one arm's main effect from an interaction model).
  Declaring it is what separates it from an unplanned comparison, which
  would look identical; its scale then counts as planned.

- sap_symbol:

  Name of the object that holds the plan in the analysis code. Default
  `"SAP"`.

- scale_labels:

  Named character vector mapping the abbreviations a manuscript prints
  to the scale names the plan uses. Default `OR`, `IRR`, `RR`, `HR`. A
  label is recognised only when followed by a number, as in
  `"IRR 1.42"`, `"OR = 0.81"` or `"HR [2.1]"`, and is matched case
  sensitively, so the word "or" is never read as an odds ratio.

## Value

A data frame with one row per finding and columns `severity`
(`"orphaned estimand"`, `"hard-coded scale"`, or `"scale drift"`),
`item`, and `detail`. Zero rows means no drift. Attributes `plan` (one
row per prespecified analysis), `manuscript` (every label found) and
`derived` carry the inputs, so a report can show what was compared.

## Details

- **Scale drift**: the plan says an effect is reported as an incidence
  rate ratio, and the manuscript prints `"OR 1.31"` beside it. Both
  numbers are `exp(beta)`; only the label differs, and the label is
  prose.

- **Hard-coded scale**: a reporting frame in the code names its scale as
  a string literal (`scale = "odds ratio"`) instead of reading it from
  the plan, so the two can disagree without anything noticing.

- **Orphaned estimand**: the plan names an analysis that the code never
  reads, so the plan describes a larger study than the one reported.

This reads declarations only. It fits nothing and needs no study data,
so it can run in continuous integration.

## See also

[`mysterycall_gate_sap()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md)

## Examples

``` r
sap <- list(primary_estimand = "arm:insurance",
            primary_scale = "incidence rate ratio")
code <- tempfile(fileext = ".R")
writeLines('scale <- SAP[["primary_scale"]]', code)
ms <- tempfile(fileext = ".md")
writeLines("The interaction was OR 1.31 (95% CI 1.02 to 1.68).", ms)
mysterycall_estimand_drift(sap, source = code, manuscript = ms)
#>      severity    item
#> 1 scale drift OR 1.31
#>                                                                                                                                     detail
#> 1 The manuscript reports on the odds ratio scale; no prespecified or declared-derived analysis uses it. Plan scales: incidence rate ratio.
```
