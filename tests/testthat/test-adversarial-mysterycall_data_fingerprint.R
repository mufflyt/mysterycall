# Adversarial tests for mysterycall_data_fingerprint() and the data argument
# of mysterycall_stamp() / mysterycall_check_stamps()

d0 <- data.frame(id = 1:4, ins = c("M", "P", "M", "P"), days = c(3, 10, 7, NA),
                 stringsAsFactors = FALSE)
fp <- function(...) mysterycall_data_fingerprint(...)

test_that("returns a 64-character hex SHA-256", {
  expect_match(fp(d0), "^[0-9a-f]{64}$")
})

test_that("a known value is stable across sessions", {
  # Recorded in a separate R session; a change means old stamps stop matching.
  expect_identical(fp(data.frame(a = 1:3, b = c("x", "y", "z"))),
                   "0a4d134a3861a19dae47c81439d1dca2cb0cbb5d7b88f91d76c60b6696986c5f")
})

test_that("sensitive to values, NA, row order, column order, names and types", {
  base <- fp(d0)
  d <- d0; d$days[1] <- 4;               expect_false(identical(fp(d), base))
  d <- d0; d$days[4] <- 0;               expect_false(identical(fp(d), base))
  expect_false(identical(fp(d0[c(2, 1, 3, 4), ]), base))
  expect_false(identical(fp(d0[, c(2, 1, 3)]), base))
  d <- d0; names(d)[3] <- "wait";        expect_false(identical(fp(d), base))
  d <- d0; d$id <- as.numeric(d$id);     expect_false(identical(fp(d), base))
  d <- d0; d$ins <- factor(d$ins);       expect_false(identical(fp(d), base))
  d <- d0; d$ins <- factor(d$ins, levels = c("P", "M"))
  expect_false(identical(fp(d), fp(transform(d0, ins = factor(ins)))))
  expect_false(identical(fp(d0[1:3, ]), base))
  d <- d0; d$ins[1] <- "m";              expect_false(identical(fp(d), base))
})

test_that("ignores row names, tibble class and stray attributes", {
  base <- fp(d0)
  d <- d0; rownames(d) <- c("w", "x", "y", "z"); expect_identical(fp(d), base)
  expect_identical(fp(tibble::as_tibble(d0)), base)
  d <- d0; attr(d$days, "label") <- "Wait days"; expect_identical(fp(d), base)
  d <- d0[c(2, 1, 3, 4), ][c(2, 1, 3, 4), ];      expect_identical(fp(d), base)
})

test_that("cols selects and orders the hashed columns", {
  expect_identical(fp(d0, cols = c("id", "days")), fp(d0[, c("id", "days")]))
  expect_false(identical(fp(d0, cols = c("days", "id")), fp(d0, cols = c("id", "days"))))
  d <- d0; d$ins <- "changed"
  expect_identical(fp(d, cols = c("id", "days")), fp(d0, cols = c("id", "days")))
  expect_error(fp(d0, cols = "nope"))
  expect_error(fp(d0, cols = c("id", "id")))
  expect_error(fp(d0, cols = character(0)))
  expect_error(fp(d0, cols = NA_character_))
})

test_that("edge inputs: zero rows, zero columns, Dates, Inf, unicode", {
  expect_match(fp(d0[0, ]), "^[0-9a-f]{64}$")
  expect_false(identical(fp(d0[0, ]), fp(d0)))
  expect_false(identical(fp(data.frame()), fp(d0[0, ])))
  d <- data.frame(dt = as.Date("2026-01-01") + 0:1, x = c(Inf, -Inf), u = c("é", "e"))
  d2 <- d; d2$dt <- as.numeric(d2$dt)
  expect_false(identical(fp(d), fp(d2)))
  d3 <- d; d3$u[1] <- "é"
  expect_false(identical(fp(d), fp(d3)))
  t1 <- data.frame(t = as.POSIXct("2026-01-01 10:00", tz = "UTC"))
  t2 <- t1; attr(t2$t, "tzone") <- "America/Denver"
  expect_identical(fp(t1), fp(t2))
})

test_that("refuses non-data-frames and list columns", {
  expect_error(fp(list(a = 1)))
  expect_error(fp(1:3))
  d <- d0; d$l <- I(list(1, 2, 3, 4))
  expect_error(fp(d), "list column")
})

test_that("stamp records the fingerprint and check_stamps compares it", {
  a <- mysterycall_stamp(1.3, "y ~ x", "2026-08-01", data = d0)
  expect_identical(attr(a, "mysterycall_stamp")$data_fingerprint, fp(d0))
  plain <- mysterycall_stamp(1.3, "y ~ x", "2026-08-01")
  expect_null(attr(plain, "mysterycall_stamp")$data_fingerprint)
  expect_identical(attr(a, "mysterycall_stamp")$hash, attr(plain, "mysterycall_stamp")$hash)

  same <- mysterycall_stamp("18%", "y ~ x", "2026-08-01", data = tibble::as_tibble(d0))
  expect_identical(mysterycall_check_stamps(a = a, b = same),
                   attr(a, "mysterycall_stamp")$hash)
  other <- mysterycall_stamp("18%", "y ~ x", "2026-08-01", data = d0[-1, ])
  expect_error(mysterycall_check_stamps(a = a, b = other), "different data")
  # A stamp without data is not compared on data.
  expect_silent(mysterycall_check_stamps(a = a, p = plain, s = same))
  expect_error(mysterycall_check_stamps(a = a, p = plain, o = other), "different data")
  expect_error(mysterycall_stamp(1, "y ~ x", "2026-08-01", data = "not a df"))
})
