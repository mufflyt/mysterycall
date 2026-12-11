# Great-Circle Distance in Miles

## The problem

Access studies need distances: how far a patient would travel, whether a
matched control lies within a caliper, which clinic is nearest. The
haversine formula gives the great-circle distance between two
latitude/longitude points, and it is easy to write. The hard part is
what to do with a missing coordinate. Copies of the same helper in
different projects returned `Inf`, `NA`, or whatever the arithmetic
happened to produce, and those choices give different means, maxima, and
caliper decisions from the same data.

## The function

`mysterycall_haversine_miles(lat1, lon1, lat2, lon2)` is vectorised,
uses a mean Earth radius of 3,959 miles, and has one missing-value
policy: a missing coordinate gives a missing distance.

``` r

# Denver to Boulder
mysterycall_haversine_miles(39.7392, -104.9903, 40.0150, -105.2705)
#> [1] 24.16479
```

One origin against several destinations recycles the length-1 arguments:

``` r

clinics <- data.frame(
  clinic = c("Boulder", "Colorado Springs", "Unknown site"),
  lat    = c(40.0150, 38.8339, NA),
  lon    = c(-105.2705, -104.8214, -105.0000)
)
clinics$miles <- mysterycall_haversine_miles(39.7392, -104.9903,
                                             clinics$lat, clinics$lon)
clinics
#>             clinic     lat       lon    miles
#> 1          Boulder 40.0150 -105.2705 24.16479
#> 2 Colorado Springs 38.8339 -104.8214 63.20282
#> 3     Unknown site      NA -105.0000       NA
```

## Reading the output

The unknown site has an `NA` distance rather than `0` or `Inf`. That
forces the summary to say what it does with it:

``` r

mean(clinics$miles)                 # NA: the missing site is not hidden
#> [1] NA
mean(clinics$miles, na.rm = TRUE)   # an explicit, visible decision
#> [1] 43.6838
```

Why not `Inf`? Inside a nearest-neighbour search `Inf` is convenient,
because a point with no coordinates can never be chosen as closest, and
the package’s matched-control code uses it that way internally. As a
reported distance it is wrong:
[`max()`](https://rdrr.io/r/base/Extremes.html) returns `Inf`,
[`mean()`](https://rdrr.io/r/base/mean.html) returns `Inf`, and a
caliper test `d < 25` quietly returns `FALSE` as though the distance had
been measured.

## Pitfalls

- **Swapped latitude and longitude.** Coordinates are validated:
  latitude must lie in -90 to 90 and longitude in -180 to 180. In the
  Americas a longitude such as -104.99 is not a valid latitude, so a
  swap is caught:

  ``` r

  try(mysterycall_haversine_miles(-104.9903, 39.7392, 40.0150, -105.2705))
  #> Error in mysterycall_haversine_miles(-104.9903, 39.7392, 40.015, -105.2705) : 
  #>   Assertion on 'lat1' failed: Element 1 is not >= -90.
  ```

  A swap that stays inside both ranges (most of Europe, for instance)
  cannot be detected. Check a known pair of points by eye.

- **Mismatched lengths.** Each argument must have the full length or
  length

  1.  Partial recycling is an error, because it is how a coordinate
      column ends up paired with the wrong row.

- **Great-circle is not driving distance.** Use it for calipers and
  relative comparisons, not as a travel-time estimate.
