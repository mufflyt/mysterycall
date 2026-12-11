# mysterycall_strip_suite() must end a unit designator at a word boundary.
# Before 1.7.0 the pattern had no boundary after the designator, so FL matched
# the start of FLAGLER and \w+ ate the rest: "100 Flagler St" keyed to
# "100 ST" and agreed with "100 Florida St". Fixtures follow the private_equity
# address_key() regression set (TESTING_LEDGER defect #1).

ss <- function(x) mysterycall:::mysterycall_strip_suite(x)
agree <- function(a, b) mysterycall_street_addresses_agree(a, b)

test_that("regression: designator words as street-name prefixes are kept whole", {
  expect_identical(ss("100 Flagler St"), "100 FLAGLER ST")
  expect_identical(ss("100 Florida St"), "100 FLORIDA ST")
  expect_identical(ss("100 Fleet St"), "100 FLEET ST")
  expect_identical(ss("100 Flamingo Ave"), "100 FLAMINGO AVE")
  expect_identical(ss("100 Floral Dr"), "100 FLORAL DR")
  expect_identical(ss("12 Stewart Ave"), "12 STEWART AVE")
  expect_identical(ss("12 Stevens Rd"), "12 STEVENS RD")
  expect_identical(ss("12 Sterling Way"), "12 STERLING WAY")
  expect_identical(ss("12 Steele St"), "12 STEELE ST")
  expect_identical(ss("5 Unity Blvd"), "5 UNITY BLVD")
  expect_identical(ss("5 United Way"), "5 UNITED WAY")
  expect_identical(ss("5 University Ave"), "5 UNIVERSITY AVE")
  expect_identical(ss("5 Roomy Ln"), "5 ROOMY LN")
  expect_identical(ss("5 Rooms Rd"), "5 ROOMS RD")
  expect_identical(ss("5 Rmore Rd"), "5 RMORE RD")
  expect_identical(ss("12 Aptos Way"), "12 APTOS WAY")
  expect_identical(ss("12 Apartmentville Rd"), "12 APARTMENTVILLE RD")
  expect_identical(ss("12 Suiteland Pkwy"), "12 SUITELAND PKWY")
})

test_that("regression: distinct streets no longer agree", {
  expect_false(agree("100 Flagler St", "100 Florida St"))
  expect_false(agree("100 Flagler St", "100 Flamingo Ave"))
  expect_false(agree("100 Flagler St", "100 Fleet St"))
  expect_false(agree("12 Stewart Ave", "12 Stevens Ave"))
  expect_false(agree("12 Stewart Ave", "12 Sterling Ave"))
  expect_false(agree("5 Unity Blvd", "5 University Blvd"))
  expect_false(agree("5 Roomy Ln", "5 Rooms Ln"))
  expect_false(agree("100 Deptford Rd", "100 Depot Rd"))
})

test_that("a whole designator word used as a street name keeps it when a suffix follows", {
  expect_identical(ss("100 Unit St"), "100 UNIT ST")
  expect_identical(ss("100 Room St"), "100 ROOM ST")
  expect_identical(ss("100 Floor Ave"), "100 FLOOR AVE")
  expect_identical(ss("100 Suite Rd"), "100 SUITE RD")
  expect_false(agree("100 Unit St", "100 Room St"))
  expect_identical(ss("100 Unit St Unit 4"), "100 UNIT ST")
})

test_that("street names that begin with a designator do not collapse to the number", {
  streets <- c("Flagler", "Florida", "Fleet", "Stewart", "Stevens", "Unity",
               "Roomy", "Aptos", "Suiteland", "Unit", "Room")
  out <- ss(paste("100", streets, "St"))
  expect_false(any(out == "100 ST"))
  expect_identical(out, paste("100", toupper(streets), "ST"))
})

test_that("true suites are removed", {
  expect_identical(ss("100 Main St Ste 200"), "100 MAIN ST")
  expect_identical(ss("100 Main St Suite #5"), "100 MAIN ST")
  expect_identical(ss("100 Main St Suite 400"), "100 MAIN ST")
  expect_identical(ss("100 Main St FL 3"), "100 MAIN ST")
  expect_identical(ss("100 Main St Floor 3"), "100 MAIN ST")
  expect_identical(ss("100 Main St Rm 12B"), "100 MAIN ST")
  expect_identical(ss("100 Main St Room 12"), "100 MAIN ST")
  expect_identical(ss("100 Main St Apt 4B"), "100 MAIN ST")
  expect_identical(ss("100 Main St Apartment 4B"), "100 MAIN ST")
  expect_identical(ss("100 Main St Unit 7"), "100 MAIN ST")
  expect_identical(ss("100 Main St Ste. 200"), "100 MAIN ST")
  expect_identical(ss("100 Main St, Suite 200"), "100 MAIN ST")
  expect_identical(ss("100 Main St #200"), "100 MAIN ST")
})

test_that("a designator glued to its number is still removed", {
  expect_identical(ss("100 Main St Ste100"), "100 MAIN ST")
  expect_identical(ss("100 Main St Rm12B"), "100 MAIN ST")
  expect_identical(ss("100 Main St FL3"), "100 MAIN ST")
  expect_identical(ss("100 Main St Suite#5"), "100 MAIN ST")
})

test_that("plural and long-form designators that the old pattern consumed still go", {
  # The old unbounded pattern removed "SUITES 200" via SUITE + "S"; keeping
  # that outcome needs SUITES/STES/APTS/FLR listed explicitly.
  expect_identical(ss("100 Main St Suites 200"), "100 MAIN ST")
  expect_identical(ss("100 Main St Stes 200"), "100 MAIN ST")
  expect_identical(ss("100 Main St Apts 4"), "100 MAIN ST")
  expect_identical(ss("100 Main St, Flr 2"), "100 MAIN ST")
})

test_that("street-name prefix and a true suite in one address", {
  expect_identical(ss("100 Flagler St Ste 200"), "100 FLAGLER ST")
  expect_identical(ss("100 Unity Blvd Unit 7"), "100 UNITY BLVD")
  expect_identical(ss("12 Stewart Ave Rm 3"), "12 STEWART AVE")
  expect_identical(ss("5 Roomy Ln Room 9"), "5 ROOMY LN")
  expect_true(agree("100 Flagler St Ste 200", "100 Flagler St Suite 900"))
  expect_false(agree("100 Flagler St Ste 200", "100 Florida St Ste 200"))
})

test_that("case and whitespace do not matter", {
  expect_identical(ss("100 flagler st"), "100 FLAGLER ST")
  expect_identical(ss("100 FLAGLER ST"), "100 FLAGLER ST")
  expect_identical(ss("  100   Flagler   St   suite   5 "), "100 FLAGLER ST")
  expect_identical(ss("100 main st sTe 9"), "100 MAIN ST")
})

test_that("idempotent", {
  x <- c("100 Flagler St Ste 200", "5 Unity Blvd", "100 Main St Rm 12B",
         "12 Stewart Ave", "100 Main St Suites 200")
  once <- ss(x)
  expect_identical(ss(once), once)
})

test_that("vectorised, NA and empty input", {
  expect_identical(ss(character(0)), character(0))
  expect_length(ss(c("100 Flagler St", NA, "")), 3L)
  expect_identical(ss(c("100 Flagler St", "100 Main St Ste 1"))[1], "100 FLAGLER ST")
  expect_true(is.na(ss(NA_character_)))
})

test_that("unit-normaliser no longer splits words that start with a designator", {
  nu <- function(x) mysterycall:::mysterycall_normalize_units(x)$addr1
  expect_identical(nu("5 Unity Blvd"), "5 UNITY BLVD")
  expect_identical(nu("5 Roomy Ln"), "5 ROOMY LN")
  expect_identical(nu("5 Flooring Way"), "5 FLOORING WAY")
  expect_identical(nu("5 Suiteland Pkwy"), "5 SUITELAND PKWY")
  expect_identical(nu("12 Aptos Way"), "12 APTOS WAY")
  expect_identical(nu("100 Main St Suite 100"), "100 MAIN ST STE 100")
  expect_identical(nu("100 Main St Floor 3"), "100 MAIN ST FL 3")
  expect_identical(nu("100 Main St Room 3"), "100 MAIN ST RM 3")
  expect_identical(nu("100 Main St Unit 3"), "100 MAIN ST UNIT 3")
})

test_that("address agreement keeps department words that only start with DEPT", {
  expect_false(agree("100 Deptford Rd", "100 Main Rd"))
  expect_true(agree("100 Main St Dept 12", "100 Main St"))
})

test_that("multi-number suites are removed whole, whatever the separator", {
  # Before this fix "STE &110&115" keyed to "STE 110 115": the stripper only
  # took one unit token, so the designator and the extra numbers survived.
  expect_identical(ss("100 Main St STE &110&115"), "100 MAIN ST")
  expect_identical(ss("100 Main St Ste 110&115"), "100 MAIN ST")
  expect_identical(ss("100 Main St Ste 110 & 115"), "100 MAIN ST")
  expect_identical(ss("100 Main St Suite 110/115"), "100 MAIN ST")
  expect_identical(ss("100 Main St Suite 110 / 115"), "100 MAIN ST")
  expect_identical(ss("100 Main St Ste 110-115"), "100 MAIN ST")
  expect_identical(ss("100 Main St Ste 110 - 115"), "100 MAIN ST")
  expect_identical(ss("100 Main St Ste 110, 115"), "100 MAIN ST")
  expect_identical(ss("100 Main St Ste 110,115"), "100 MAIN ST")
  expect_identical(ss("100 Main St #110 & 115"), "100 MAIN ST")
  expect_identical(ss("100 Main St #110&115"), "100 MAIN ST")
  expect_identical(ss("100 Main St #110/#115"), "100 MAIN ST")
  expect_identical(ss("100 Main St Ste 110 / 115 / 120"), "100 MAIN ST")
  expect_identical(ss("100 Main St Suite 110A & 110B"), "100 MAIN ST")
  expect_identical(ss("100 Main St Suites 110 & 115"), "100 MAIN ST")
  expect_identical(ss("100 Main St Rm 3 & 4"), "100 MAIN ST")
  expect_identical(ss("100 Main St Fl 2-3"), "100 MAIN ST")
  expect_identical(ss("100 Main St Unit 7/8"), "100 MAIN ST")
})

test_that("multi-number suites leave no fragment in the street key", {
  key <- function(x) mysterycall_street_address_key(x)$normalized
  expect_identical(key("100 Main St STE &110&115"), "100 MAIN ST")
  expect_identical(key("100 Main St Ste 110&115"), "100 MAIN ST")
  expect_identical(key("100 Main St Suite 110/115"), "100 MAIN ST")
  expect_identical(key("100 Main St Ste 110-115"), "100 MAIN ST")
  expect_identical(key("100 Main St Ste 110, 115"), "100 MAIN ST")
  expect_identical(key("100 Main St #110 & 115"), "100 MAIN ST")
  expect_true(agree("100 Main St STE &110&115", "100 Main St"))
  expect_true(agree("100 Main St Ste 110-115", "100 Main St Suite 300"))
})

test_that("multi-number suite handling keeps the word-boundary fix", {
  expect_identical(ss("100 Flagler St Ste 110&115"), "100 FLAGLER ST")
  expect_identical(ss("100 Flagler St Ste 1&2"), "100 FLAGLER ST")
  expect_identical(ss("5 Unity Blvd Unit 7/8"), "5 UNITY BLVD")
  expect_identical(ss("12 Stewart Ave Ste 110-115"), "12 STEWART AVE")
  expect_false(agree("100 Flagler St Ste 110&115", "100 Florida St Ste 110&115"))
  expect_false(agree("12 Stewart Ave Ste 1/2", "12 Stevens Ave Ste 1/2"))
})

test_that("only unit-shaped numbers after a separator are eaten", {
  # A city word or a five-digit ZIP after the suite is not a unit number.
  expect_match(ss("100 Main St Ste 110 & 115, Denver"), "DENVER$")
  expect_match(ss("100 Main St Ste 200, 80202"), "80202$")
  expect_false(grepl("110|115", ss("100 Main St Ste 110 & 115, Denver")))
  # A street address is not mistaken for a suite list.
  expect_identical(ss("100-102 Main St"), "100-102 MAIN ST")
  expect_identical(ss("100 & 102 Main St"), "100 & 102 MAIN ST")
})

test_that("multi-number stripping is idempotent", {
  x <- c("100 Main St STE &110&115", "100 Main St #110 & 115",
         "100 Main St Ste 110 & 115, Denver")
  once <- ss(x)
  expect_identical(ss(once), once)
})
