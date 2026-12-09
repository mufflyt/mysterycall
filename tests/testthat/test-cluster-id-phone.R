# mysterycall_cluster_id(phone_cols =): physicians sharing a scheduling line
# share a cluster (private_equity build_phone_cluster_vars.R).

cid <- mysterycall_cluster_id

test_that("formatting variants of one line become one cluster", {
  d <- data.frame(ph = c("(612) 555-0100", "612.555.0100", "612-555-0100",
                         "+1 612 555 0100", "1-612-555-0100", "6125550100",
                         "612 555 0100 x 22", "612-555-0100 ext. 4",
                         "612-555-0100 extension 19", "612-555-0100X7"))
  out <- cid(d, "ph", phone_cols = "ph")
  expect_identical(out, rep("6125550100", 10))
  expect_length(unique(out), 1L)
})

test_that("different lines stay different", {
  d <- data.frame(ph = c("612-555-0100", "612-555-0101", "651-555-0100"))
  expect_identical(cid(d, "ph", phone_cols = "ph"),
                   c("6125550100", "6125550101", "6515550100"))
})

test_that("unusable phones fall through to the next column", {
  d <- data.frame(ph   = c("612-555-0100", NA, "", "555-0100", "22345678901", "n/a"),
                  addr = c("A", "B", "C", "D", "E", "F"))
  out <- cid(d, c("ph", "addr"), phone_cols = "ph")
  expect_identical(out, c("6125550100", "B", "C", "D", "E", "F"))
})

test_that("unresolved rows get singletons, never a shared NA cluster", {
  d <- data.frame(ph = c(NA, "bad", "612-555-0100", ""), addr = c(NA, "", "X", NA))
  out <- cid(d, c("ph", "addr"), phone_cols = "ph")
  expect_identical(out, c("solo_1", "solo_2", "6125550100", "solo_4"))
  expect_false(any(is.na(out)))
})

test_that("the shared-scheduler case from the fielded sample", {
  # Four physicians, four distinct dialed numbers, one practice line.
  docs <- data.frame(
    npi    = c("1", "2", "3", "4", "5"),
    dialed = c("612-555-1001", "612-555-1002", "651-555-1003", "952-555-1004", "303-555-0000"),
    practice = c("(612) 555-0100", "612.555.0100", "612 555 0100 x 3", "+1 612-555-0100", NA),
    addr   = c("a1", "a2", "a3", "a4", "a5")
  )
  by_practice <- cid(docs, c("practice", "addr"), phone_cols = "practice")
  by_dialed   <- cid(docs, c("dialed", "addr"), phone_cols = "dialed")
  expect_identical(length(unique(by_practice)), 2L)
  expect_identical(by_practice[1:4], rep("6125550100", 4))
  expect_identical(by_practice[5], "a5")
  expect_identical(length(unique(by_dialed)), 5L)  # the dialed number finds no clusters
})

test_that("numeric phone columns work", {
  d <- data.frame(ph = c(6125550100, 16125550100, NA))
  expect_identical(cid(d, "ph", phone_cols = "ph"), c("6125550100", "6125550100", "solo_3"))
})

test_that("factor phone columns are read by label", {
  d <- data.frame(ph = factor(c("612-555-0100", "(612) 555-0100")))
  expect_identical(cid(d, "ph", phone_cols = "ph"), rep("6125550100", 2))
})

test_that("non-phone columns are untouched when phone_cols is set", {
  d <- data.frame(ph = c(NA, NA), cbsa = c("16980", "(612) 555-0100"))
  out <- cid(d, c("ph", "cbsa"), phone_cols = "ph")
  expect_identical(out, c("16980", "(612) 555-0100"))
})

test_that("default phone_cols leaves behaviour unchanged", {
  d <- data.frame(cbsa_code = c("16980", "", NA, "31080"),
                  county_fips = c("17031", "17097", "", "06037"))
  expect_identical(cid(d, c("cbsa_code", "county_fips")),
                   c("16980", "17097", "solo_3", "31080"))
  d2 <- data.frame(ph = c("612-555-0100", "(612) 555-0100"))
  expect_identical(cid(d2, "ph"), c("612-555-0100", "(612) 555-0100"))
})

test_that("phone_cols must be a subset of cols", {
  d <- data.frame(ph = "612-555-0100", a = "x")
  expect_error(cid(d, "a", phone_cols = "ph"))
  expect_error(cid(d, "ph", phone_cols = NA_character_))
  expect_error(cid(d, "ph", phone_cols = 1))
})

test_that("solo_prefix = NA still warns with phones", {
  d <- data.frame(ph = c("bad", "612-555-0100"))
  expect_warning(out <- cid(d, "ph", solo_prefix = NA, phone_cols = "ph"), "1 row")
  expect_identical(out, c(NA, "6125550100"))
})

test_that("the shared digit helper matches validate_phone's rule", {
  dg <- mysterycall:::.mc_phone_digits
  expect_identical(dg(c("1-303-555-1212", "303 555 1212", "+44 20 7946 0958", NA)),
                   c("3035551212", "3035551212", "442079460958", NA))
  expect_identical(mysterycall_validate_phone("1 (303) 555-1212")$phone_npa, "303")
})
