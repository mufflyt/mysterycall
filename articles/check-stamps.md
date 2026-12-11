# Checking that Reported Values Came from One Run

## The problem: a supplement from an older model

In a real revision the primary model gained an insurance by scenario
interaction. The abstract and Table 2 were rebuilt from the new fit; the
supplementary table of simple effects was still the output of the old
additive model. Reviewers noticed the numbers disagreed before the
authors did.

[`mysterycall_check_stamps()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_stamps.md)
is the gate that would have caught it. Every value going into a document
is stamped with
[`mysterycall_stamp()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_stamp.md),
and the check refuses to pass unless all stamps match.

## A runnable example

``` r

f_new <- "days ~ insurance * scenario + (1 | npi)"
abstract_irr <- mysterycall_stamp(1.30, f_new, "2026-08-01", "us_federal")
table2_pct   <- mysterycall_stamp("59/324 (18%)", f_new, "2026-08-01", "us_federal")

mysterycall_check_stamps(abstract = abstract_irr, table2 = table2_pct)
```

When everything matches, the shared hash is returned invisibly; wrap the
call in [`print()`](https://rdrr.io/r/base/print.html) or assign it to
see it.

Now the stale supplement:

``` r

f_old <- "days ~ insurance + scenario + (1 | npi)"
supplement_irr <- mysterycall_stamp(1.27, f_old, "2026-06-01", "us_federal")

res <- tryCatch(
  mysterycall_check_stamps(abstract = abstract_irr, table2 = table2_pct,
                           supplement = supplement_irr),
  error = function(e) conditionMessage(e)
)
cat(res)
#> Values come from different analysis runs:
#>   abstract: db0e57f45325  (days ~ insurance * scenario + (1 | npi) | 2026-08-01 | us_federal)
#>   table2: db0e57f45325  (days ~ insurance * scenario + (1 | npi) | 2026-08-01 | us_federal)
#>   supplement: b3debde42ab9  (days ~ insurance + scenario + (1 | npi) | 2026-06-01 | us_federal)
```

The error names each value, its hash and the formula, date and calendar
behind it, so the stale one is obvious.

You can also pass a single named list, which is convenient when values
are collected in a loop:

``` r

vals <- list(abstract = abstract_irr, table2 = table2_pct)
print(mysterycall_check_stamps(vals))
#> [1] "db0e57f45325"
```

## Unstamped values fail too

A value that was typed by hand carries no stamp, and the check treats
that as a failure rather than a pass:

``` r

typed <- 1.30
cat(tryCatch(mysterycall_check_stamps(abstract = abstract_irr, typed = typed),
             error = function(e) conditionMessage(e)))
#> Unstamped value(s): typed
```

## How to read the output

- Silent success with an invisible hash: every value shares one run.
  Record the hash in the analysis log or the cover letter.
- `Values come from different analysis runs`: at least one value
  differs. Compare the formula, date and calendar shown for each name.
- `Unstamped value(s)`: a value never went through
  [`mysterycall_stamp()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_stamp.md).

## Pitfalls

- Attributes are dropped by
  [`round()`](https://rdrr.io/r/base/Round.html),
  [`format()`](https://rdrr.io/r/base/format.html),
  [`paste()`](https://rdrr.io/r/base/paste.html) and subsetting. Stamp
  the final printed object, not an intermediate.
- Unnamed arguments are labelled `value1`, `value2`, and so on. Name
  them so the error message points at a document location.
- Put the check in the script that renders the manuscript, so a mismatch
  stops the build instead of relying on someone remembering to run it.
