# Retrieve the bundled city/state -> lat/long lookup. Lazy data lives in the
# namespace's lazydata env, not the namespace itself, so get(asNamespace())
# only found it when library(mysterycall) had put it on the search path. `::`
# reads lazydata directly, installed or under devtools::load_all().
# Rows with a blank or missing city are dropped: one NJ row had city NA, and
# any blank/"NA" input city matched it and got real coordinates.
.mc_city_coords <- function() {
  ref <- mysterycall::city_state_to_lat_long
  ref[!.mc_blank_city(ref$city), , drop = FALSE]
}

# TRUE for NA, empty, whitespace-only, or the literal string "NA".
.mc_blank_city <- function(x) {
  x <- toupper(trimws(as.character(x)))
  is.na(x) | !nzchar(x) | x == "NA"
}

#' Look up latitude/longitude for city + state
#'
#' A lightweight geocoder for the common case where a provider roster carries a
#' city and a two-letter state but no coordinates. It joins against the package's
#' bundled `city_state_to_lat_long` table (roughly 32,000 US places), so it needs
#' no network and no API key -- enough to seed a distance caliper for matched
#' sampling or to QC how far apart matched practices sit. For rooftop-accurate
#' geocoding of full street addresses, use a dedicated geocoding service instead.
#'
#' @param city Character vector of city names (case/space-insensitive).
#' @param state Character vector of two-letter state abbreviations, the same
#'   length as `city`.
#' @param overrides Optional data frame of manual coordinates for places the
#'   bundled table misses (townships, renamed municipalities). Must have columns
#'   `city`, `state`, `lat`, `lon`; matched case-insensitively and applied on top
#'   of the table lookup.
#'
#' @return A tibble with columns `city`, `state` (both upper-cased/trimmed),
#'   `lat`, `lon`. Unmatched rows get `NA` coordinates, as do rows whose city
#'   is missing, blank, whitespace-only, or the literal string `"NA"` (a state
#'   alone never resolves to coordinates).
#'
#' @examples
#' mysterycall_geocode_city_state(c("Denver", "Boston"), c("CO", "MA"))
#' @export
mysterycall_geocode_city_state <- function(city, state, overrides = NULL) {
  city  <- toupper(trimws(as.character(city)))
  state <- toupper(trimws(as.character(state)))
  if (length(state) != length(city)) {
    stop("`city` and `state` must have the same length.", call. = FALSE)
  }

  ref <- .mc_city_coords()
  ref_key <- paste(toupper(trimws(ref$city)), toupper(trimws(ref$state)),
                   sep = "\r")
  keep <- !duplicated(ref_key)
  ref <- ref[keep, , drop = FALSE]
  ref_key <- ref_key[keep]

  idx <- match(paste(city, state, sep = "\r"), ref_key)
  idx[.mc_blank_city(city)] <- NA_integer_
  lat <- ref$lat[idx]
  lon <- ref$long[idx]

  if (!is.null(overrides)) {
    checkmate::assert_data_frame(overrides)
    checkmate::assert_subset(c("city", "state", "lat", "lon"), names(overrides))
    ok <- paste(toupper(trimws(overrides$city)), toupper(trimws(overrides$state)),
                sep = "\r")
    hit <- match(paste(city, state, sep = "\r"), ok)
    has <- !is.na(hit) & !.mc_blank_city(city)
    lat[has] <- overrides$lat[hit[has]]
    lon[has] <- overrides$lon[hit[has]]
  }

  tibble::tibble(city = city, state = state, lat = lat, lon = lon)
}

# Haversine core: element-wise, NA in -> NA out, no validation.
.mc_haversine_core <- function(lat1, lon1, lat2, lon2) {
  r <- 3959  # mean Earth radius, miles
  p1 <- lat1 * pi / 180
  p2 <- lat2 * pi / 180
  dphi <- (lat2 - lat1) * pi / 180
  dlam <- (lon2 - lon1) * pi / 180
  a <- sin(dphi / 2)^2 + cos(p1) * cos(p2) * sin(dlam / 2)^2
  # pmin guards a > 1 from floating-point error at antipodes.
  r * 2 * atan2(sqrt(pmin(a, 1)), sqrt(pmax(1 - a, 0)))
}

# Nearest-neighbour variant for matching: one point to many, a missing
# coordinate is infinitely far so it can never be the closest candidate.
.mc_haversine_miles <- function(lat1, lon1, lat2, lon2) {
  if (is.na(lat1) || is.na(lon1)) return(rep(Inf, length(lat2)))
  d <- .mc_haversine_core(lat1, lon1, lat2, lon2)
  d[is.na(d)] <- Inf
  d
}

#' Great-circle distance in miles
#'
#' Haversine distance between two sets of points on a sphere of radius 3,959
#' miles (the mean Earth radius). Used for travel-distance covariates, matched
#' control calipers, and "nearest clinic" summaries.
#'
#' @section Missing values:
#'   One policy: a missing coordinate gives a missing distance (`NA` in, `NA`
#'   out), element by element. Returning `Inf` (so a missing point is never the
#'   nearest) is right inside a nearest-neighbour search but wrong as a
#'   reported distance, where it would pass `is.finite()` checks as a real
#'   value in `max()` and distort means; returning `0` would be worse. An `NA`
#'   forces the caller to decide, and `mean(..., na.rm = TRUE)` makes the
#'   decision visible.
#'
#' @param lat1,lon1 Numeric vectors: latitude (degrees, -90 to 90) and
#'   longitude (degrees, -180 to 180) of the first points.
#' @param lat2,lon2 Numeric vectors: the second points, same units.
#'
#' @details All four vectors are recycled to the longest length; each must have
#'   that length or length 1, otherwise it is an error (silent partial
#'   recycling is how a lat/lon column ends up paired with the wrong row).
#'   Coordinates outside the valid ranges are an error, which also catches
#'   swapped latitude and longitude for most of the Americas (a longitude such
#'   as -104.99 is not a valid latitude). Swaps that stay in range cannot be
#'   detected.
#'
#' @return Numeric vector of distances in miles, the recycled length.
#'   Zero-length input returns `numeric(0)`.
#'
#' @export
#'
#' @examples
#' # Denver to Boulder, about 24 miles
#' mysterycall_haversine_miles(39.7392, -104.9903, 40.0150, -105.2705)
#'
#' # One origin to several destinations; a missing destination stays NA
#' mysterycall_haversine_miles(39.7392, -104.9903,
#'                             c(40.0150, 38.8339, NA),
#'                             c(-105.2705, -104.8214, -105))
mysterycall_haversine_miles <- function(lat1, lon1, lat2, lon2) {
  args <- list(lat1 = lat1, lon1 = lon1, lat2 = lat2, lon2 = lon2)
  for (nm in names(args)) {
    lim <- if (startsWith(nm, "lat")) 90 else 180
    checkmate::assert_numeric(args[[nm]], lower = -lim, upper = lim,
                              finite = TRUE, .var.name = nm)
  }
  lens <- lengths(args)
  n <- if (any(lens == 0L)) 0L else max(lens)
  if (any(!lens %in% c(1L, n))) {
    stop(sprintf("Coordinate lengths must be equal or 1; got %s.",
                 paste(sprintf("%s = %d", names(lens), lens), collapse = ", ")),
         call. = FALSE)
  }
  if (n == 0L) return(numeric(0))
  args <- lapply(args, function(v) as.numeric(rep_len(v, n)))
  .mc_haversine_core(args$lat1, args$lon1, args$lat2, args$lon2)
}
