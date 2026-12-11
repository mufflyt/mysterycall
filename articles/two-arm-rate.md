# Two Arms, One Denominator

## The problem: different denominators per arm

A revision compared referral rates between Medicaid and commercial
callers. The Medicaid rate used calls that reached a live person; the
commercial rate used every call placed. The two percentages were each
computed correctly, over different populations, and the comparison
between them was meaningless.

[`mysterycall_two_arm_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_two_arm_rate.md)
takes **one** logical column as the denominator for both arms. If any
event sits outside it, the definitions visibly differ and the function
stops.

## A runnable example

``` r

set.seed(3)
calls <- data.frame(
  arm     = rep(c("Medicaid", "BCBS"), c(330, 300)),
  reached = c(rep(TRUE, 324), rep(FALSE, 6), rep(TRUE, 298), rep(FALSE, 2))
)
calls$referral <- calls$reached &
  stats::runif(nrow(calls)) < ifelse(calls$arm == "Medicaid", 0.18, 0.05)
```

``` r

mysterycall_two_arm_rate(calls, "arm", "referral", "reached")
#>        arm events denominator proportion          label      p_value
#> 1     BCBS     12         298 0.04026846  12/298 (4.0%) 1.808088e-07
#> 2 Medicaid     54         324 0.16666667 54/324 (16.7%) 1.808088e-07
#>                  test
#> 1 Fisher's exact test
#> 2 Fisher's exact test
```

## How to read the output

- One row per arm (levels in alphabetical order unless `arm` is a
  factor).
- `denominator` is the number of `TRUE` rows in `reached` for that arm,
  the same definition in both rows.
- `label` is built by
  `mysterycall_format_pct(n = events, d = denominator)`, so it cannot
  disagree with the counts.
- `p_value` is the two-sided Fisher exact test on the 2x2 table of
  events and non-events; it is repeated on both rows with `test` naming
  it.

The P value is exactly what
[`fisher.test()`](https://rdrr.io/r/stats/fisher.test.html) gives on the
same table:

``` r

r <- mysterycall_two_arm_rate(calls, "arm", "referral", "reached")
stats::fisher.test(rbind(r$events, r$denominator - r$events))$p.value
#> [1] 1.808088e-07
```

## What it refuses

An event outside the denominator (here a referral recorded on a call
that never reached anyone) is an error, not a silently larger numerator:

``` r

bad <- calls
bad$referral[330] <- TRUE   # an unreached Medicaid call
try(mysterycall_two_arm_rate(bad, "arm", "referral", "reached"))
#> Error : Some events fall outside the denominator (referral TRUE where reached is FALSE); the arms' denominators are not defined alike.
```

It also refuses an `NA` event inside the denominator, `NA` in the
denominator column, and an arm column with anything other than two
levels.

## Pitfalls

- **Decide the denominator first.** “Reached a person” and “all calls
  placed” answer different questions; pick one and use it for both arms.
  If reviewers want both, call the function twice with two denominator
  columns.
- **Events must be logical.** Recode `"Yes"`/`"No"` to `TRUE`/`FALSE`
  explicitly so a typo cannot become a non-event.
- **`NA` events outside the denominator are allowed**, because those
  rows do not enter the count.
