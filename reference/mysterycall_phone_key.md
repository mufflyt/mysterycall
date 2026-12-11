# Normalize a North American phone number to a 10-digit matching key

Reduces a free-text phone number to the 10-digit NANP form used to match
practices across sources, or `NA` when the value cannot be a real,
dialable US number. The rules, applied in order:

## Usage

``` r
mysterycall_phone_key(x)
```

## Arguments

- x:

  A character vector (factors and numbers are coerced with
  [`as.character()`](https://rdrr.io/r/base/character.html)).

## Value

A character vector the same length as `x`: 10-digit strings or `NA`.

## Details

1.  `NA`, `""` and whitespace-only values give `NA`.

2.  A trailing extension is removed, never merged into the digits:
    `"x12"`, `"ext 12"`, `"ext. 12"`, `"extension 12"` and `"#12"`.

3.  Every non-digit character is dropped (spaces, `()`, `-`, `.`, `/`,
    `+`).

4.  An 11-digit result starting with the country code `1` loses that
    `1`.

5.  Anything other than exactly 10 digits now gives `NA`.

6.  The area code (NPA) and exchange (NXX) must each start with 2-9.

7.  `N11` service codes (`211` ... `911`) are refused as area code or
    exchange.

8.  The fictional `555-0100` to `555-0199` range is refused.

9.  Numbers made of one repeated digit (`222-222-2222`) are refused.

Rules 1 and 3 to 6 and 9 match the `phone10` normalizer in the
mysteryroster pipeline. Rules 2, 7 and 8 are stricter: mysteryroster
keeps extensions' digits out only when they push the count past 11, and
accepts N11 and 555-01xx numbers.

This is deliberately stricter than
[`mysterycall_validate_phone()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_phone.md)
and the `phone_cols` handling in
[`mysterycall_cluster_id()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_cluster_id.md),
which keep their own rules: both accept 555-01xx numbers, which their
documented examples and tests use.

## See also

[`mysterycall_validate_phone()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_phone.md)
for area-code to state checks.

## Examples

``` r
mysterycall_phone_key(c("(303) 724-2000", "+1 303.724.2000 ext. 12",
                        "303-555-0123", "911-555-1234", "222-222-2222", NA))
#> [1] "3037242000" "3037242000" NA           NA           NA          
#> [6] NA          
```
