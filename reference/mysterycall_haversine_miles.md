# Great-circle distance in miles

Haversine distance between two sets of points on a sphere of radius
3,959 miles (the mean Earth radius). Used for travel-distance
covariates, matched control calipers, and "nearest clinic" summaries.

## Usage

``` r
mysterycall_haversine_miles(lat1, lon1, lat2, lon2)
```

## Arguments

- lat1, lon1:

  Numeric vectors: latitude (degrees, -90 to 90) and longitude (degrees,
  -180 to 180) of the first points.

- lat2, lon2:

  Numeric vectors: the second points, same units.

## Value

Numeric vector of distances in miles, the recycled length. Zero-length
input returns `numeric(0)`.

## Details

All four vectors are recycled to the longest length; each must have that
length or length 1, otherwise it is an error (silent partial recycling
is how a lat/lon column ends up paired with the wrong row). Coordinates
outside the valid ranges are an error, which also catches swapped
latitude and longitude for most of the Americas (a longitude such as
-104.99 is not a valid latitude). Swaps that stay in range cannot be
detected.

## Missing values

One policy: a missing coordinate gives a missing distance (`NA` in, `NA`
out), element by element. Returning `Inf` (so a missing point is never
the nearest) is right inside a nearest-neighbour search but wrong as a
reported distance, where it would pass
[`is.finite()`](https://rdrr.io/r/base/is.finite.html) checks as a real
value in [`max()`](https://rdrr.io/r/base/Extremes.html) and distort
means; returning `0` would be worse. An `NA` forces the caller to
decide, and `mean(..., na.rm = TRUE)` makes the decision visible.

## Examples

``` r
# Denver to Boulder, about 24 miles
mysterycall_haversine_miles(39.7392, -104.9903, 40.0150, -105.2705)
#> [1] 24.16479

# One origin to several destinations; a missing destination stays NA
mysterycall_haversine_miles(39.7392, -104.9903,
                            c(40.0150, 38.8339, NA),
                            c(-105.2705, -104.8214, -105))
#> [1] 24.16479 63.20282       NA
```
