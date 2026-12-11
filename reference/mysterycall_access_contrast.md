# Paired contrast in cumulative appointment access by a horizon

Kaplan-Meier cumulative probability of an offered appointment by
`horizon` in each of two arms, their difference (second arm minus
first), and a percentile CI from resampling matched pairs with
replacement. A call with no offer is censored at its follow-up time; an
offer after the horizon is not counted as access by the horizon. Neither
is ever turned into an event.

## Usage

``` r
mysterycall_access_contrast(
  data,
  time_col,
  event_col,
  arm_col,
  pair_col,
  horizon,
  horizon_unit = c("business_days", "calendar_days"),
  B = 1000,
  seed = NULL
)
```

## Arguments

- data:

  A data frame, one row per call.

- time_col:

  Character. Non-negative time to offer or censoring.

- event_col:

  Character. Logical or 0/1: was an appointment offered.

- arm_col:

  Character. Arm column with exactly two values; the first factor level
  (or first sorted value) is the reference arm.

- pair_col:

  Character. Matched-pair identifier, the resampling unit.

- horizon:

  Positive number, in `horizon_unit`.

- horizon_unit:

  Must be stated: `"business_days"` or `"calendar_days"`. It is not
  converted; it records what `time_col` and `horizon` measure.

- B:

  Integer. Pair-bootstrap replicates.

- seed:

  Optional integer. Seeds the bootstrap locally; the caller's RNG state
  is left unchanged.

## Value

A one-row data frame: `arm1`, `arm2`, `access_arm1`, `access_arm2`,
`difference`, `conf_low`, `conf_high`, `horizon`, `horizon_unit`,
`n_pairs`, `B`, `n_boot_ok`.

## Examples

``` r
set.seed(2)
d <- data.frame(pair = rep(1:30, each = 2), arm = rep(c("ctrl", "pe"), 30))
d$days <- rpois(60, ifelse(d$arm == "pe", 25, 15))
d$offered <- rbinom(60, 1, 0.8)
mysterycall_access_contrast(d, "days", "offered", "arm", "pair", horizon = 20,
                            horizon_unit = "business_days", B = 200, seed = 1)
#>   arm1 arm2 access_arm1 access_arm2 difference   conf_low  conf_high horizon
#> 1 ctrl   pe    0.729456   0.1333333 -0.5961227 -0.7653429 -0.4181081      20
#>    horizon_unit n_pairs   B n_boot_ok
#> 1 business_days      30 200       200
```
