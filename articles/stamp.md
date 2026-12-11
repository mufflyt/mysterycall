# Stamping Reported Values with the Run That Produced Them

## The problem: numbers that drift apart

During a journal revision the model was refit after a reviewer asked for
an interaction term. The abstract and the main tables were regenerated;
one supplementary table was not. The manuscript, the supplement and the
response letter then quoted three slightly different incidence rate
ratios, and nobody could say which run each number came from.

A value printed in a document has lost its history.
[`mysterycall_stamp()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_stamp.md)
gives it one back: a small attribute recording the model formula, the
data snapshot date and the calendar used to count business days, plus a
12 character hash of the three.

## A runnable example

``` r

irr <- mysterycall_stamp(
  1.30,
  model_formula = days ~ insurance * scenario + (1 | npi),
  data_date     = "2026-08-01",
  calendar      = "us_federal"
)
irr
#> [1] 1.3
#> attr(,"mysterycall_stamp")
#> attr(,"mysterycall_stamp")$model_formula
#> [1] "days ~ insurance * scenario + (1 | npi)"
#> 
#> attr(,"mysterycall_stamp")$data_date
#> [1] "2026-08-01"
#> 
#> attr(,"mysterycall_stamp")$calendar
#> [1] "us_federal"
#> 
#> attr(,"mysterycall_stamp")$hash
#> [1] "db0e57f45325"
attr(irr, "mysterycall_stamp")
#> $model_formula
#> [1] "days ~ insurance * scenario + (1 | npi)"
#> 
#> $data_date
#> [1] "2026-08-01"
#> 
#> $calendar
#> [1] "us_federal"
#> 
#> $hash
#> [1] "db0e57f45325"
```

The value itself is unchanged, so it can go straight into
[`sprintf()`](https://rdrr.io/r/base/sprintf.html), a table or inline R
code:

``` r

irr + 0
#> [1] 1.3
#> attr(,"mysterycall_stamp")
#> attr(,"mysterycall_stamp")$model_formula
#> [1] "days ~ insurance * scenario + (1 | npi)"
#> 
#> attr(,"mysterycall_stamp")$data_date
#> [1] "2026-08-01"
#> 
#> attr(,"mysterycall_stamp")$calendar
#> [1] "us_federal"
#> 
#> attr(,"mysterycall_stamp")$hash
#> [1] "db0e57f45325"
sprintf("IRR %.2f", irr)
#> [1] "IRR 1.30"
```

Anything can be stamped: a number, a formatted string, a data frame.

``` r

tab <- mysterycall_stamp(data.frame(arm = c("Medicaid", "BCBS"), n = c(330, 300)),
                         "days ~ insurance * scenario + (1 | npi)", "2026-08-01",
                         "us_federal")
attr(tab, "mysterycall_stamp")$hash
#> [1] "db0e57f45325"
```

## How to read the output

- `model_formula`: the formula as one string (whitespace collapsed
  before hashing, so a reformatted formula hashes the same).
- `data_date`: the snapshot date as a string.
- `calendar`: the business-day calendar name, or `NULL`.
- `hash`: the first 12 characters of an MD5 of the three. Two values
  with the same hash came from the same formula, snapshot and calendar.

A change in any of the three produces a new hash:

``` r

h <- function(f, d, cal) attr(mysterycall_stamp(0, f, d, cal), "mysterycall_stamp")$hash
c(original    = h("days ~ insurance", "2026-08-01", "us_federal"),
  new_formula = h("days ~ insurance * scenario", "2026-08-01", "us_federal"),
  new_data    = h("days ~ insurance", "2026-09-15", "us_federal"),
  no_holidays = h("days ~ insurance", "2026-08-01", NULL))
#>       original    new_formula       new_data    no_holidays 
#> "bfd1072ca54d" "7666dbed8746" "106bc41bd686" "1596eb7b8ccd"
```

## Pitfalls

- The stamp is an attribute. Arithmetic on the value (`irr * 100`)
  usually keeps it, but many functions
  ([`round()`](https://rdrr.io/r/base/Round.html),
  [`format()`](https://rdrr.io/r/base/format.html),
  [`paste()`](https://rdrr.io/r/base/paste.html), subsetting) drop
  attributes. Stamp the value you actually print, as the last step.
- The hash records the inputs you pass, not the fitted model. If you
  refit with different data but forget to update `data_date`, the stamp
  cannot tell. Use the snapshot date of the file the model was fitted
  on.
- Pass the formula object or the exact same string everywhere. A formula
  written with different variable order hashes differently, by design.
- Stamping is half of the check. Use
  [`mysterycall_check_stamps()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_stamps.md)
  to compare the stamps of every value going into a document; see the
  “Checking that Reported Values Came from One Run” vignette.
