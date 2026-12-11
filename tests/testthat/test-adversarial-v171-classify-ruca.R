# Bug: mysterycall_classify_ruca(99) returned "Rural" (99 = not coded), any
# out-of-range code was classified, and secondary codes such as 6.1 were
# compared against the thresholds directly, so 6.1 was "Rural" while 6 was
# "Suburban".

test_that("99 (not coded) is not classified (exact case)", {
  expect_equal(mysterycall_classify_ruca(99), "Unknown")
})

test_that("codes outside 1-10 are not classified", {
  expect_equal(mysterycall_classify_ruca(c(0, 0.5, -1, 11, 11.2, 98, Inf, -Inf)),
               rep("Unknown", 8))
})

test_that("secondary codes classify by their primary code", {
  for (p in 1:10) {
    secondary <- p + c(0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6)
    res <- mysterycall_classify_ruca(secondary)
    expect_equal(length(unique(res)), 1L, info = p)
    expect_equal(res[1], mysterycall_classify_ruca(p), info = p)
  }
  expect_equal(mysterycall_classify_ruca(6.1), mysterycall_classify_ruca(6))
  expect_equal(mysterycall_classify_ruca(3.1), "Urban")
  expect_equal(mysterycall_classify_ruca(10.6), "Rural")
  expect_equal(mysterycall_classify_ruca(10.9), "Rural")
})

test_that("NA and NaN map to na_label; custom na_label respected for 99", {
  expect_equal(mysterycall_classify_ruca(c(NA, NaN)), c("Unknown", "Unknown"))
  expect_equal(mysterycall_classify_ruca(99, na_label = "Not coded"), "Not coded")
})

test_that("as_factor keeps 99 in the na level", {
  f <- mysterycall_classify_ruca(c(1, 99), as_factor = TRUE)
  expect_equal(as.character(f), c("Urban", "Unknown"))
  expect_equal(levels(f), c("Urban", "Suburban", "Rural", "Unknown"))
})

test_that("empty input returns empty output", {
  expect_length(mysterycall_classify_ruca(numeric(0)), 0L)
})

test_that("invariant: output length equals input and valid codes are never Unknown", {
  codes <- c(seq(1, 10.9, by = 0.1), 99, 0)
  res <- mysterycall_classify_ruca(codes)
  expect_length(res, length(codes))
  expect_false(any(res[codes >= 1 & codes < 11] == "Unknown"))
})
