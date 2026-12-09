# Adversarial tests for mysterycall_check_stamps().
# Rule: every value must carry a stamp and all hashes must be identical.

s1 <- function(v) mysterycall_stamp(v, "days ~ insurance * scenario", "2026-08-01", "us_federal")
s_old <- function(v) mysterycall_stamp(v, "days ~ insurance * scenario", "2026-07-01", "us_federal")

test_that("matching stamps pass and return the shared hash invisibly", {
  a <- s1(1.30); b <- s1("18%"); d <- s1(data.frame(x = 1))
  expect_invisible(mysterycall_check_stamps(abstract = a, table2 = b, supp = d))
  hsh <- mysterycall_check_stamps(abstract = a, table2 = b, supp = d)
  expect_identical(hsh, attr(a, "mysterycall_stamp")$hash)
})

test_that("a single named list of stamped values is unpacked", {
  vals <- list(abstract = s1(1.3), table2 = s1(2), supp = s1("x"))
  expect_identical(mysterycall_check_stamps(vals), attr(vals$abstract, "mysterycall_stamp")$hash)
  vals$supp <- s_old("x")
  expect_error(mysterycall_check_stamps(vals), "supp")
})

test_that("a single stamped value passes", {
  a <- s1(1.3)
  expect_identical(mysterycall_check_stamps(a), attr(a, "mysterycall_stamp")$hash)
})

test_that("a stamped list is treated as one value, not unpacked", {
  l <- s1(list(1, 2))
  expect_identical(mysterycall_check_stamps(l), attr(l, "mysterycall_stamp")$hash)
})

test_that("a supplement from an older data snapshot is caught and named", {
  err <- expect_error(
    mysterycall_check_stamps(abstract = s1(1.3), table2 = s1(1.3), supplement = s_old(1.25)),
    "different analysis runs")
  expect_match(conditionMessage(err), "supplement")
  expect_match(conditionMessage(err), "2026-07-01")
  expect_match(conditionMessage(err), "2026-08-01")
})

test_that("a different formula or calendar is caught", {
  f2 <- mysterycall_stamp(1, "days ~ insurance + scenario", "2026-08-01", "us_federal")
  expect_error(mysterycall_check_stamps(a = s1(1), b = f2), "different analysis runs")
  c2 <- mysterycall_stamp(1, "days ~ insurance * scenario", "2026-08-01", NULL)
  err <- expect_error(mysterycall_check_stamps(a = s1(1), b = c2), "different")
  expect_match(conditionMessage(err), "| -", fixed = TRUE)
})

test_that("unstamped values are named; unnamed values get positional names", {
  expect_error(mysterycall_check_stamps(a = s1(1), b = 2), "Unstamped value\\(s\\): b")
  expect_error(mysterycall_check_stamps(s1(1), 2), "Unstamped value\\(s\\): value2")
  expect_error(mysterycall_check_stamps(s1(1), 2, 3), "value2, value3")
  expect_error(mysterycall_check_stamps(x = s1(1), 2, 3), "value2, value3")
  expect_error(mysterycall_check_stamps(1.3), "Unstamped")
})

test_that("a stripped stamp (after as.numeric()) is unstamped", {
  a <- s1(c(x = 1.3))
  stripped <- as.numeric(a)   # as.numeric() drops attributes
  expect_error(mysterycall_check_stamps(orig = a, stripped = stripped), "stripped")
})

test_that("order of arguments does not change the verdict", {
  a <- s1(1); b <- s1(2); o <- s_old(3)
  expect_identical(mysterycall_check_stamps(b, a), mysterycall_check_stamps(a, b))
  expect_error(mysterycall_check_stamps(o, a, b), "different")
  expect_error(mysterycall_check_stamps(a, b, o), "different")
})

test_that("many identical stamps pass; duplicates of the same object pass", {
  vals <- lapply(1:50, s1)
  names(vals) <- paste0("v", 1:50)
  expect_identical(mysterycall_check_stamps(vals), attr(vals[[1]], "mysterycall_stamp")$hash)
  a <- s1(1)
  expect_identical(mysterycall_check_stamps(a, a, a), attr(a, "mysterycall_stamp")$hash)
})

test_that("no arguments is an error rather than a silent pass", {
  # With nothing to compare there is no shared hash to return.
  expect_error(mysterycall_check_stamps())
})
