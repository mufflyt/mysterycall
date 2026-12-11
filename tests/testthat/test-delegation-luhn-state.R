# Delegations that must not change outputs:
# * mysterycall_luhn_check() -> mysterynpi::npi_luhn_ok(), keeping NA -> FALSE.
# * mysterycall_assign_region()'s two-letter codes -> mufflyaccess state table.

luhn <- mysterycall:::mysterycall_luhn_check

# The pre-1.7.0 hand-written implementation, frozen here as the oracle.
luhn_old <- function(npi) {
  s <- gsub("[^0-9]", "", as.character(npi))
  ok <- !is.na(s) & grepl("^[12][0-9]{9}$", s)
  out <- rep(FALSE, length(s))
  if (any(ok)) {
    v <- s[ok]
    base <- paste0("80840", substr(v, 1, 9))
    digs <- vapply(1:14, function(j) as.integer(substr(base, j, j)), integer(length(v)))
    dim(digs) <- c(length(v), 14L)
    even <- seq(2L, 14L, by = 2L)
    digs[, even] <- digs[, even] * 2L
    digs[digs > 9L] <- digs[digs > 9L] - 9L
    check <- (10L - (as.integer(rowSums(digs)) %% 10L)) %% 10L
    out[ok] <- check == as.integer(substr(v, 10, 10))
  }
  out
}

test_that("luhn: known valid and invalid NPIs", {
  expect_true(luhn("1234567893"))
  expect_false(luhn("1234567890"))
  expect_false(luhn("9999999999"))
  expect_false(luhn("0103000788"))  # passes Luhn, wrong leading digit
  expect_true(luhn(1234567893))
  expect_true(luhn("123-456-7893"))
  expect_true(luhn(" 1234567893 "))
})

test_that("luhn: NA is FALSE, not NA", {
  expect_identical(luhn(NA), FALSE)
  expect_identical(luhn(NA_character_), FALSE)
  expect_identical(luhn(c("1234567893", NA)), c(TRUE, FALSE))
  expect_false(anyNA(luhn(c(NA, "", "abc", "12345"))))
})

test_that("luhn: malformed input is FALSE", {
  expect_identical(luhn(c("", "abc", "12345", "12345678931", "123456789")),
                   rep(FALSE, 5))
  expect_identical(luhn(character(0)), logical(0))
})

test_that("luhn: identical to the frozen implementation over many inputs", {
  set.seed(20261209)
  draws <- c(sprintf("%010.0f", runif(3000, 1e9, 3e9 - 1)),
             sprintf("%010.0f", runif(500, 0, 1e10 - 1)),
             "1234567893", "123-456-7893", NA, "", "x", "12345", " 1234567893",
             "1.234567893e9", "12345678931")
  expect_identical(luhn(draws), luhn_old(draws))
  expect_true(sum(luhn(draws)) > 100)  # the sample really contains valid NPIs
})

test_that("luhn: agrees with mysterynpi except on NA", {
  x <- c("1234567893", "1234567890", "0103000788", NA)
  ref <- mysterynpi::npi_luhn_ok(x)
  expect_identical(luhn(x)[1:3], ref[1:3])
  expect_true(is.na(ref[4]))
  expect_false(luhn(x)[4])
})

# ---- state codes -------------------------------------------------------------

state_abbr_old <- c(
  AK = "Alaska", AL = "Alabama", AR = "Arkansas", AZ = "Arizona",
  CA = "California", CO = "Colorado", CT = "Connecticut",
  DC = "District of Columbia", DE = "Delaware", FL = "Florida",
  GA = "Georgia", GU = "Guam", HI = "Hawaii", IA = "Iowa",
  ID = "Idaho", IL = "Illinois", IN = "Indiana", KS = "Kansas",
  KY = "Kentucky", LA = "Louisiana", MA = "Massachusetts",
  MD = "Maryland", ME = "Maine", MI = "Michigan", MN = "Minnesota",
  MO = "Missouri", MS = "Mississippi", MT = "Montana",
  NC = "North Carolina", ND = "North Dakota", NE = "Nebraska",
  NH = "New Hampshire", NJ = "New Jersey", NM = "New Mexico",
  NV = "Nevada", NY = "New York", OH = "Ohio", OK = "Oklahoma",
  OR = "Oregon", PA = "Pennsylvania", PR = "Puerto Rico",
  RI = "Rhode Island", SC = "South Carolina", SD = "South Dakota",
  TN = "Tennessee", TX = "Texas", UT = "Utah", VA = "Virginia",
  VI = "U.S. Virgin Islands", VT = "Vermont", WA = "Washington",
  WI = "Wisconsin", WV = "West Virginia", WY = "Wyoming"
)
codes <- c(state.abb, "DC", "PR")

test_that("all 50 states + DC + PR: code and full name map to the same region", {
  expect_length(codes, 52L)
  for (sys in c("acog", "aao_hns", "census")) {
    by_code <- mysterycall_assign_region(codes, sys)
    by_name <- mysterycall_assign_region(unname(state_abbr_old[codes]), sys)
    expect_identical(by_code, by_name, info = sys)
  }
})

test_that("all 50 states + DC + PR: code lookup equals the frozen table, every system", {
  for (sys in c("acog", "aao_hns", "census")) {
    want <- mysterycall_assign_region(unname(state_abbr_old[codes]), sys)
    expect_identical(mysterycall_assign_region(tolower(codes), sys), want, info = sys)
    expect_identical(mysterycall_assign_region(paste0(" ", codes, " "), sys), want, info = sys)
    expect_identical(mysterycall_assign_region(factor(codes), sys), want, info = sys)
  }
})

test_that("no state, DC or PR code falls to Unknown under the census system unless it did before", {
  out <- mysterycall_assign_region(codes, "census")
  expect_identical(sum(out == "Unknown"), 1L)  # PR has no census region
  expect_identical(out[codes == "PR"], "Unknown")
  expect_identical(out[codes == "CO"], "West")
  expect_identical(out[codes == "DC"], "South")
})

test_that("territories and unknown codes keep their old outcome", {
  odd <- c("GU", "VI", "AS", "MP", "XX", "ZZ", "", NA, "C.", "U", "USA")
  for (sys in c("acog", "aao_hns", "census")) {
    old_norm <- vapply(odd, function(s) {
      if (is.na(s)) return(NA_character_)
      s <- trimws(s)
      if (nchar(s) == 2L && toupper(s) %in% names(state_abbr_old)) state_abbr_old[[toupper(s)]]
      else s
    }, character(1), USE.NAMES = FALSE)
    # Look the old normalised names up directly: re-normalising them would
    # title-case "U.S. Virgin Islands", which the old code path never did.
    map <- switch(sys, acog = mysterycall:::.mc_acog_map,
                  aao_hns = mysterycall:::.mc_aao_hns_map,
                  census = mysterycall:::.mc_census_map)
    want <- unname(map[old_norm])
    want[is.na(want)] <- "Unknown"
    expect_identical(mysterycall_assign_region(odd, sys), want, info = sys)
  }
})

test_that("territory codes resolve as before", {
  expect_identical(mysterycall_assign_region("VI", "aao_hns"), "District 4")
  expect_identical(mysterycall_assign_region("GU", "aao_hns"), "District 8")
  expect_identical(mysterycall_assign_region(c("vi", " gu "), "aao_hns"), c("District 4", "District 8"))
})

test_that("custom na_label and mixed formats", {
  expect_identical(mysterycall_assign_region(c("CO", "Texas", "new york", "XX", NA),
                                             "census", na_label = "?"),
                   c("West", "South", "Northeast", "?", "?"))
  expect_identical(mysterycall_assign_region(character(0)), character(0))
})
