# Tests for mysterycall_geocode_city_state()

test_that("known cities resolve to plausible coordinates", {
  g <- mysterycall_geocode_city_state(c("Denver", "Boston"), c("CO", "MA"))
  expect_s3_class(g, "tbl_df")
  expect_equal(nrow(g), 2L)
  # Denver ~ (39.7, -105.0)
  expect_true(abs(g$lat[1] - 39.7) < 1 && abs(g$lon[1] + 105) < 1)
  # Boston ~ (42.4, -71.1)
  expect_true(abs(g$lat[2] - 42.4) < 1 && abs(g$lon[2] + 71.1) < 1)
})

test_that("lookup is case- and whitespace-insensitive", {
  a <- mysterycall_geocode_city_state("denver", "co")
  b <- mysterycall_geocode_city_state("  DENVER ", " CO ")
  expect_equal(a$lat, b$lat)
  expect_equal(a$lon, b$lon)
})

test_that("unmatched places return NA coordinates", {
  g <- mysterycall_geocode_city_state("Nowheresville", "ZZ")
  expect_true(is.na(g$lat) && is.na(g$lon))
})

test_that("overrides fill in missing places", {
  ov <- data.frame(city = "Commerce Twp", state = "MI",
                   lat = 42.5906, lon = -83.4913)
  g <- mysterycall_geocode_city_state("Commerce Twp", "MI", overrides = ov)
  expect_equal(g$lat, 42.5906)
  expect_equal(g$lon, -83.4913)
})

test_that("overrides win over the bundled table", {
  ov <- data.frame(city = "Denver", state = "CO", lat = 0, lon = 0)
  g <- mysterycall_geocode_city_state("Denver", "CO", overrides = ov)
  expect_equal(g$lat, 0)
})

test_that("mismatched lengths error", {
  expect_error(mysterycall_geocode_city_state(c("Denver", "Boston"), "CO"),
               "same length")
})

test_that("output is vectorized and length-stable", {
  g <- mysterycall_geocode_city_state(c("Denver", "Nowhere", "Boston"),
                                      c("CO", "ZZ", "MA"))
  expect_equal(nrow(g), 3L)
  expect_true(is.na(g$lat[2]))
})

test_that("exact bundled coordinates come back", {
  g <- mysterycall_geocode_city_state(c("Denver", "Boston", "Trenton"),
                                      c("CO", "MA", "NJ"))
  expect_equal(g$lat, c(39.76185, 42.33855, 40.22384), tolerance = 1e-5)
  expect_equal(g$lon, c(-104.88111, -71.01825, -74.76362), tolerance = 1e-5)
  expect_identical(g$city, c("DENVER", "BOSTON", "TRENTON"))
})

test_that("blank, whitespace, NA and literal 'NA' cities get NA coordinates", {
  # The gazetteer has one New Jersey row with a missing city; before this fix
  # an NA or "NA" city in NJ matched it and got real coordinates.
  cities <- c("", "  ", "\t", "NA", "na", " NA ", NA)
  g <- mysterycall_geocode_city_state(cities, rep("NJ", length(cities)))
  expect_equal(nrow(g), length(cities))
  expect_true(all(is.na(g$lat)))
  expect_true(all(is.na(g$lon)))
  # Same for every other state.
  g2 <- mysterycall_geocode_city_state(c(NA, "", "NA"), c("CO", "CA", "TX"))
  expect_true(all(is.na(g2$lat)))
})

test_that("blank cities stay NA even when mixed with real ones", {
  g <- mysterycall_geocode_city_state(c("Trenton", NA, "Denver", ""),
                                      c("NJ", "NJ", "CO", "NJ"))
  expect_equal(g$lat[c(1, 3)], c(40.22384, 39.76185), tolerance = 1e-5)
  expect_true(is.na(g$lat[2]) && is.na(g$lat[4]))
})

test_that("a blank-city override cannot give a blank city coordinates", {
  ov <- data.frame(city = c("", NA), state = c("NJ", "NJ"),
                   lat = c(1, 2), lon = c(3, 4))
  g <- mysterycall_geocode_city_state(c("", NA, "NA"), rep("NJ", 3),
                                      overrides = ov)
  expect_true(all(is.na(g$lat)))
})

test_that("missing state never matches", {
  g <- mysterycall_geocode_city_state("Denver", NA)
  expect_true(is.na(g$lat))
})

test_that("the reference table carries no blank-city rows", {
  ref <- mysterycall:::.mc_city_coords()
  city <- toupper(trimws(ref$city))
  expect_false(any(is.na(city)))
  expect_false(any(!nzchar(city)))
  expect_false(any(city == "NA"))
  expect_gt(nrow(ref), 30000L)
})

test_that("namespaced call works without library(mysterycall)", {
  # Lazy data is not in the namespace env; get(asNamespace()) only found the
  # gazetteer when the package was attached. Run in a fresh R process that
  # loads (but does not attach) the package.
  skip_on_cran()
  # covr instruments the package in a temp library the child process cannot load
  skip_if(identical(Sys.getenv("R_COVR"), "true"), "child process cannot load covr-instrumented package")
  root <- normalizePath(test_path("..", ".."), mustWork = FALSE)
  dev <- file.exists(file.path(root, "DESCRIPTION")) &&
    requireNamespace("pkgload", quietly = TRUE)
  if (!dev) skip_if_not(nzchar(system.file(package = "mysterycall")))
  code <- c(
    if (dev) sprintf("pkgload::load_all('%s', attach = FALSE, quiet = TRUE)",
                     gsub("\\\\", "/", root)),
    "stopifnot(!'package:mysterycall' %in% search())",
    "g <- mysterycall::mysterycall_geocode_city_state('Denver', 'CO')",
    "cat(sprintf('%.5f', g$lat))"
  )
  f <- tempfile(fileext = ".R")
  writeLines(code, f)
  out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), f,
                                  stdout = TRUE, stderr = TRUE))
  expect_identical(utils::tail(out, 1), "39.76185")
})
