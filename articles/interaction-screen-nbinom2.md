# Screening Interactions with a Count Model

## The problem: a Gaussian screen described as a count model

The primary analysis of a mystery-caller study models business days with
a negative binomial GLMM. In one revision the exploratory interaction
screen, however, used the package default: linear mixed models on the
raw day counts. The Methods described “negative binomial models
throughout”. A reviewer asked which model produced the screening P
values, and nobody could say from the output alone.

`family = "nbinom2"` fits each pair with
`glmmTMB::glmmTMB(family = nbinom2)` and tests the interaction by a
likelihood-ratio test against the additive model. The family is stored
in `attr(result, "family")`, so the write-up can quote the object rather
than memory.

## A runnable example

Every factor column other than the outcome and the random effect is a
candidate. Keep the candidate set small: each pair costs two model fits.

``` r

set.seed(7)
n <- 240
calls <- data.frame(
  npi       = rep(sprintf("P%02d", 1:40), each = 6),
  insurance = factor(rep(c("BCBS", "Medicaid"), n / 2)),
  scenario  = factor(rep(rep(c("A", "B", "C"), each = 2), 40)),
  region    = factor(rep(c("East", "West"), each = n / 2))
)
mu <- 15 * ifelse(calls$insurance == "Medicaid", 1.4, 1) *
  ifelse(calls$insurance == "Medicaid" & calls$scenario == "C", 2, 1)
calls$business_days_until_appointment <- stats::rnbinom(n, mu = mu, size = 5)
```

``` r

res <- mysterycall_interaction_screen(calls, random_effect = "npi",
                                      family = "nbinom2", output_dir = NA)
res$aic_results
#> # A tibble: 3 × 2
#>   Interaction            AIC
#>   <chr>                <dbl>
#> 1 insurance * scenario 1754.
#> 2 insurance * region   1800.
#> 3 scenario * region    1831.
res$interaction_results
#> # A tibble: 1 × 2
#>   Interaction           P_Value
#>   <chr>                   <dbl>
#> 1 insurance * scenario 0.000885
attr(res, "family")
#> [1] "negative binomial (NB2) GLMMs (glmmTMB), likelihood-ratio tests"
res$sentence
#> [1] "The interaction with the lowest AIC was insurance * scenario (AIC=1754.30). Pairs were screened with negative binomial (NB2) GLMMs (glmmTMB), likelihood-ratio tests."
```

## How to read the output

- `n_pairs_tested` is the number of pairs screened (three here:
  insurance with scenario, insurance with region, scenario with region).
- `interaction_results` keeps only pairs with P at or below `alpha`. The
  P is the likelihood-ratio test of the interaction model against the
  additive model, one test per pair, whatever the number of levels.
- `aic_results` lists every converged interaction model by AIC.
- `attr(res, "family")` names the model and test. Paste it into Methods.
- The sentence for `family = "nbinom2"` ends with “Pairs were screened
  with negative binomial (NB2) GLMMs”.

## Pitfalls

- **It is a screen, not a confirmatory test.** With many pairs, set
  `p_adjust_method` (for example `"BH"`); the adjusted column is then
  used for filtering against `alpha`.
- **Only factor columns are candidates.** Character columns are ignored,
  so convert the variables you mean to screen with
  [`factor()`](https://rdrr.io/r/base/factor.html) and drop the rest.
- **`max_pairs` samples pairs** (with a fixed seed) when there are more
  pairs than the cap. Report the number actually tested.
- **Failed fits are messaged, not fatal.** A pair whose model fails to
  converge is reported via
  [`message()`](https://rdrr.io/r/base/message.html) and is absent from
  both tables.
- **`output_dir = NA`** skips writing the CSV; the default writes to a
  temp directory.
