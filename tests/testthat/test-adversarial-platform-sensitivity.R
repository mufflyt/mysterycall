mk_plat <- function(seed = 4) {
  withr::with_seed(seed, {
    # One platform holds half the units.
    d <- data.frame(platform = rep(c("big", "p2", "p3", "p4", "p5", "p6"), c(100, 20, 20, 20, 20, 20)),
                    x = stats::rbinom(200, 1, 0.5))
    d$y <- stats::rbinom(200, 1, stats::plogis(-0.3 + ifelse(d$platform == "big", 1.5, 0) * d$x))
    d
  })
}
glm_fit <- function(dd) stats::glm(y ~ x, family = stats::binomial, data = dd)

test_that("private_equity failure: half the units in one platform drive the estimate", {
  r <- mysterycall_platform_sensitivity(glm_fit, mk_plat(), "platform", "x")
  expect_equal(nrow(r), 7L)
  expect_true(is.na(r$dropped[1]))
  expect_equal(r$delta[1], 0)
  big <- r[which(r$dropped == "big"), ]
  expect_equal(big$n, 100)
  expect_true(big$significance_change)
  expect_true(abs(big$delta) == max(abs(r$delta), na.rm = TRUE))
})

test_that("estimate matches a direct refit", {
  d <- mk_plat()
  r <- mysterycall_platform_sensitivity(glm_fit, d, "platform", "x")
  ref <- summary(glm_fit(d[d$platform != "p3", ]))$coefficients["x", ]
  expect_equal(r$estimate[r$dropped %in% "p3"], unname(ref[1]))
  expect_equal(r$se[r$dropped %in% "p3"], unname(ref[2]))
})

test_that("cluster bootstrap is reproducible and keeps caller RNG", {
  set.seed(5)
  before <- .Random.seed
  r1 <- mysterycall_platform_sensitivity(glm_fit, mk_plat(), "platform", "x", B = 30, seed = 2)
  expect_identical(.Random.seed, before)
  r2 <- mysterycall_platform_sensitivity(glm_fit, mk_plat(), "platform", "x", B = 30, seed = 2)
  expect_identical(attr(r1, "bootstrap"), attr(r2, "bootstrap"))
  expect_equal(attr(r1, "bootstrap")$n_ok, 30L)
  expect_lt(attr(r1, "bootstrap")$conf_low, attr(r1, "bootstrap")$conf_high)
})

test_that("bootstrap relabels repeated clusters as distinct", {
  seen <- integer(0)
  f <- function(dd) {
    seen <<- c(seen, length(unique(dd$platform)))
    glm_fit(dd)
  }
  mysterycall_platform_sensitivity(f, mk_plat(), "platform", "x", B = 5, seed = 1)
  expect_true(all(utils::tail(seen, 5) == 6L))
})

test_that("lme4 and glmmTMB fits are supported", {
  d <- mk_plat()
  d$npi <- rep(1:100, 2)
  r <- suppressMessages(mysterycall_platform_sensitivity(
    function(dd) lme4::glmer(y ~ x + (1 | npi), family = stats::binomial, data = dd),
    d, "platform", "x"))
  expect_true(all(is.finite(r$estimate)))
  skip_if_not_installed("glmmTMB")
  r2 <- mysterycall_platform_sensitivity(
    function(dd) glmmTMB::glmmTMB(y ~ x + (1 | npi), family = stats::binomial, data = dd),
    d, "platform", "x")
  expect_equal(r2$estimate[1], r$estimate[1], tolerance = 1e-3)
})

test_that("failed or inestimable refits give NA, not an error", {
  d <- mk_plat()
  d$x[d$platform != "big"] <- 0 # x varies only within big: dropping it makes x aliased
  r <- mysterycall_platform_sensitivity(glm_fit, d, "platform", "x")
  expect_true(is.na(r$estimate[r$dropped %in% "big"]))
  boom <- function(dd) if (nrow(dd) < 200) stop("no") else glm_fit(dd)
  r <- mysterycall_platform_sensitivity(boom, mk_plat(), "platform", "x")
  expect_true(all(is.na(r$estimate[-1])))
})

test_that("hostile inputs", {
  d <- mk_plat()
  expect_error(mysterycall_platform_sensitivity(glm_fit, d, "platform", "nope"), "not estimable")
  expect_error(mysterycall_platform_sensitivity(glm_fit, transform(d, platform = "one"), "platform", "x"),
               "two clusters")
  bad <- d
  bad$platform[1] <- NA
  expect_error(mysterycall_platform_sensitivity(glm_fit, bad, "platform", "x"), "missing")
  expect_error(mysterycall_platform_sensitivity(glm_fit, d, "platform", "x", B = -1))
  expect_error(mysterycall_platform_sensitivity("glm", d, "platform", "x"))
  r <- mysterycall_platform_sensitivity(glm_fit, transform(d, platform = factor(platform)), "platform", "x")
  expect_equal(nrow(r), 7L)
})
