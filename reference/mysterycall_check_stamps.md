# Check that a set of stamped values came from one analysis run

Check that a set of stamped values came from one analysis run

## Usage

``` r
mysterycall_check_stamps(...)
```

## Arguments

- ...:

  Stamped values, or a single named list of them.

## Value

Invisibly, the shared hash. Errors when any value is unstamped or when
the stamps differ, naming the values and what differs. Stamps that carry
a `data_fingerprint` (see the `data` argument of
[`mysterycall_stamp()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_stamp.md))
must also agree on it; stamps without one are not compared on data.

## See also

Other provenance:
[`mysterycall_stamp()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_stamp.md)

## Examples

``` r
a <- mysterycall_stamp(1.30, "days ~ insurance", "2026-08-01")
b <- mysterycall_stamp("18%", "days ~ insurance", "2026-08-01")
mysterycall_check_stamps(abstract = a, table2 = b)
```
