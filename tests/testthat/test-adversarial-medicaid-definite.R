# Adversarial tests for mysterycall_medicaid_definite() and
# mysterycall_medicaid_disparity_scope().

st <- c("1", "2", "3", "4", NA, "", " 2 ")

test_that("definite flags only accepted and refused", {
  expect_identical(mysterycall_medicaid_definite(st),
                   c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, TRUE))
})

test_that("disparity scope adds not-a-Medicaid-call", {
  expect_identical(mysterycall_medicaid_disparity_scope(st),
                   c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, TRUE))
})

test_that("definite is a subset of disparity scope", {
  set.seed(2)
  x <- sample(c("1", "2", "3", "4", NA), 200, replace = TRUE)
  d <- mysterycall_medicaid_definite(x); s <- mysterycall_medicaid_disparity_scope(x)
  expect_true(all(!d | s))
  expect_identical(sum(s) - sum(d), sum(x == "3", na.rm = TRUE))
  expect_identical(sum(d), sum(x %in% c("1", "2")))
})

test_that("never NA, always logical, same length", {
  for (f in list(mysterycall_medicaid_definite, mysterycall_medicaid_disparity_scope)) {
    out <- f(c(NA, NA))
    expect_identical(out, c(FALSE, FALSE))
    expect_type(out, "logical")
    expect_identical(f(character(0)), logical(0))
    expect_false(anyNA(f(st)))
  }
})

test_that("unknown codes are simply not definite (no validation here)", {
  expect_identical(mysterycall_medicaid_definite(c("9", "Accepts")), c(FALSE, FALSE))
  expect_identical(mysterycall_medicaid_disparity_scope(c("9", "2.0")), c(FALSE, FALSE))
})

test_that("numeric and factor inputs behave like character", {
  expect_identical(mysterycall_medicaid_definite(c(1, 2, 3, 4)), c(TRUE, TRUE, FALSE, FALSE))
  expect_identical(mysterycall_medicaid_definite(factor(c("2", "4"))), c(TRUE, FALSE))
  expect_identical(mysterycall_medicaid_disparity_scope(3L), TRUE)
})

test_that("custom codebook", {
  cb <- mysterycall_medicaid_codes(accepted = "A", refused = "R",
                                   not_medicaid_call = "C", undetermined = "U")
  expect_identical(mysterycall_medicaid_definite(c("A", "R", "C", "U", "1"), cb),
                   c(TRUE, TRUE, FALSE, FALSE, FALSE))
  expect_identical(mysterycall_medicaid_disparity_scope(c("A", "R", "C", "U", "1"), cb),
                   c(TRUE, TRUE, TRUE, FALSE, FALSE))
})

test_that("permuting input permutes output", {
  set.seed(3); i <- sample(length(st))
  expect_identical(mysterycall_medicaid_definite(st[i]), mysterycall_medicaid_definite(st)[i])
  expect_identical(mysterycall_medicaid_disparity_scope(st[i]),
                   mysterycall_medicaid_disparity_scope(st)[i])
})

test_that("definite matches the non-NA rows of medicaid_refused for Medicaid calls", {
  set.seed(4)
  x <- sample(c("1", "2", "4", NA), 100, replace = TRUE)
  r <- mysterycall_medicaid_refused(x, rep("Medicaid", 100))
  expect_identical(!is.na(r), mysterycall_medicaid_definite(x))
})
