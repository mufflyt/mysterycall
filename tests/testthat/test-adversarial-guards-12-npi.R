# Error class 12: NPI lookup bugs (numeric-only checks, global na.omit,
# first-result selection).

test_that("validate_npi accepts character NPIs and keeps rows with other NAs", {
  d <- data.frame(npi = c("1234567893", "1234567890", NA, "123-456-7893"),
                  first = c(NA, "B", "C", "D"), stringsAsFactors = FALSE)
  out <- suppressMessages(mysterycall_validate_npi(d))
  expect_identical(out$npi, c("1234567893", "1234567893"))
  expect_true(is.na(out$first[1]))         # an NA elsewhere does not drop the row
  num <- suppressMessages(mysterycall_validate_npi(data.frame(npi = 1234567893)))
  expect_identical(num$npi, "1234567893")
})

test_that("the package checksum is mysterynpi's", {
  x <- c("1234567893", "1234567890", "0103000788")
  expect_identical(mysterycall_luhn_check(x), !is.na(mysterynpi::npi_luhn_ok(x)) &
                     mysterynpi::npi_luhn_ok(x))
})

test_that("name search keeps every candidate NPI rather than the first", {
  # Static check: the search keeps distinct NPIs and never slices one row.
  src <- deparse(body(mysterycall_search_and_process_npi))
  expect_false(any(grepl("slice\\(1|head\\(.*1\\)|\\[1, \\]", src)))
  expect_true(any(grepl("distinct", src)))
})
