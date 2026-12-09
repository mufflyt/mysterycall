# The REDCap `transfers` field is a 1-4 dropdown, not a count:
# 1 = none, 2 = one, 3 = two, 4 = more than two. Reading the code as the
# count is off by one on every row.

dec <- mysterycall_decode_redcap_transfers

test_that("golden table across every documented code", {
  d <- dec(c(1, 2, 3, 4, NA))
  expect_s3_class(d, "data.frame")
  expect_named(d, c("transfers", "transfers_censored"))
  expect_identical(d$transfers, c(0L, 1L, 2L, 3L, NA))
  expect_identical(d$transfers_censored, c(FALSE, FALSE, FALSE, TRUE, FALSE))
})

test_that("the decode is never a no-op (the original bug)", {
  d <- dec(1:4)
  expect_false(identical(d$transfers, 1:4))
  expect_identical(d$transfers, 0:3)
  expect_true(all(d$transfers == (1:4) - 1L))
})

test_that("code 4 is censored at 3, codes 1-3 are exact", {
  expect_identical(dec(4)$transfers, 3L)
  expect_true(dec(4)$transfers_censored)
  expect_false(any(dec(c(1, 2, 3))$transfers_censored))
  expect_identical(sum(dec(c(4, 4, 1))$transfers_censored), 2L)
})

test_that("missing is missing, not censored and not zero", {
  d <- dec(c(NA, NA))
  expect_identical(d$transfers, c(NA_integer_, NA_integer_))
  expect_identical(d$transfers_censored, c(FALSE, FALSE))
  expect_identical(dec(NA)$transfers, NA_integer_)
  expect_identical(dec(c("", "  ", NA))$transfers, rep(NA_integer_, 3))
})

test_that("integer, double, character codes and factors agree", {
  ref <- dec(c(1L, 2L, 3L, 4L))
  expect_identical(dec(c(1, 2, 3, 4)), ref)
  expect_identical(dec(c("1", "2", "3", "4")), ref)
  expect_identical(dec(c(" 1", "2 ", " 3 ", "4")), ref)
  expect_identical(dec(factor(c("1", "2", "3", "4"))), ref)
})

test_that("a factor is read by its labels, never by its internal codes", {
  f <- factor(c("4", "1"), levels = c("4", "1"))  # internal codes 1, 2
  expect_identical(dec(f)$transfers, c(3L, 0L))
  f2 <- factor(c("No transfers", "More than two transfers"))
  expect_identical(dec(f2)$transfers, c(0L, 3L))
})

test_that("REDCap labels decode like codes, ignoring case and whitespace", {
  d <- dec(c("No transfers", "One transfer", "Two transfers", "More than two transfers"))
  expect_identical(d$transfers, 0:3)
  expect_identical(d$transfers_censored, c(FALSE, FALSE, FALSE, TRUE))
  expect_identical(dec(c("no TRANSFERS", "  one transfer  "))$transfers, c(0L, 1L))
  expect_identical(dec(c("1", "One transfer", NA))$transfers, c(0L, 1L, NA))
})

test_that("values outside the dropdown are refused, not shifted", {
  expect_error(dec(0), "1-4")
  expect_error(dec(5), "1-4")
  expect_error(dec(-1), "1-4")
  expect_error(dec(2.5), "1-4")
  expect_error(dec(c(1, 2, 7)), "1 value")
  expect_error(dec(c(0, 0, 9)), "3 value")
  expect_error(dec("0"), "1-4")
  expect_error(dec("three"), "three")
  expect_error(dec("1.0"), "1-4")
  expect_error(dec(Inf), "1-4")
  expect_error(dec(c(1, NaN)), NA)  # NaN is missing
  expect_error(dec("no transfer"), "1-4")  # singular label is not the REDCap label
})

test_that("the error points at an already-counted column", {
  expect_error(dec(c(0, 1, 2)), "already holds a count")
})

test_that("wrong types are refused", {
  expect_error(dec(list(1, 2)))
  expect_error(dec(TRUE), "logical")
  expect_error(dec(as.Date("2026-01-01")))
  expect_identical(dec(c(NA, NA))$transfers, c(NA_integer_, NA_integer_))
})

test_that("zero-length and length are preserved", {
  d <- dec(integer(0))
  expect_identical(nrow(d), 0L)
  expect_identical(d$transfers, integer(0))
  expect_identical(d$transfers_censored, logical(0))
  expect_identical(nrow(dec(character(0))), 0L)
  expect_identical(nrow(dec(rep(c(1, 4), 50))), 100L)
})

test_that("duplicates and order are preserved", {
  x <- c(4, 1, 4, 2, 2, 3, 1)
  expect_identical(dec(x)$transfers, as.integer(x) - 1L)
  expect_identical(dec(rev(x))$transfers, rev(dec(x)$transfers))
})

test_that("decoding a decoded count is refused (not idempotent by design)", {
  once <- dec(c(1, 2, 3, 4))$transfers  # 0:3
  expect_error(dec(once), "1-4")
})

# ---- mysterycall_clean_data() integration -----------------------------------

raw <- data.frame(
  phone = c("1", "2", "3", "4", "5"),
  transfers = c(1, 2, 3, 4, NA),
  stringsAsFactors = FALSE
)
clean <- function(...) suppressMessages(mysterycall_clean_data(
  raw, age_col = NULL, wait_col = NULL, insurance_col = NULL, gender_col = NULL,
  credential_col = NULL, academic_col = NULL, rurality_col = NULL,
  central_col = NULL, fill_cols = character(0), drop_pii = FALSE, ...))

test_that("clean_data decodes transfers_col by default", {
  out <- clean(transfers_col = "transfers")
  expect_identical(out$transfers, c(0L, 1L, 2L, 3L, NA))
  expect_identical(out$transfers_censored, c(FALSE, FALSE, FALSE, TRUE, FALSE))
})

test_that("clean_data transfers_coding = 'count' keeps the old behaviour", {
  out <- clean(transfers_col = "transfers", transfers_coding = "count")
  expect_identical(out$transfers, c(1, 2, 3, 4, NA))
  expect_false("transfers_censored" %in% names(out))
})

test_that("clean_data without transfers_col is unchanged", {
  out <- clean()
  expect_identical(out$transfers, c(1, 2, 3, 4, NA))
  expect_false("transfers_censored" %in% names(out))
})

test_that("clean_data refuses a count column under the redcap coding", {
  r2 <- raw; r2$transfers <- c(0, 1, 2, 0, 5)
  expect_error(suppressMessages(mysterycall_clean_data(
    r2, age_col = NULL, transfers_col = "transfers", fill_cols = character(0))), "1-4")
})

test_that("clean_data skips a transfers_col that is absent, with a message", {
  expect_message(mysterycall_clean_data(raw, age_col = NULL, transfers_col = "nope",
                                        fill_cols = character(0)),
                 "not found; skipping decode")
})

test_that("clean_data rejects an unknown transfers_coding", {
  expect_error(clean(transfers_col = "transfers", transfers_coding = "raw"))
})

test_that("keep_identifiers decodes too", {
  out <- suppressMessages(mysterycall_clean_data_keep_identifiers(
    raw, age_col = NULL, transfers_col = "transfers", fill_cols = character(0)))
  expect_identical(out$transfers, c(0L, 1L, 2L, 3L, NA))
  expect_true("phone" %in% names(out))
})
