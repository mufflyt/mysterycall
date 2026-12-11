# Flow Diagrams Without Double Counting

## The problem: boxes that sum to more than the total

A flow diagram in a submitted manuscript listed calls excluded for
“Medicaid not accepted”, “referral required” and “no answer”, each
counted with `sum(flag)`. Some offices both refused Medicaid and said a
referral was needed, so those calls sat in two boxes. The boxes summed
to more than the calls made, and a reviewer asked where the extra calls
came from.

Each [`sum()`](https://rdrr.io/r/base/sum.html) is correct on its own.
The error is treating overlapping flags as if they were exclusive.
[`mysterycall_exclusive_partition()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_exclusive_partition.md)
makes the precedence explicit: a call goes to the first category whose
flag is `TRUE`, and the counts are checked to add up to the number of
rows.

## A runnable example

``` r

set.seed(2026)
n <- 200
calls <- data.frame(
  no_answer = runif(n) < 0.10,
  refused   = runif(n) < 0.15,
  referral  = runif(n) < 0.20
)
# The naive per-flag counts:
colSums(calls)
#> no_answer   refused  referral 
#>        27        31        30
sum(colSums(calls))
#> [1] 88
```

``` r

part <- mysterycall_exclusive_partition(
  calls,
  c("No answer" = "no_answer", "Medicaid refused" = "refused",
    "Referral required" = "referral"),
  remainder = "Appointment question asked"
)
part$counts
#>                     category   n n_flagged n_reassigned
#> 1                  No answer  27        27            0
#> 2           Medicaid refused  29        31            2
#> 3          Referral required  16        30           14
#> 4 Appointment question asked 128        NA           NA
sum(part$counts$n) == nrow(calls)
#> [1] TRUE
```

## How to read the output

`counts` has one row per category in precedence order plus the
remainder:

- `n`: the exclusive count, the number to print in the box.
- `n_flagged`: rows with that flag set, before precedence (the naive
  count).
- `n_reassigned`: flagged rows that were already claimed by an earlier
  category. Report these in a footnote if reviewers ask why a box looks
  small.

`category` is a factor with one label per row, ready to join back to the
data or to tabulate by arm:

``` r

arm <- rep(c("Medicaid", "BCBS"), length.out = n)
table(part$category, arm)
#>                             arm
#>                              BCBS Medicaid
#>   No answer                    19        8
#>   Medicaid refused             15       14
#>   Referral required            10        6
#>   Appointment question asked   56       72
```

## Precedence is a decision

Order matters, and choosing it is a methods decision, not a coding
detail. Swapping the order changes the boxes but never the total:

``` r

swapped <- mysterycall_exclusive_partition(
  calls, c("Referral required" = "referral", "Medicaid refused" = "refused",
           "No answer" = "no_answer"), remainder = "Appointment question asked")
swapped$counts[, c("category", "n")]
#>                     category   n
#> 1          Referral required  30
#> 2           Medicaid refused  24
#> 3                  No answer  18
#> 4 Appointment question asked 128
```

Put the logical order of the call first: a call that was never answered
cannot meaningfully have been a refusal.

## Pitfalls

- `NA` flags count as `FALSE`. If missing means “unknown”, make it a
  category of its own before partitioning.
- Flags must be logical. A 0/1 integer column is rejected so that a
  `"yes"`/`"no"` string cannot be silently miscoded.
- `remainder` must not clash with a category label.
- Pass `sidecar = "flow_counts.csv"` to write the counts next to the
  figure, so the diagram and the text are drawn from the same file.
