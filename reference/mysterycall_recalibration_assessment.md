# Recalibration Assessment for Fitted Models

Assesses the calibration of predicted values against observed outcomes
by fitting a calibration curve and returning the calibration intercept
and slope.

## Usage

``` r
mysterycall_recalibration_assessment(
  observed,
  predicted,
  family = c("binomial", "poisson"),
  plot = TRUE,
  basis = c("apparent", "held_out", "external")
)
```

## Arguments

- observed:

  Numeric vector of actual observed outcomes.

- predicted:

  Numeric vector of predicted values/probabilities from the model.

- family:

  Character. Outcome distribution: `"binomial"` or `"poisson"`. Default
  is `"binomial"`. Any other value is an error. For `"binomial"`,
  `observed` must contain only 0/1 (or `TRUE`/`FALSE`) values.

- plot:

  Logical. If TRUE, returns a calibration plot. Default is TRUE.

- basis:

  Character. Where `predicted` came from relative to the data the model
  was fitted on: `"apparent"` (scored on the fitting data), `"held_out"`
  (a test split or cross-validation fold) or `"external"` (a separate
  dataset). Default `"apparent"`, which triggers a warning: a
  maximum-likelihood GLM scored on its own fitting data has calibration
  intercept 0 and slope 1 by construction, so the result says nothing
  about calibration.

## Value

A list containing the calibration intercept, slope, `basis`, and
optionally a ggplot2 calibration curve.
