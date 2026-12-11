# Monte Carlo power for a two-part (offer + conditional wait) design

Mystery-caller access studies almost always have a two-part outcome: a
binary "was any appointment offered?" measured on every call, and a wait
time (count of business days) defined **only** for the calls that
received an offer. Powering such a study means powering both parts
jointly – a single-outcome calculator understates the sample needed
because the wait model runs on the offered subset, not the full sample.

## Usage

``` r
mysterycall_twopart_power(
  n_total,
  offer_ref,
  offer_trt,
  wait_ref,
  wait_trt,
  phi,
  group_frac = 0.5,
  alpha = 0.05,
  n_sim = 500,
  seed = NULL
)
```

## Arguments

- n_total:

  Total calls. May be a vector to trace a power curve (one row per
  value).

- offer_ref, offer_trt:

  Probability of an offer in the reference / treatment group.

- wait_ref, wait_trt:

  Mean wait days (given an offer) in the reference / treatment group.

- phi:

  Negative-binomial dispersion (the `size`; variance is
  `mu + mu^2 / phi`).

- group_frac:

  Fraction of calls in the treatment group. Default `0.5`.

- alpha:

  Two-sided significance level. Default `0.05`.

- n_sim:

  Monte Carlo replicates per sample size. Default `500`.

- seed:

  Optional integer seed for reproducibility.

## Value

An object of class `"mysterycall_twopart_power"`: a list with `table` (a
tibble: `n_total`, `n_ref`, `n_trt`, `pow_offer`, `pow_wait`, `n_valid`,
`pow_offer_failures_as_nonrejections`,
`pow_wait_failures_as_nonrejections`, `mean_offered`,
`convergence_rate`, `n_failed`, `n_sim`) and the call inputs. A
replicate is usable only when both fits converged and both tests were
computed; `pow_offer` and `pow_wait` are over the `n_valid` usable
replicates, the `_failures_as_nonrejections` columns count every failed
replicate as a non-rejection over `n_sim`, and a warning is issued when
failures exceed 5%.

## Details

This simulates a two-group single-contact design: each call is drawn
from a reference or treatment group, an offer is generated from a
group-specific probability (Bernoulli), and – for offered calls only – a
wait time is drawn from a group-specific negative-binomial. It fits a
logistic model for the offer on the full sample and a negative-binomial
model ([`MASS::glm.nb()`](https://rdrr.io/pkg/MASS/man/glm.nb.html)) for
the wait on the offered subset, and reports the power for the group
effect in each part.

## When many replicates fail

The wait part is fitted with
[`MASS::glm.nb()`](https://rdrr.io/pkg/MASS/man/glm.nb.html). When the
simulated waits are close to Poisson (large `phi`), `glm.nb()` often
cannot estimate the dispersion and its theta iteration stops at the
limit; such a replicate is counted as failed. This can be common: in a
synthetic check with `n_total = 60`, `phi = 50` and 60 replicates, 26
failed, giving wait power 0.824 over the 34 usable replicates and 0.467
counting the 26 failures as non-rejections. At `phi = 1.7` none failed.
When `n_failed` is not small, read the `_failures_as_nonrejections`
columns alongside the conditional ones: the usable replicates are then a
selected subset.
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) returns
the table.

## Examples

``` r
# \donttest{
mysterycall_twopart_power(
  n_total = c(200, 400), offer_ref = 0.70, offer_trt = 0.55,
  wait_ref = 14, wait_trt = 21, phi = 1.7, n_sim = 50, seed = 1
)
#> <mysterycall two-part power: 2 sample size(s), 50 sims, alpha 0.050>
#> # A tibble: 2 × 12
#>   n_total n_ref n_trt pow_offer pow_wait n_valid pow_offer_failures_as_nonreje…¹
#>     <dbl> <dbl> <dbl>     <dbl>    <dbl>   <int>                           <dbl>
#> 1     200   100   100      0.56     0.78      50                            0.56
#> 2     400   200   200      0.9      0.96      50                            0.9 
#> # ℹ abbreviated name: ¹​pow_offer_failures_as_nonrejections
#> # ℹ 5 more variables: pow_wait_failures_as_nonrejections <dbl>,
#> #   mean_offered <dbl>, convergence_rate <dbl>, n_failed <dbl>, n_sim <dbl>
#> n_total 200: offer 56.0%, wait 78.0% of 50 usable replicates; counting the 0 failed as non-rejections: offer 56.0%, wait 78.0% of 50 simulated
#> n_total 400: offer 90.0%, wait 96.0% of 50 usable replicates; counting the 0 failed as non-rejections: offer 90.0%, wait 96.0% of 50 simulated
# }
```
