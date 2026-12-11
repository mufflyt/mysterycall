# Does a Printed Number Match Its Value?

## The problem: hand-rounded numbers that drift

A revision printed a proportion as 0.19 in the text and 0.18 in a table;
the analysis gave 0.1812. Someone had rounded by eye. Comparing printed
numbers to the analysis with `==` fails on every row (0.18 is not
0.1812), and comparing with a fixed tolerance either misses 0.19 or
flags correct values printed to one decimal place. The right comparison
is at the precision the number was printed.

## A runnable example

``` r

printed <- c("0.18", "0.19", "1.30", "1.3", "<.001", "< 0.001", "0.05")
value   <- c(0.1812, 0.1812, 1.2971, 1.2949, 0.0002, 0.0002, 0.0004)
data.frame(printed, value,
           agrees = mysterycall_agrees_at_precision(printed, value))
#>   printed  value agrees
#> 1    0.18 0.1812   TRUE
#> 2    0.19 0.1812  FALSE
#> 3    1.30 1.2971   TRUE
#> 4     1.3 1.2949   TRUE
#> 5   <.001 0.0002   TRUE
#> 6 < 0.001 0.0002   TRUE
#> 7    0.05 0.0004  FALSE
```

## How to read the output

- `"0.18"` has two decimals, so the value is rounded to two places
  (`round(0.1812, 2) = 0.18`): agrees.
- `"0.19"` does not: this is the hand-rounding error.
- `"1.30"` agrees with 1.2971 (rounds to 1.30) and `"1.3"` agrees with
  1.2949 at one decimal. Note that `"1.30"` would **not** agree with
  1.2949, which rounds to 1.29: trailing zeros carry precision.
- `"<.001"` and `"< 0.001"` agree with any value below 0.001; spaces are
  ignored.
- `"0.05"` printed for a value of 0.0004 does not agree: a P value
  pasted from the wrong row.
- A missing `value` gives `NA`, never `TRUE`.

## Pitfalls

- **Rounding follows R’s
  [`round()`](https://rdrr.io/r/base/Round.html)**, which rounds half to
  even in floating point. A value exactly on a boundary such as 0.125
  printed as `"0.13"` may not agree; print from the analysis with
  [`formatC()`](https://rdrr.io/r/base/formatc.html) or
  [`sprintf()`](https://rdrr.io/r/base/sprintf.html) rather than
  rounding by hand.
- **Only plain decimals and `<` inequalities are parsed.** Percent
  signs, thousands separators and scientific notation are not stripped;
  pass `"18.2"` with the percentage value 18.2, not `"18.2%"`.
- **Vectorised and length-checked.** `printed` and `value` must have
  equal length, so a misaligned claims table is an error.
- For whole documents use
  [`mysterycall_verify_documents()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_documents.md),
  which calls this function for each claim.
