hv <- mysterycall_haversine_miles

test_that("known distances", {
  # Denver to Boulder ~ 24.2 mi
  expect_equal(hv(39.7392, -104.9903, 40.0150, -105.2705), 24.16, tolerance = 1e-3)
  # New York to Los Angeles ~ 2,445 mi on a 3,959-mile sphere
  expect_equal(hv(40.7128, -74.0060, 34.0522, -118.2437), 2445.6, tolerance = 1e-3)
  # One degree of latitude = 2*pi*3959/360 miles
  expect_equal(hv(0, 0, 1, 0), 2 * pi * 3959 / 360, tolerance = 1e-10)
  # One degree of longitude on the equator is the same
  expect_equal(hv(0, 0, 0, 1), 2 * pi * 3959 / 360, tolerance = 1e-10)
  # One degree of longitude at 60N is half that
  expect_equal(hv(60, 0, 60, 1), 2 * pi * 3959 / 360 * cos(60 * pi / 180), tolerance = 1e-4)
})

test_that("boundary values", {
  expect_identical(hv(10, 20, 10, 20), 0)
  expect_equal(hv(90, 0, -90, 0), pi * 3959, tolerance = 1e-10)       # pole to pole
  expect_equal(hv(0, 0, 0, 180), pi * 3959, tolerance = 1e-10)        # antipodes
  expect_equal(hv(0, -180, 0, 180), 0, tolerance = 1e-8)              # same meridian
  expect_equal(hv(90, 0, 90, 123), 0, tolerance = 1e-8)               # pole, any lon
  expect_equal(hv(0, 179.5, 0, -179.5), 2 * pi * 3959 / 360, tolerance = 1e-8)  # dateline
  expect_true(is.finite(hv(45, 45, -45, -135)))                       # near antipode
})

test_that("symmetric and non-negative", {
  set.seed(1)
  la1 <- runif(50, -90, 90); lo1 <- runif(50, -180, 180)
  la2 <- runif(50, -90, 90); lo2 <- runif(50, -180, 180)
  d <- hv(la1, lo1, la2, lo2)
  expect_equal(d, hv(la2, lo2, la1, lo1))
  expect_true(all(d >= 0 & d <= pi * 3959 + 1e-8))
})

test_that("swapping latitude and longitude changes the answer or errors", {
  # Denver/Boulder with lat and lon swapped: longitude -104.99 is not a latitude
  expect_error(hv(-104.9903, 39.7392, -105.2705, 40.0150), "lat1")
  # An in-range swap gives a different (wrong) distance, never the same one
  expect_false(isTRUE(all.equal(hv(10, 40, 20, 41), hv(40, 10, 41, 20))))
})

test_that("NA in, NA out, element by element", {
  expect_identical(hv(NA_real_, 0, 0, 0), NA_real_)
  expect_identical(hv(0, NA_real_, 0, 0), NA_real_)
  expect_identical(hv(0, 0, NA_real_, 0), NA_real_)
  expect_identical(hv(0, 0, 0, NA_real_), NA_real_)
  d <- hv(39.7392, -104.9903, c(40.0150, NA, 38.8339), c(-105.2705, -105, NA))
  expect_true(is.na(d[2]) && is.na(d[3]))
  expect_equal(d[1], 24.16, tolerance = 1e-3)
  expect_false(any(is.infinite(d)))
  expect_identical(hv(NA, NA, NA, NA), NA_real_)  # logical NA accepted as missing
})

test_that("vectorised with length-1 recycling", {
  d <- hv(0, 0, c(0, 1, 2), 0)
  expect_length(d, 3L)
  expect_equal(d, (0:2) * 2 * pi * 3959 / 360, tolerance = 1e-10)
  expect_equal(hv(c(0, 1, 2), 0, 0, 0), d)
  expect_equal(hv(c(0, 0), c(0, 0), c(1, 2), c(0, 0)), d[2:3])
})

test_that("mismatched lengths are refused, not partially recycled", {
  expect_error(hv(c(0, 1), 0, c(0, 1, 2), 0), "lengths")
  expect_error(hv(c(0, 1, 2, 3), 0, c(0, 1), 0), "lengths")
  expect_error(hv(numeric(0), 0, c(1, 2), 0), "lengths")
})

test_that("zero-length input", {
  expect_identical(hv(numeric(0), numeric(0), numeric(0), numeric(0)), numeric(0))
  expect_identical(hv(numeric(0), 0, 0, 0), numeric(0))
})

test_that("out-of-range coordinates are refused", {
  expect_error(hv(90.0001, 0, 0, 0), "lat1")
  expect_error(hv(-91, 0, 0, 0), "lat1")
  expect_error(hv(0, 180.1, 0, 0), "lon1")
  expect_error(hv(0, -181, 0, 0), "lon1")
  expect_error(hv(0, 0, 100, 0), "lat2")
  expect_error(hv(0, 0, 0, 200), "lon2")
  expect_error(hv(c(0, 95), 0, 0, 0), "lat1")
  expect_error(hv(Inf, 0, 0, 0), "lat1")
  expect_error(hv(0, -Inf, 0, 0), "lon1")
})

test_that("wrong types are refused", {
  expect_error(hv("39.7", -105, 40, -105), "lat1")
  expect_error(hv(39.7, "-105", 40, -105), "lon1")
  expect_error(hv(factor(1), 0, 0, 0), "lat1")
  expect_error(hv(list(1), 0, 0, 0), "lat1")
  expect_error(hv(TRUE, 0, 0, 0), "lat1")
})

test_that("integers are accepted", {
  expect_equal(hv(0L, 0L, 1L, 0L), 2 * pi * 3959 / 360, tolerance = 1e-10)
})

test_that("the internal nearest-neighbour helper keeps its Inf policy", {
  d <- mysterycall:::.mc_haversine_miles(39.7392, -104.9903, c(40.0150, NA), c(-105.2705, -105))
  expect_equal(d[1], hv(39.7392, -104.9903, 40.0150, -105.2705))
  expect_identical(d[2], Inf)
  expect_identical(mysterycall:::.mc_haversine_miles(NA, 0, c(1, 2), c(0, 0)), c(Inf, Inf))
})
