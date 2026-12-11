# Filter rows by values, refusing any value that matches nothing

`dplyr::filter(specialty == "Pediatric Otolaryngologist")` on data that
says `"Pediatric Otolaryngology"` returns zero rows and no complaint,
and a whole group silently drops out of the analysis. This filter errors
instead, names every requested value with no match, and suggests the
closest value present.

## Usage

``` r
mysterycall_filter_values(data, col, values)
```

## Arguments

- data:

  A data frame.

- col:

  Character. Column to filter on.

- values:

  Values to keep. Each must match at least one row exactly.

## Value

`data` restricted to rows whose `col` is in `values`.

## Examples

``` r
d <- data.frame(specialty = c("Pediatric Otolaryngology", "Urology"))
mysterycall_filter_values(d, "specialty", "Urology")
#>   specialty
#> 2   Urology
try(mysterycall_filter_values(d, "specialty", "Pediatric Otolaryngologist"))
#> Error : 1 requested value(s) match no row in 'specialty': 'Pediatric Otolaryngologist' (did you mean 'Pediatric Otolaryngology'?).
```
