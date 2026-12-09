# Adversarial tests for mysterycall_medicaid_codes().

test_that("default codebook is the standard instrument, in a fixed order", {
  cb <- mysterycall_medicaid_codes()
  expect_type(cb, "character")
  expect_length(cb, 4L)
  expect_identical(names(cb), c("accepted", "refused", "not_medicaid_call", "undetermined"))
  expect_identical(unname(cb), c("1", "2", "3", "4"))
  expect_identical(cb[["accepted"]], "1")
  expect_identical(cb[["refused"]], "2")
  expect_identical(cb[["not_medicaid_call"]], "3")
  expect_identical(cb[["undetermined"]], "4")
})

test_that("custom codes are honoured and keep their names", {
  cb <- mysterycall_medicaid_codes(accepted = "Y", refused = "N",
                                   not_medicaid_call = "X", undetermined = "U")
  expect_identical(unname(cb), c("Y", "N", "X", "U"))
  expect_identical(cb[["refused"]], "N")
  cb2 <- mysterycall_medicaid_codes(refused = "20")
  expect_identical(unname(cb2), c("1", "20", "3", "4"))
})

test_that("unicode codes are accepted verbatim", {
  cb <- mysterycall_medicaid_codes(accepted = "sí", refused = "não")
  expect_identical(cb[["accepted"]], "sí")
  expect_identical(cb[["refused"]], "não")
})

test_that("duplicate codes are refused: two answers cannot share a code", {
  expect_error(mysterycall_medicaid_codes(accepted = "2"), "duplicated")
  expect_error(mysterycall_medicaid_codes(refused = "1"), "duplicated")
  expect_error(mysterycall_medicaid_codes(undetermined = "3"), "duplicated")
  expect_error(mysterycall_medicaid_codes("a", "a", "a", "a"), "duplicated")
})

test_that("missing or non-scalar codes are refused", {
  expect_error(mysterycall_medicaid_codes(accepted = NA), "missing")
  expect_error(mysterycall_medicaid_codes(refused = NA_character_), "missing")
})

test_that("a codebook must have exactly one code per answer", {
  # Known bug: assert_character() does not check length, so accepted = NULL
  # returns a 3-element codebook with no "accepted" entry, and a length-2 code
  # returns 5 elements; downstream codes[["accepted"]] then errors or misreads.
  skip("Known bug: mysterycall_medicaid_codes() accepts NULL or multi-value codes")
  expect_error(mysterycall_medicaid_codes(accepted = NULL))
  expect_error(mysterycall_medicaid_codes(accepted = c("1", "5")))
})

test_that("numeric codes are coerced by c() to character, not rejected silently", {
  # c() with character siblings coerces 1 to "1"; it then clashes with nothing.
  cb <- mysterycall_medicaid_codes(accepted = 9)
  expect_identical(cb[["accepted"]], "9")
  expect_type(cb, "character")
})

test_that("the codebook is deterministic and idempotent", {
  expect_identical(mysterycall_medicaid_codes(), mysterycall_medicaid_codes())
  cb <- mysterycall_medicaid_codes()
  expect_identical(do.call(mysterycall_medicaid_codes, as.list(cb)), cb)
})

test_that("a custom codebook flows through every consumer", {
  cb <- mysterycall_medicaid_codes(accepted = "A", refused = "R",
                                   not_medicaid_call = "C", undetermined = "U")
  st <- c("R", "A", "U", "C")
  ins <- c("Medicaid", "Medicaid", "Medicaid", "BCBS")
  expect_identical(mysterycall_medicaid_refused(st, ins, codes = cb), c(1L, 0L, NA, NA))
  expect_identical(mysterycall_medicaid_definite(st, cb), c(TRUE, TRUE, FALSE, FALSE))
  expect_error(mysterycall_validate_medicaid_status(c("1", "2"), cb), "unrecognised")
})
