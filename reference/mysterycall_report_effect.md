# Report one model effect, with every number taken from the fitted model

Effect sizes typed into a manuscript by hand drift from the model that
produced them (an IRR typed as 0.336 when the model says 0.376), and a
confidence interval assembled from a different standard error, or from
`exp(SE)`, is simply wrong. This function takes the fitted model and a
term name, and nothing else numeric: the estimate, standard error, Wald
confidence interval and p-value all come from the same coefficient
table.

## Usage

``` r
mysterycall_report_effect(
  model,
  term,
  exponentiate = TRUE,
  conf_level = 0.95,
  digits = 2L,
  label = NULL,
  more = "longer",
  less = "shorter"
)
```

## Arguments

- model:

  A fitted `glm` (including
  [`MASS::glm.nb`](https://rdrr.io/pkg/MASS/man/glm.nb.html)), `lme4`
  `glmerMod` or `lmerMod`, or `glmmTMB` model, or a package model object
  that holds one in `$model` (for example
  [`mysterycall_nb_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_model.md)).
  Numbers are refused.

- term:

  Character. A coefficient name. An exact match is used when there is
  one; otherwise a single coefficient starting with `term` (for example
  `"insurance"` for `"insuranceMedicaid"`). No match, or more than one
  partial match, is an error.

- exponentiate:

  Logical. Report `exp(estimate)` and the exponentiated interval bounds.
  The standard error is always reported on the link scale, never
  exponentiated. An identity-link model cannot be exponentiated.

- conf_level:

  Confidence level for the Wald interval. Default `0.95`.

- digits:

  Decimal places in `text`. Default `2`.

- label:

  Effect label in `text`. Default `NULL` picks `"IRR"` for log links,
  `"OR"` for logit links, and `"Estimate"` otherwise.

- more, less:

  Words for an exponentiated effect above or below 1 in `relative`.
  Defaults `"longer"` and `"shorter"` suit wait times.

## Value

A one-row data frame with `term`, `label`, `estimate`, `std_error` (link
scale), `conf_low`, `conf_high`, `p_value`, `conf_level`, `text` (for
example `"IRR 1.46 (95% CI 1.21 to 1.76)"`) and `relative` (for example
`"46% longer"`; `NA` when not exponentiated). For `lmerMod`, which
reports no p-value, `p_value` is the two-sided normal (Wald) p.

## Examples

``` r
d <- data.frame(y = c(2, 3, 6, 8, 1, 9, 4, 7),
                arm = rep(c("BCBS", "Medicaid"), 4))
fit <- glm(y ~ arm, family = poisson(), data = d)
mysterycall_report_effect(fit, "armMedicaid")$text
#> [1] "IRR 2.08 (95% CI 1.07 to 4.03)"
```
