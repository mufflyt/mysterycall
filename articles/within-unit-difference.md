# Each Office as Its Own Control: Paired Within-Unit Differences

## The claim reviewers ask you to back up

A mystery-caller study that calls every physician once as a Medicaid
patient and once as a commercially insured patient can say that each
office serves as its own control. Stable office traits (a long waiting
list, a small practice, a busy region) affect both calls equally, so
they cancel in the difference.

A mixed model with a physician random intercept uses that structure, but
it does not *show* it. Reviewers often ask for the plain version: for
each physician, the Medicaid wait minus the commercial wait, and the
average of those differences.
[`mysterycall_within_unit_difference()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_within_unit_difference.md)
computes exactly that, with three tests and the unit-level pairs kept
for inspection.

## A simulated study

Forty physicians, each called under both arms in up to three clinical
scenarios. Not every call produced an offer, and a few cells were called
twice.

``` r

set.seed(2026)
n_phys <- 40
scenarios <- c("Prolapse", "Incontinence", "Bladder pain")
d <- expand.grid(npi = seq_len(n_phys), scenario = scenarios,
                 insurance = c("Medicaid", "BCBS"), stringsAsFactors = FALSE)
office <- stats::rnorm(n_phys, 0, 0.5)              # stable office effect
penalty <- ifelse(d$insurance == "Medicaid" & d$scenario == "Prolapse", 0.3, 0)
d$days <- stats::rnbinom(nrow(d), size = 4,
                         mu = exp(3.4 + office[d$npi] + penalty))
d <- d[stats::runif(nrow(d)) > 0.35, ]              # calls without an offer
d <- rbind(d, d[sample(nrow(d), 6), ])              # a few repeat calls
nrow(d)
#> [1] 155
```

## Paired differences by scenario

``` r

res <- mysterycall_within_unit_difference(
  d, outcome = "days", arm_col = "insurance", unit_col = "npi",
  arms = c("Medicaid", "BCBS"), by = "scenario")
res
#>        stratum n_units mean_treatment mean_reference mean_diff    conf_low
#> 1 Bladder pain      14       34.00000       41.14286 -7.142857 -22.1169373
#> 2 Incontinence      13       27.61538       26.00000  1.615385  -5.7878882
#> 3     Prolapse      17       37.47059       25.29412 12.176471   0.2532361
#> 4      overall      29       34.30460       32.66667  1.637931  -7.0137415
#>   conf_high        p_t p_wilcoxon    p_sign
#> 1  7.831223 0.32155481 0.41387061 0.4239502
#> 2  9.018657 0.64302860 0.75271381 1.0000000
#> 3 24.099705 0.04585376 0.07574522 0.3323059
#> 4 10.289604 0.70109397 0.58866633 0.7110711
```

Each row reads as follows.

- `n_units`: physicians with at least one offer in *both* arms in that
  scenario. A physician who was offered an appointment only as a
  commercial caller contributes nothing to a paired contrast, so this is
  usually well below the number of physicians called. Report it: it is
  the honest sample size for the claim.
- `mean_diff`: the average Medicaid minus commercial difference, in the
  units of the outcome (here, days), with a t interval in `conf_low` and
  `conf_high`.
- `p_t`, `p_wilcoxon`, `p_sign`: a one-sample t test, a signed-rank
  test, and an exact sign test of a zero difference. Wait times are
  skewed and a few long waits can drive the mean; when the t test and
  the sign test disagree, a handful of physicians is carrying the
  result, and the text should say so.

## Two rules the function enforces

**Repeat calls are averaged before differencing.** If a cell was called
twice, both calls are averaged into one value, so a repeat attempt
cannot enter the pair twice and quietly give that physician extra
weight.

``` r

pairs <- attr(res, "pairs")
head(pairs)
#>   unit      stratum value_treatment value_reference diff
#> 1   11 Bladder pain              13              36  -23
#> 2   12 Bladder pain              57              20   37
#> 3   12 Incontinence              29              25    4
#> 4   12     Prolapse              52              18   34
#> 5   13     Prolapse              39              14   25
#> 6   14     Prolapse              25              26   -1
```

**The overall row counts each physician once.** A physician paired in
all three scenarios would otherwise contribute three differences to a
pooled mean, and a physician paired in one scenario would contribute
one. The `overall` row first averages each physician’s scenario
differences, then tests those per-physician values.

``` r

per_phys <- tapply(pairs$diff, pairs$unit, mean)
c(n = length(per_phys), mean = mean(per_phys))
#>         n      mean 
#> 29.000000  1.637931
res[res$stratum == "overall", c("n_units", "mean_diff", "p_t")]
#>   n_units mean_diff      p_t
#> 4      29  1.637931 0.701094
```

## Without strata

Leave `by` out to get a single paired comparison across all calls.

``` r

mysterycall_within_unit_difference(d, "days", "insurance", "npi",
                                   arms = c("Medicaid", "BCBS"))
#>   stratum n_units mean_treatment mean_reference mean_diff  conf_low conf_high
#> 1 overall      34       36.22549       30.56863  5.656863 -2.096237  13.40996
#>         p_t p_wilcoxon     p_sign
#> 1 0.1471836   0.133382 0.08014331
```

## How this relates to the model

The paired difference is descriptive and model-free; the
random-intercept model is the primary analysis. They answer the same
question in different units (days versus a rate ratio), and they should
point the same way. If the model finds an effect in one scenario and the
paired difference in that scenario is near zero, look at `n_units`
first: the paired analysis may rest on very few physicians, which is
itself worth reporting.

When tests are `NA`, the stratum has fewer than three pairs or no
variation, and no test is meaningful.
