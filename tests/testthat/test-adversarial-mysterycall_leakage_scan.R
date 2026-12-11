# Adversarial tests for mysterycall_leakage_scan() and the leakage_check
# argument of mysterycall_logistic_model() / mysterycall_auto_model()

make_d <- function(n = 40) {
  set.seed(1)
  y <- rep(c(1, 0), n / 2)
  data.frame(
    y         = y,
    appt_date = ifelse(y == 1, "2026-01-05", NA),
    yn        = ifelse(y == 1, "Yes", "No"),
    flip      = 1 - y,
    score     = ifelse(y == 1, 10, 0) + runif(n),
    tier      = ifelse(y == 1, sample(c("a", "b"), n, TRUE), sample(c("c", "d"), n, TRUE)),
    insurance = sample(c("Medicaid", "Private"), n, TRUE),
    noise     = rnorm(n),
    id        = sprintf("id%03d", seq_len(n)),
    stringsAsFactors = FALSE
  )
}
reasons <- function(res) stats::setNames(res$reason, res$variable)

test_that("flags each leakage pattern and leaves honest predictors alone", {
  r <- reasons(mysterycall_leakage_scan(make_d(), "y"))
  expect_identical(unname(r["appt_date"]), "missingness_encodes_outcome")
  expect_identical(unname(r["yn"]), "copy_of_outcome")
  expect_identical(unname(r["flip"]), "copy_of_outcome")
  expect_identical(unname(r["score"]), "perfect_separation")
  expect_identical(unname(r["tier"]), "perfect_separation")
  expect_false(any(c("insurance", "noise", "id", "y") %in% names(r)))
})

test_that("outcome may be logical, factor or character", {
  d <- make_d()
  for (yy in list(d$y == 1, factor(ifelse(d$y == 1, "got", "none")),
                  ifelse(d$y == 1, "got", "none"))) {
    d2 <- d; d2$y <- yy
    r <- reasons(mysterycall_leakage_scan(d2, "y", c("yn", "noise", "appt_date")))
    expect_setequal(names(r), c("yn", "appt_date"))
  }
})

test_that("predictors restricts the scan and the outcome is never scanned", {
  res <- mysterycall_leakage_scan(make_d(), "y", predictors = c("noise", "insurance"))
  expect_identical(nrow(res), 0L)
  expect_named(res, c("variable", "reason"))
  expect_identical(nrow(mysterycall_leakage_scan(make_d(), "y", "y")), 0L)
})

test_that("missingness pattern of the opposite class is also caught", {
  d <- make_d(); d$cancel_reason <- ifelse(d$y == 0, "refused", NA)
  expect_true("cancel_reason" %in% mysterycall_leakage_scan(d, "y")$variable)
})

test_that("small samples and one-class outcomes are not judged", {
  d <- make_d(8)
  expect_identical(nrow(mysterycall_leakage_scan(d, "y")), 0L)
  expect_true(nrow(mysterycall_leakage_scan(d, "y", min_n = 4)) > 0L)
  d <- make_d(); d$y <- 1
  expect_identical(nrow(mysterycall_leakage_scan(d, "y")), 0L)
})

test_that("NA outcome rows are ignored, all-NA predictors skipped", {
  d <- make_d(); d$y[1:4] <- NA; d$allna <- NA
  r <- reasons(mysterycall_leakage_scan(d, "y"))
  expect_true("yn" %in% names(r))
  expect_false("allna" %in% names(r))
})

test_that("one mismatch removes a finding", {
  d <- make_d(); d$yn[1] <- "No"
  expect_false("yn" %in% mysterycall_leakage_scan(d, "y")$variable)
})

test_that("Inf, factors with unused levels, Dates and unicode are handled", {
  d <- make_d()
  d$inf <- ifelse(d$y == 1, Inf, -Inf)
  d$fac <- factor(d$yn, levels = c("No", "Yes", "Unused"))
  d$dt <- as.Date(ifelse(d$y == 1, "2026-02-01", "2026-01-01"))
  d$uni <- ifelse(d$y == 1, "é", "日")
  r <- reasons(mysterycall_leakage_scan(d, "y", c("inf", "fac", "dt", "uni")))
  expect_true(all(c("inf", "fac", "dt", "uni") %in% names(r)))
})

test_that("order invariance: shuffling rows gives the same findings", {
  d <- make_d()
  a <- mysterycall_leakage_scan(d, "y")
  b <- mysterycall_leakage_scan(d[sample(nrow(d)), ], "y")
  expect_identical(a, b)
})

test_that("refuses non-binary outcomes and bad arguments", {
  d <- make_d()
  expect_error(mysterycall_leakage_scan(d, "noise"), "binary")
  expect_error(mysterycall_leakage_scan(d, "tier"), "binary")
  expect_error(mysterycall_leakage_scan(d, "nope"))
  expect_error(mysterycall_leakage_scan(d, "y", "nope"))
  expect_error(mysterycall_leakage_scan(as.list(d), "y"))
  expect_error(mysterycall_leakage_scan(d, "y", min_n = 0))
  expect_identical(nrow(mysterycall_leakage_scan(d[0, ], "y")), 0L)
})

collect_warnings <- function(expr) {
  w <- character(0)
  withCallingHandlers(
    suppressMessages(tryCatch(expr, error = function(e) NULL)),
    warning = function(cnd) { w <<- c(w, conditionMessage(cnd)); invokeRestart("muffleWarning") }
  )
  w
}

test_that("logistic_model warns about leakage unless leakage_check = FALSE", {
  skip_if_not_installed("lme4")
  set.seed(2)
  d <- data.frame(clinic = rep(1:20, each = 6), insurance = rep(c("M", "P"), 60))
  d$y <- rbinom(120, 1, 0.5)
  d$leak <- ifelse(d$y == 1, "obtained", "not")
  w <- collect_warnings(mysterycall_logistic_model(d, "y", c("insurance", "leak"), "clinic"))
  expect_true(any(grepl("leakage.*`leak`", w)))
  w <- collect_warnings(mysterycall_logistic_model(d, "y", c("insurance", "leak"), "clinic",
                                                   leakage_check = FALSE))
  expect_false(any(grepl("leakage", w)))
  w <- collect_warnings(mysterycall_logistic_model(d, "y", "insurance", "clinic"))
  expect_false(any(grepl("leakage", w)))
  expect_error(mysterycall_logistic_model(d, "y", "insurance", "clinic", leakage_check = NA))
})

test_that("auto_model warns only when the outcome is binary", {
  skip_if_not_installed("lme4")
  set.seed(3)
  d <- data.frame(clinic = rep(1:15, each = 4), insurance = rep(c("M", "P"), 30))
  d$y <- rbinom(60, 1, 0.5)
  d$leak <- ifelse(d$y == 1, "a", "b")
  w <- collect_warnings(mysterycall_auto_model(d, "y", c("insurance", "leak"), "clinic",
                                               include_lmm = FALSE))
  expect_true(any(grepl("leakage", w)))
  w <- collect_warnings(mysterycall_auto_model(d, "y", c("insurance", "leak"), "clinic",
                                               include_lmm = FALSE, leakage_check = FALSE))
  expect_false(any(grepl("leakage", w)))
  d$days <- rpois(60, 10)
  w <- collect_warnings(mysterycall_auto_model(d, "days", c("insurance", "leak"), "clinic",
                                               include_lmm = FALSE))
  expect_false(any(grepl("leakage", w)))
})
