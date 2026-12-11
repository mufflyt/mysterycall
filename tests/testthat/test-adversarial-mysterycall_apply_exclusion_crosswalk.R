# Adversarial tests for mysterycall_apply_exclusion_crosswalk()

cw <- c(WN = "Wrong number", DUP = "Duplicate", OK = "Included")

test_that("maps codes through a named vector or a data frame", {
  codes <- c("OK", "WN", "OK", "DUP")
  exp <- c("Included", "Wrong number", "Included", "Duplicate")
  expect_identical(mysterycall_apply_exclusion_crosswalk(codes, cw), exp)
  df <- data.frame(code = names(cw), category = unname(cw), extra = 1)
  expect_identical(mysterycall_apply_exclusion_crosswalk(codes, df), exp)
  expect_identical(mysterycall_apply_exclusion_crosswalk(factor(codes), cw), exp)
})

test_that("NA codes error and are never treated as included", {
  expect_error(mysterycall_apply_exclusion_crosswalk(c("OK", NA), cw), "NA")
  expect_error(mysterycall_apply_exclusion_crosswalk(NA, cw), "NA")
  expect_error(mysterycall_apply_exclusion_crosswalk(c(NA, NA), cw), "2 exclusion")
})

test_that("unmapped codes error and are listed once each", {
  err <- tryCatch(mysterycall_apply_exclusion_crosswalk(c("OK", "XX", "XX", "ok"), cw),
                  error = conditionMessage)
  expect_match(err, "\"XX\"")
  expect_match(err, "\"ok\"")
  expect_identical(lengths(regmatches(err, gregexpr("XX", err))), 1L)
  expect_error(mysterycall_apply_exclusion_crosswalk(c("OK "), cw), "missing")
  expect_error(mysterycall_apply_exclusion_crosswalk(c(""), cw), "missing")
})

test_that("numeric codes match their character form", {
  expect_identical(mysterycall_apply_exclusion_crosswalk(c(1, 2, 1), c("1" = "A", "2" = "B")),
                   c("A", "B", "A"))
  expect_identical(mysterycall_apply_exclusion_crosswalk(1:2, c("1" = "A", "2" = "B")),
                   c("A", "B"))
})

test_that("empty codes give an empty result; unicode works", {
  expect_identical(mysterycall_apply_exclusion_crosswalk(character(0), cw), character(0))
  expect_identical(mysterycall_apply_exclusion_crosswalk("é", c("é" = "Accent")),
                   "Accent")
})

test_that("malformed crosswalks are refused", {
  expect_error(mysterycall_apply_exclusion_crosswalk("OK", c("Included")))
  expect_error(mysterycall_apply_exclusion_crosswalk("OK", c(OK = "A", OK = "B")), "unique")
  expect_error(mysterycall_apply_exclusion_crosswalk("OK", c(OK = NA_character_)), "NA")
  expect_error(mysterycall_apply_exclusion_crosswalk("OK", c(OK = "")), "empty")
  expect_error(mysterycall_apply_exclusion_crosswalk("OK", data.frame(code = "OK")))
  expect_error(mysterycall_apply_exclusion_crosswalk("OK", data.frame(code = NA, category = "x")))
  expect_error(mysterycall_apply_exclusion_crosswalk("OK", list(OK = "A")))
  expect_error(mysterycall_apply_exclusion_crosswalk(list("OK"), cw))
  expect_error(mysterycall_apply_exclusion_crosswalk(NULL, cw))
})

test_that("output length and order follow the input", {
  set.seed(1)
  codes <- sample(names(cw), 100, TRUE)
  out <- mysterycall_apply_exclusion_crosswalk(codes, cw)
  expect_length(out, 100)
  expect_identical(out, unname(cw[codes]))
  expect_identical(mysterycall_apply_exclusion_crosswalk(rev(codes), cw), rev(out))
})
