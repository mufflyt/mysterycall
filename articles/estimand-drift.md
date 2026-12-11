# Estimand Drift Between Plan, Code, and Manuscript

## The problem

[`mysterycall_gate_sap()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md)
stops the code from fitting a model the plan does not name. Three things
can still drift between the plan, the code, and the manuscript, and none
of them is visible in a model summary:

- **Scale drift.** The plan says an effect is reported as an incidence
  rate ratio, and the manuscript prints “OR 1.31” beside it. Both are
  `exp(beta)`; only the label differs, and the label is prose.
- **Hard-coded scale.** A reporting frame writes `scale = "odds ratio"`
  as a literal instead of reading it from the plan.
- **Orphaned estimand.** The plan names an analysis that the code never
  reads, so the plan describes a larger study than the one reported.

## The function

[`mysterycall_estimand_drift()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_estimand_drift.md)
reads declarations only. It fits nothing and needs no study data, so it
can run in continuous integration.

``` r

sap <- list(
  waittime_estimand = "arm:insurance",
  waittime_scale    = "incidence rate ratio",
  offer_estimand    = "arm",
  offer_scale       = "odds ratio",
  sensitivity_estimand = "arm",
  sensitivity_scale    = "odds ratio"
)

code <- tempfile(fileext = ".R")
writeLines(c(
  'wait_tab  <- report(fit_wait,  scale = SAP[["waittime_scale"]])',
  'offer_tab <- report(fit_offer, scale = "odds ratio")',
  'offer_n   <- SAP[["offer_estimand"]]'
), code)

ms <- tempfile(fileext = ".md")
writeLines(c(
  "Offers were less likely under Medicaid (OR 0.42, 95% CI 0.30 to 0.58).",
  "Among offers, the interaction was HR = 1.31."
), ms)

drift <- mysterycall_estimand_drift(sap, source = code, manuscript = ms)
drift
#>            severity        item
#> 1 orphaned estimand sensitivity
#> 2  hard-coded scale  odds ratio
#> 3       scale drift     HR 1.31
#>                                                                                                                                                   detail
#> 1                                                                           The plan names this analysis; the analysis code never reads any of its keys.
#> 2                                                                      A reporting frame names a scale as a literal instead of reading it from the plan.
#> 3 The manuscript reports on the hazard ratio scale; no prespecified or declared-derived analysis uses it. Plan scales: incidence rate ratio; odds ratio.
```

## Reading the output

Each row is one finding:

- `sensitivity` is an **orphaned estimand**: the plan names it, and the
  code never indexes `SAP` by any of its keys.
- `"odds ratio"` is a **hard-coded scale**: the offer table names its
  scale as a literal.
- `HR 1.31` is **scale drift**: no planned analysis is reported as a
  hazard ratio. The wait-time interaction should have been printed as an
  IRR.

The `OR 0.42` line is not flagged, because a planned analysis does use
the odds ratio scale. Zero rows means no drift. The inputs are attached
as attributes so a report can show what was compared:

``` r

attr(drift, "plan")
#>      analysis      estimand                scale family subset
#> 1    waittime arm:insurance incidence rate ratio   <NA>   <NA>
#> 2       offer           arm           odds ratio   <NA>   <NA>
#> 3 sensitivity           arm           odds ratio   <NA>   <NA>
attr(drift, "manuscript")
#>   label value reported_scale
#> 1    OR  0.42     odds ratio
#> 2    HR  1.31   hazard ratio
```

## Declared derived quantities

Some reported numbers are legitimate readings of a planned model that
the plan does not name, such as one arm’s main effect from an
interaction model. Declare them; their scale then counts as planned:

``` r

derived <- data.frame(reported_as = "Interaction, alternate scale",
                      scale = "hazard ratio")
mysterycall_estimand_drift(sap, manuscript = ms, derived = derived)
#> [1] severity item     detail  
#> <0 rows> (or 0-length row.names)
```

Declaring is what separates a planned reading from an unplanned
comparison, which would otherwise look identical.

## Pitfalls

- Labels are recognised only when followed by a number (`"IRR 1.42"`,
  `"OR = 0.81"`, `"HR [2.1]"`) and matched case sensitively, so the
  English word “or” is never read as an odds ratio.
- If the code keeps the plan in an object not called `SAP`, pass
  `sap_symbol`.
- A code path that reads the plan through a helper function rather than
  `SAP[["..."]]` will look orphaned. Index the plan directly where the
  value is used.
