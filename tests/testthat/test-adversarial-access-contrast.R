mk_acc <- function(n = 40, seed = 3) {
  withr::with_seed(seed, {
    d <- data.frame(pair = rep(seq_len(n), each = 2), arm = rep(c("ctrl", "pe"), n))
    d$days <- stats::rpois(2 * n, ifelse(d$arm == "pe", 22, 12))
    d$offered <- stats::rbinom(2 * n, 1, 0.8)
    d
  })
}

test_that("horizon_unit must be stated and is stored", {
  expect_error(mysterycall_access_contrast(mk_acc(), "days", "offered", "arm", "pair", 20, B = 0),
               "horizon_unit")
  r <- mysterycall_access_contrast(mk_acc(), "days", "offered", "arm", "pair", 20,
                                   horizon_unit = "calendar_days", B = 0)
  expect_equal(r$horizon_unit, "calendar_days")
  expect_error(mysterycall_access_contrast(mk_acc(), "days", "offered", "arm", "pair", 20,
                                           horizon_unit = "weeks", B = 0))
})

test_that("KM matches survival::survfit", {
  skip_if_not_installed("survival")
  d <- mk_acc()
  r <- mysterycall_access_contrast(d, "days", "offered", "arm", "pair", 20,
                                   horizon_unit = "business_days", B = 0)
  for (a in c("ctrl", "pe")) {
    s <- d[d$arm == a, ]
    fit <- survival::survfit(survival::Surv(days, offered) ~ 1, data = s)
    ref <- 1 - summary(fit, times = 20, extend = TRUE)$surv
    expect_equal(r[[if (a == "ctrl") "access_arm1" else "access_arm2"]], ref)
  }
  expect_equal(r$difference, r$access_arm2 - r$access_arm1)
})

test_that("private_equity failure: no-offer calls set beyond horizon are not events", {
  # Mirrors primary_analysis.Rmd: unobtained calls get time HORIZON + 1 and offered = FALSE.
  d <- data.frame(pair = rep(1:4, each = 2), arm = rep(c("ctrl", "pe"), 4),
                  days = c(5, 21, 10, 21, 21, 3, 21, 21), offered = c(1, 0, 1, 0, 0, 1, 0, 0))
  r <- mysterycall_access_contrast(d, "days", "offered", "arm", "pair", 20,
                                   horizon_unit = "business_days", B = 0)
  expect_equal(r$access_arm1, 0.5)
  expect_equal(r$access_arm2, 0.25)
})

test_that("offers after the horizon do not count; censoring before horizon raises KM above naive", {
  d <- data.frame(pair = rep(1:3, each = 2), arm = rep(c("a", "b"), 3),
                  days = c(30, 5, 30, 2, 30, 8), offered = c(1, 1, 1, 0, 1, 1))
  r <- mysterycall_access_contrast(d, "days", "offered", "arm", "pair", 20,
                                   horizon_unit = "business_days", B = 0)
  expect_equal(r$access_arm1, 0)
  # b: censored at 2 (n=3), events at 5 and 8 -> S = 1/2 * 0 = 0 -> access 1
  expect_equal(r$access_arm2, 1)
})

test_that("pair bootstrap is reproducible, leaves caller RNG alone, brackets the estimate", {
  set.seed(99)
  before <- .Random.seed
  r1 <- mysterycall_access_contrast(mk_acc(), "days", "offered", "arm", "pair", 20,
                                    horizon_unit = "business_days", B = 200, seed = 7)
  expect_identical(.Random.seed, before)
  r2 <- mysterycall_access_contrast(mk_acc(), "days", "offered", "arm", "pair", 20,
                                    horizon_unit = "business_days", B = 200, seed = 7)
  expect_identical(r1, r2)
  expect_true(r1$conf_low <= r1$difference && r1$difference <= r1$conf_high)
  expect_equal(r1$n_pairs, 40L)
  expect_equal(r1$n_boot_ok, 200L)
})

test_that("ties, zero events, all events, factors, logical events", {
  d <- mk_acc()
  d$offered <- 0
  r <- mysterycall_access_contrast(d, "days", "offered", "arm", "pair", 20,
                                   horizon_unit = "business_days", B = 10, seed = 1)
  expect_equal(c(r$access_arm1, r$access_arm2, r$difference), c(0, 0, 0))
  d$offered <- TRUE
  d$days <- 3
  d$arm <- factor(d$arm, levels = c("pe", "ctrl"))
  r <- mysterycall_access_contrast(d, "days", "offered", "arm", "pair", 20,
                                   horizon_unit = "business_days", B = 0)
  expect_equal(r$arm1, "pe")
  expect_equal(c(r$access_arm1, r$access_arm2), c(1, 1))
  r0 <- mysterycall_access_contrast(d, "days", "offered", "arm", "pair", 0,
                                    horizon_unit = "business_days", B = 0)
  expect_equal(r0$access_arm1, 0)
})

test_that("hostile inputs", {
  d <- mk_acc()
  f <- function(dd, ...) mysterycall_access_contrast(dd, "days", "offered", "arm", "pair", 20,
                                                     horizon_unit = "business_days", B = 0, ...)
  bad <- d
  bad$days[1] <- NA
  expect_error(f(bad), "non-negative")
  bad <- d
  bad$days[1] <- -1
  expect_error(f(bad), "non-negative")
  bad <- d
  bad$offered[1] <- 2
  expect_error(f(bad), "0/1")
  bad <- d
  bad$arm[1] <- "third"
  expect_error(f(bad), "exactly two")
  bad <- d
  bad$pair[1] <- NA
  expect_error(f(bad), "pair")
  expect_error(mysterycall_access_contrast(d, "days", "offered", "arm", "pair", -1,
                                           horizon_unit = "business_days", B = 0))
})
