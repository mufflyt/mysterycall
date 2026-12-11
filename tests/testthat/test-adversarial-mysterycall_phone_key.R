# Adversarial tests for mysterycall_phone_key()

test_that("formatting variants reduce to one key", {
  x <- c("(303) 724-2000", "303.724.2000", "303-724-2000", "+1 303 724 2000",
         "1-303-724-2000", "3037242000", "13037242000", " 303 724 2000 ",
         "303/724/2000", "+1(303)724-2000")
  expect_identical(mysterycall_phone_key(x), rep("3037242000", length(x)))
})

test_that("extensions are removed, never merged into the digits", {
  x <- c("303-724-2000 x12", "303-724-2000x12", "303-724-2000 ext 12",
         "303-724-2000 ext. 12", "303-724-2000 EXT.12", "303-724-2000 extension 4",
         "303-724-2000 #12", "303-724-2000#1234567")
  expect_identical(mysterycall_phone_key(x), rep("3037242000", length(x)))
})

test_that("wrong digit counts give NA", {
  x <- c("724-2000", "303724200", "30372420001", "23037242000", "303724200012345")
  expect_identical(mysterycall_phone_key(x), rep(NA_character_, length(x)))
})

test_that("NANP rules: area code and exchange start 2-9", {
  expect_true(is.na(mysterycall_phone_key("023-724-2000")))
  expect_true(is.na(mysterycall_phone_key("123-724-2000")))
  expect_true(is.na(mysterycall_phone_key("303-024-2000")))
  expect_true(is.na(mysterycall_phone_key("303-124-2000")))
  expect_identical(mysterycall_phone_key("203-224-2000"), "2032242000")
})

test_that("N11 service codes are refused as area code or exchange", {
  for (c3 in paste0(2:9, "11")) {
    expect_true(is.na(mysterycall_phone_key(paste0(c3, "-724-2000"))), info = c3)
    expect_true(is.na(mysterycall_phone_key(paste0("303-", c3, "-2000"))), info = c3)
  }
  expect_identical(mysterycall_phone_key("303-912-2000"), "3039122000")
})

test_that("555-01xx fictional numbers are refused but other 555 numbers pass", {
  expect_true(is.na(mysterycall_phone_key("303-555-0100")))
  expect_true(is.na(mysterycall_phone_key("303-555-0199")))
  expect_identical(mysterycall_phone_key("303-555-0200"), "3035550200")
  expect_identical(mysterycall_phone_key("303-555-1234"), "3035551234")
})

test_that("repeated-digit numbers are refused", {
  expect_true(is.na(mysterycall_phone_key("222-222-2222")))
  expect_true(is.na(mysterycall_phone_key("999 999 9999")))
  expect_identical(mysterycall_phone_key("222-222-2223"), "2222222223")
})

test_that("missing, blank and junk input give NA", {
  x <- c(NA, "", "   ", "none", "N/A", "unicode ☎ only", "٣٠٣")
  expect_identical(mysterycall_phone_key(x), rep(NA_character_, length(x)))
  expect_identical(mysterycall_phone_key(NA), NA_character_)
  expect_identical(mysterycall_phone_key(character(0)), character(0))
  expect_identical(mysterycall_phone_key(NULL), character(0))
})

test_that("factors and numbers are coerced", {
  expect_identical(mysterycall_phone_key(factor(c("303-724-2000", NA))),
                   c("3037242000", NA))
  expect_identical(mysterycall_phone_key(c(3037242000, NA)), c("3037242000", NA))
  expect_identical(mysterycall_phone_key(13037242000), "3037242000")
})

test_that("wrong types are refused", {
  expect_error(mysterycall_phone_key(list("303-724-2000")))
  expect_error(mysterycall_phone_key(TRUE))
  expect_error(mysterycall_phone_key(data.frame(a = 1)))
})

test_that("idempotent, length-preserving and order-invariant", {
  x <- c("(303) 724-2000 x5", NA, "303-555-0150", "+1 720 848 1000", "bad")
  k <- mysterycall_phone_key(x)
  expect_length(k, length(x))
  expect_identical(mysterycall_phone_key(k), k)
  rev_k <- mysterycall_phone_key(rev(x))
  expect_identical(rev_k, rev(k))
})

test_that("existing phone helpers keep their own (looser) rules", {
  expect_identical(mysterycall:::.mc_phone_digits("1-612-555-0100"), "6125550100")
  d <- data.frame(ph = "612-555-0100")
  expect_identical(mysterycall_cluster_id(d, "ph", phone_cols = "ph"), "6125550100")
})
