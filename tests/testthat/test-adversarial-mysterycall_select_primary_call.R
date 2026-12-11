# Adversarial tests for mysterycall_select_primary_call()

calls <- data.frame(
  npi       = c(1, 1, 1, 2, 2, 2, 3),
  insurance = c("M", "M", "P", "M", "M", "P", "P"),
  attempt   = c(2, 1, 1, 1, 2, 1, 1),
  completed = c(TRUE, FALSE, TRUE, FALSE, FALSE, TRUE, FALSE),
  stringsAsFactors = FALSE
)
sel <- function(d = calls, ...) {
  mysterycall_select_primary_call(d, "npi", "insurance", "completed", ...)
}

test_that("one row per unit x cell, failed-only cells kept and flagged", {
  out <- sel(order_col = "attempt")
  expect_identical(nrow(out), 5L)
  expect_identical(nrow(unique(out[c("npi", "insurance")])), 5L)
  failed <- out[out$.failed_only, ]
  expect_identical(paste(failed$npi, failed$insurance), c("2 M", "3 P"))
  expect_false(anyNA(out$completed))
  expect_identical(out$.n_attempts, c(2L, 1L, 2L, 1L, 1L))
})

test_that("first_valid keeps the earliest valid call by order_col", {
  out <- sel(order_col = "attempt")
  row <- out[out$npi == 1 & out$insurance == "M", ]
  expect_true(row$completed)
  expect_identical(row$attempt, 2)
  fo <- out[out$npi == 2 & out$insurance == "M", ]
  expect_identical(fo$attempt, 1)
})

test_that("rule = 'first' keeps the first attempt whatever its validity", {
  out <- sel(order_col = "attempt", rule = "first")
  row <- out[out$npi == 1 & out$insurance == "M", ]
  expect_identical(row$attempt, 1)
  expect_false(row$completed)
  expect_false(row$.failed_only)
})

test_that("without order_col, row order decides; ties fall back to row order", {
  out <- sel()
  expect_identical(out$attempt[out$npi == 1 & out$insurance == "M"], 2)
  d <- calls; d$attempt <- 1; d$completed[2] <- TRUE; d$rowid <- seq_len(nrow(d))
  out <- sel(d, order_col = "attempt")
  expect_identical(out$rowid[out$npi == 1 & out$insurance == "M"], 1L)
  out <- sel(d[c(2, 1, 3:7), ], order_col = "attempt")
  expect_identical(out$rowid[out$npi == 1 & out$insurance == "M"], 2L)
})

test_that("order_col may be Date, POSIXct or character", {
  d <- calls
  d$when <- as.Date("2026-01-10") - d$attempt
  out <- sel(d, order_col = "when")
  expect_identical(out$attempt[out$npi == 1 & out$insurance == "M"], 2)
  d$when <- as.POSIXct(d$when)
  expect_identical(sel(d, order_col = "when")$attempt, out$attempt)
})

test_that("row order of the input does not change the selection", {
  a <- sel(order_col = "attempt")
  set.seed(1)
  b <- sel(calls[sample(nrow(calls)), ], order_col = "attempt")
  key <- function(x) x[order(x$npi, x$insurance), ]
  expect_equal(key(a), key(b), ignore_attr = TRUE)
})

test_that("idempotent on its own output", {
  out <- sel(order_col = "attempt")
  base <- out[setdiff(names(out), c(".n_attempts", ".failed_only"))]
  again <- sel(base, order_col = "attempt")
  expect_identical(again$attempt, out$attempt)
  expect_true(all(again$.n_attempts == 1L))
})

test_that("labels that would collide when pasted stay separate", {
  d <- data.frame(u = c("a.b", "a"), k = c("c", "b.c"), ok = c(TRUE, TRUE))
  out <- mysterycall_select_primary_call(d, "u", "k", "ok")
  expect_identical(nrow(out), 2L)
})

test_that("factors, unicode and single rows work", {
  d <- calls; d$insurance <- factor(d$insurance); d$npi <- c("é", "é", "é", "日", "日", "日", "z")
  expect_identical(nrow(sel(d)), 5L)
  out <- sel(calls[1, ])
  expect_identical(nrow(out), 1L)
  expect_identical(out$.n_attempts, 1L)
})

test_that("all failed and zero rows", {
  d <- calls; d$completed <- FALSE
  out <- sel(d)
  expect_true(all(out$.failed_only))
  expect_identical(nrow(out), 5L)
  z <- sel(calls[0, ])
  expect_identical(nrow(z), 0L)
  expect_true(all(c(".n_attempts", ".failed_only") %in% names(z)))
})

test_that("refuses NA keys, NA validity, non-logical validity, bad columns", {
  d <- calls; d$completed[1] <- NA; expect_error(sel(d), "NA")
  d <- calls; d$npi[1] <- NA;       expect_error(sel(d), "NA")
  d <- calls; d$attempt[1] <- NA;   expect_error(sel(d, order_col = "attempt"), "NA")
  d <- calls; d$completed <- as.integer(d$completed); expect_error(sel(d), "logical")
  expect_error(mysterycall_select_primary_call(calls, "nope", "insurance", "completed"))
  expect_error(sel(order_col = "nope"))
  expect_error(sel(rule = "last"))
  d <- calls; d$.n_attempts <- 1; expect_error(sel(d), ".n_attempts")
})
