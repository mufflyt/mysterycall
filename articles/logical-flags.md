# Yes/No Columns Without Losing the Missing Values

## The problem

The same yes/no answer arrives spelled many ways: `"Yes"`, `"Y"`,
`"TRUE"`, `"1"`, `1`, `TRUE`. A common shortcut is

``` r

tolower(x) %in% c("yes", "true", "1")
```

It looks harmless, but every value that is missing or unreadable comes
back as `FALSE`. “Not recorded” is counted as “no”, and the denominator
of every rate built on the flag is wrong.

``` r

accepts_medicaid <- c("Yes", "no", "", NA, "Y", "unknown", "No")
shortcut <- tolower(trimws(accepts_medicaid)) %in% c("yes", "y", "true", "1")
mean(shortcut)   # 2 of 7: missing rows counted as "no"
#> [1] 0.2857143
```

## The function

[`mysterycall_as_logical_flag()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_as_logical_flag.md)
keeps missing values missing and refuses values it does not recognise.

``` r

flag <- mysterycall_as_logical_flag(accepts_medicaid)
flag
#> [1]  TRUE FALSE    NA    NA  TRUE    NA FALSE
mean(flag, na.rm = TRUE)   # 2 of 4 recorded answers
#> [1] 0.5
```

## Reading the output

- `TRUE` tokens: `1`, `true`, `t`, `yes`, `y`.
- `FALSE` tokens: `0`, `false`, `f`, `no`, `n`.
- `NA` tokens: `NA`, `""`, `na`, `n/a`, `unknown`, `missing`, `.`.

Case and surrounding whitespace are ignored, numbers are compared by
value (`1`, `1L` and `1.0` are all `TRUE`), factors are read by their
labels, and logical input is returned unchanged. The rate is now over
the four answers that were actually recorded, which is the denominator
the methods section should state.

## Domain words

Registries often use words of their own. Add them explicitly:

``` r

mysterycall_as_logical_flag(
  c("accepted", "declined", "Accepted", NA),
  extra_true = "accepted", extra_false = "declined"
)
#> [1]  TRUE FALSE  TRUE    NA
```

## Pitfalls

- **Unrecognised values are an error.** Mapping `"maybe"` to `FALSE`
  hides a coding problem as a “no”; mapping it to `NA` hides it as
  missingness. Either changes a rate silently, so the function stops and
  names the values:

  ``` r

  try(mysterycall_as_logical_flag(c("yes", "maybe", "2")))
  #> Error : 2 value(s) are not a recognised yes/no token: maybe, 2. Add them to `extra_true` / `extra_false`, or recode them to NA first.
  ```

  Add the token to `extra_true` or `extra_false` if it has a real
  meaning, or recode it to `NA` first if it does not.

- **A token in both lists** (for example `extra_true = "n"`) is an
  error.

- **Report the missing count.** Keeping `NA` only helps if the table
  shows how many rows it excluded: `sum(is.na(flag))`.
