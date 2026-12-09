# Simple effects with a multiplicity adjustment across the whole family

Contrasts the levels of `specs` within each level of `by` (for example,
Medicaid versus commercial within each clinical scenario) and adjusts
the P values across **all** of those contrasts together.

## Usage

``` r
mysterycall_simple_effects(
  model,
  specs,
  by,
  adjust = "bonferroni",
  type = "response",
  method = "revpairwise"
)
```

## Arguments

- model:

  A fitted model supported by emmeans (for example glmmTMB).

- specs:

  Character. The factor whose levels are contrasted.

- by:

  Character. The factor within whose levels the contrasts are made.

- adjust:

  Character. Any method accepted by
  [`stats::p.adjust()`](https://rdrr.io/r/stats/p.adjust.html).

- type:

  Passed to emmeans; `"response"` gives ratios for log-link models.

- method:

  Contrast method passed to
  [`emmeans::contrast()`](https://rvlenth.github.io/emmeans/reference/contrast.html).

## Value

A data frame with one row per contrast: `by` level, `contrast`,
`estimate` (a ratio when `type = "response"` on a log or logit link),
`lower_ci`/`upper_ci` (unadjusted 95%), `lower_ci_adj`/`upper_ci_adj`
(adjusted for the family), `p_raw`, `p_adjusted`, `family_size`,
`adjust`.

## Details

`emmeans::contrast(..., by = "scenario", adjust = "bonferroni")` adjusts
within each `by` group. When each group holds a single contrast, the
multiplier is 1 and nothing is adjusted, although the output still reads
"Bonferroni". This function always adjusts over the full family and
reports the raw and adjusted P values side by side, so a label cannot
claim an adjustment that did not happen.

## Examples

``` r
if (FALSE) { # \dontrun{
fit <- glmmTMB::glmmTMB(days ~ insurance * scenario + (1 | npi),
                        data = calls, family = glmmTMB::nbinom2)
mysterycall_simple_effects(fit, specs = "insurance", by = "scenario")
} # }
```
