# Simple Effects with a Real Multiplicity Adjustment

## The problem: a Bonferroni adjustment that did nothing

A journal revision reported “Medicaid versus commercial within each of
six scenarios, Bonferroni adjusted”. The code was

``` r

emmeans::contrast(emm, method = "revpairwise", by = "scenario",
                  adjust = "bonferroni")
```

emmeans applies the adjustment **within each `by` group**. Each scenario
held exactly one contrast (two insurance arms), so the Bonferroni
multiplier was 1 and every “adjusted” P value equalled the raw one. The
output still said “P value adjustment: bonferroni”. The reviewer caught
it; the code did not.

[`mysterycall_simple_effects()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_simple_effects.md)
always adjusts over the full family of contrasts (here six) and returns
`p_raw` and `p_adjusted` next to each other, so the two columns can be
compared at a glance.

## A runnable example

Simulated waits for 60 physicians, each called under both insurance arms
in three scenarios. A negative binomial model with a physician
intercept:

``` r

set.seed(42)
calls <- expand.grid(npi = sprintf("P%02d", 1:60),
                     insurance = c("BCBS", "Medicaid"),
                     scenario = c("A", "B", "C"),
                     stringsAsFactors = TRUE)
mu <- 20 * ifelse(calls$insurance == "Medicaid", 1.25, 1) *
  c(A = 1, B = 1.2, C = 0.9)[as.character(calls$scenario)]
calls$days <- stats::rnbinom(nrow(calls), mu = mu, size = 8)

fit <- glmmTMB::glmmTMB(days ~ insurance * scenario + (1 | npi),
                        data = calls, family = glmmTMB::nbinom2)
```

``` r

se <- mysterycall_simple_effects(fit, specs = "insurance", by = "scenario")
se[, c("scenario", "contrast", "estimate", "p_raw", "p_adjusted", "family_size")]
#>   scenario        contrast estimate        p_raw   p_adjusted family_size
#> 1        A Medicaid / BCBS 1.070261 0.3850636892 1.0000000000           3
#> 2        B Medicaid / BCBS 1.338710 0.0001300187 0.0003900562           3
#> 3        C Medicaid / BCBS 1.282913 0.0015459109 0.0046377328           3
```

## How to read the output

- `estimate` is a ratio (here the incidence rate ratio, Medicaid over
  BCBS) because the default `type = "response"` back-transforms the log
  link.
- `family_size` is the number of contrasts the adjustment covers. It
  should equal the number of rows. If you expected six and see one, the
  adjustment is not doing what you think.
- For Bonferroni, `p_adjusted` is `min(1, p_raw * family_size)`:

``` r

all.equal(se$p_adjusted, pmin(1, se$p_raw * se$family_size))
#> [1] TRUE
```

- `lower_ci_adj` / `upper_ci_adj` are the family-wise intervals; report
  them with the adjusted P so interval and P tell the same story.

Compare with what the per-group adjustment would have printed:

``` r

emm <- emmeans::emmeans(fit, specs = "insurance", by = "scenario")
per_group <- summary(emmeans::contrast(emm, method = "revpairwise",
                                       adjust = "bonferroni"))
data.frame(scenario = per_group$scenario,
           emmeans_bonferroni = per_group$p.value,
           family_bonferroni = se$p_adjusted)
#>   scenario emmeans_bonferroni family_bonferroni
#> 1        A       0.3850636892      1.0000000000
#> 2        B       0.0001300187      0.0003900562
#> 3        C       0.0015459109      0.0046377328
```

The first column equals `p_raw`: the label said Bonferroni, the numbers
did not.

## Pitfalls

- **Choose the family before looking at results.** The family is every
  contrast this call produces. If the manuscript reports a subset,
  adjust over the subset you pre-specified, not the full grid after the
  fact.
- **`adjust` must be a
  [`stats::p.adjust()`](https://rdrr.io/r/stats/p.adjust.html) method**
  (`"holm"`, `"BH"`, …). emmeans-only methods such as `"tukey"` are
  rejected on purpose, because the point is a transparent, reproducible
  adjustment.
- **Report both columns.** Printing only `p_adjusted` hides how much the
  adjustment cost; printing only `p_raw` under a “Bonferroni” heading is
  the original error.
