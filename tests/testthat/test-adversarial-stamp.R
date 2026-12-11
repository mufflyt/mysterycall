# Adversarial tests for mysterycall_stamp().
# Rule: the hash is a function of (formula with whitespace collapsed, data date,
# calendar) only, and the value itself is returned unchanged.

st <- function(...) attr(mysterycall_stamp(...), "mysterycall_stamp")
h  <- function(...) st(...)$hash

test_that("the stamp has the documented fields and a 12-hex-character hash", {
  s <- st(1.30, days ~ insurance * scenario + (1 | npi), "2026-08-01", "us_federal")
  expect_named(s, c("model_formula", "data_date", "calendar", "hash"))
  expect_identical(s$model_formula, "days ~ insurance * scenario + (1 | npi)")
  expect_identical(s$data_date, "2026-08-01")
  expect_identical(s$calendar, "us_federal")
  expect_match(s$hash, "^[0-9a-f]{12}$")
})

test_that("the hash is the md5 of the documented key, computed independently", {
  key <- "days ~ insurance|2026-08-01|us_federal"
  f <- tempfile(); writeLines(key, f, useBytes = TRUE)
  expect_identical(h(1, "days ~ insurance", "2026-08-01", "us_federal"),
                   substr(unname(tools::md5sum(f)), 1, 12))
  key0 <- "days ~ insurance|2026-08-01|"
  writeLines(key0, f, useBytes = TRUE)
  expect_identical(h(1, "days ~ insurance", "2026-08-01"),
                   substr(unname(tools::md5sum(f)), 1, 12))
})

test_that("the value is returned unchanged apart from the attribute", {
  vals <- list(1.30, "18%", c(a = 1, b = 2), data.frame(x = 1:3), list(1, "a"),
               factor(c("x", "y")), NA, TRUE, 1:5)
  for (v in vals) {
    out <- mysterycall_stamp(v, "y ~ x", "2026-08-01")
    attr(out, "mysterycall_stamp") <- NULL
    expect_identical(out, v)
  }
  df <- mysterycall_stamp(data.frame(x = 1:3), "y ~ x", "2026-08-01")
  expect_s3_class(df, "data.frame")
  expect_identical(names(df), "x")
})

test_that("formula object and string give the same hash; whitespace is collapsed", {
  base <- h(1, "y ~ x + z", "2026-08-01")
  expect_identical(h(1, y ~ x + z, "2026-08-01"), base)
  expect_identical(h(1, "y  ~   x +   z", "2026-08-01"), base)
  expect_identical(h(1, "y\t~ x\n+ z", "2026-08-01"), base)
  # but removing spaces entirely changes the text, so changes the hash
  expect_false(identical(h(1, "y~x+z", "2026-08-01"), base))
})

test_that("a Date and its string give the same hash", {
  expect_identical(h(1, "y ~ x", as.Date("2026-08-01")), h(1, "y ~ x", "2026-08-01"))
})

test_that("each component changes the hash", {
  base <- h(1, "y ~ x", "2026-08-01", "us_federal")
  expect_false(identical(h(1, "y ~ x + z", "2026-08-01", "us_federal"), base))
  expect_false(identical(h(1, "y ~ x", "2026-08-02", "us_federal"), base))
  expect_false(identical(h(1, "y ~ x", "2026-08-01", "weekdays"), base))
  expect_false(identical(h(1, "y ~ x", "2026-08-01"), base))
})

test_that("the value does not enter the hash", {
  expect_identical(h(1.30, "y ~ x", "2026-08-01"), h("anything", "y ~ x", "2026-08-01"))
  expect_identical(h(list(), "y ~ x", "2026-08-01"), h(1, "y ~ x", "2026-08-01"))
  # NULL cannot carry an attribute in R, so it cannot be stamped
  expect_error(mysterycall_stamp(NULL, "y ~ x", "2026-08-01"))
})

test_that("calendar NULL and empty string are indistinguishable in the hash", {
  # Documented key uses "" for a NULL calendar.
  expect_identical(h(1, "y ~ x", "2026", ""), h(1, "y ~ x", "2026"))
  expect_null(st(1, "y ~ x", "2026")$calendar)
})

test_that("stamping is deterministic and idempotent", {
  a <- mysterycall_stamp(1, "y ~ x", "2026-08-01", "cal")
  b <- mysterycall_stamp(1, "y ~ x", "2026-08-01", "cal")
  expect_identical(a, b)
  aa <- mysterycall_stamp(a, "y ~ x", "2026-08-01", "cal")
  expect_identical(aa, a)
  # restamping replaces, not appends
  ab <- mysterycall_stamp(a, "y ~ z", "2026-08-01", "cal")
  expect_identical(attr(ab, "mysterycall_stamp")$model_formula, "y ~ z")
})

test_that("a long formula that deparses over several lines is one string", {
  f <- as.formula(paste("y ~", paste0("x", 1:40, collapse = " + ")))
  s <- st(1, f, "2026-08-01")
  expect_length(s$model_formula, 1L)
  expect_identical(s$hash, h(1, paste("y ~", paste0("x", 1:40, collapse = " + ")), "2026-08-01"))
})

test_that("unicode in formula and calendar is accepted and stable", {
  s1 <- h(1, "d\u00edas ~ seguro", "2026-08-01", "calend\u00e1rio")
  s2 <- h(1, "d\u00edas ~ seguro", "2026-08-01", "calend\u00e1rio")
  expect_identical(s1, s2)
  expect_match(s1, "^[0-9a-f]{12}$")
})

test_that("a model_formula that is not a single string is rejected", {
  expect_error(mysterycall_stamp(1, c("y ~ x", "y ~ z"), "2026"))
  expect_error(mysterycall_stamp(1, character(0), "2026"))
  expect_error(mysterycall_stamp(1, NA_character_, "2026"))
})
