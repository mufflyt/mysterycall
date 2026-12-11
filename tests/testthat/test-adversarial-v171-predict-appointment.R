# Bugs in mysterycall_predict_appointment():
# * model.matrix() dropped rows with a missing covariate, so the SE vector
#   was shorter than the predictions and recycled onto the wrong rows;
# * SE errors became NA intervals silently;
# * with re.form = NULL the interval silently ignored random effects.

pa_fit <- function() {
  skip_if_not_installed("lme4")
  set.seed(2)
  df <- data.frame(
    practice  = rep(paste0("P", 1:10), each = 8),
    insurance = rep(c("Medicaid", "BCBS"), 40),
    age       = round(stats::runif(80, 20, 60))
  )
  df$accepted <- stats::rbinom(80, 1, stats::plogis(-1 + 0.04 * df$age))
  suppressMessages(suppressWarnings(
    mysterycall_logistic_model(df, "accepted", c("insurance", "age"), "practice")
  ))
}

test_that("an NA covariate row does not shift intervals onto other rows (exact case)", {
  fit <- pa_fit()
  nd <- data.frame(insurance = c("Medicaid", "BCBS", "Medicaid", "BCBS"),
                   age = c(NA, 30, 50, 40), practice = "new1")
  out <- mysterycall_predict_appointment(fit, nd)
  ref <- mysterycall_predict_appointment(fit, nd[2:4, ])
  expect_equal(nrow(out), nrow(nd))
  expect_true(is.na(out$prob[1]))
  expect_true(is.na(out$ci_lower[1]) && is.na(out$ci_upper[1]))
  expect_equal(out$ci_lower[2:4], ref$ci_lower)
  expect_equal(out$ci_upper[2:4], ref$ci_upper)
})

test_that("NA rows in the middle and at the end keep alignment", {
  fit <- pa_fit()
  nd <- data.frame(insurance = c("BCBS", "Medicaid", "BCBS", "Medicaid"),
                   age = c(25, NA, 45, NA), practice = "new1")
  out <- mysterycall_predict_appointment(fit, nd)
  single <- do.call(rbind, lapply(c(1, 3), function(i)
    mysterycall_predict_appointment(fit, nd[i, ])))
  expect_equal(out$ci_lower[c(1, 3)], single$ci_lower)
  expect_true(all(out$ci_lower[c(1, 3)] <= out$prob[c(1, 3)]))
  expect_true(all(out$ci_upper[c(1, 3)] >= out$prob[c(1, 3)]))
})

test_that("every row NA gives all-NA output with the right row count", {
  fit <- pa_fit()
  nd <- data.frame(insurance = c("BCBS", "Medicaid"), age = NA_real_,
                   practice = "new1")
  out <- mysterycall_predict_appointment(fit, nd)
  expect_equal(nrow(out), 2L)
  expect_true(all(is.na(out$prob)))
})

test_that("an SE failure warns instead of silently returning NA", {
  fit <- pa_fit()
  nd <- data.frame(insurance = "BCBS", age = 30, practice = "new1")
  local_mocked_bindings(
    vcov = function(object, ...) stop("vcov unavailable"),
    .package = "stats"
  )
  expect_warning(
    out <- mysterycall_predict_appointment(fit, nd),
    "Could not compute confidence intervals"
  )
  expect_false(is.na(out$prob))
  expect_true(is.na(out$ci_lower))
})

test_that("ci_basis records what the interval reflects", {
  fit <- pa_fit()
  nd <- data.frame(insurance = "BCBS", age = 30, practice = "P1")
  pop <- mysterycall_predict_appointment(fit, nd)
  expect_match(attr(pop, "ci_basis"), "fixed effects only")
  expect_message(
    cond <- mysterycall_predict_appointment(fit, nd, re.form = NULL),
    "fixed-effect uncertainty only"
  )
  expect_match(attr(cond, "ci_basis"), "random effects")
  none <- mysterycall_predict_appointment(fit, nd, ci = FALSE)
  expect_match(attr(none, "ci_basis"), "none")
})

test_that("invariant: one output row per newdata row, in order", {
  fit <- pa_fit()
  set.seed(3)
  nd <- data.frame(insurance = sample(c("BCBS", "Medicaid"), 25, TRUE),
                   age = sample(c(NA, 20:60), 25, TRUE), practice = "new1")
  out <- mysterycall_predict_appointment(fit, nd)
  expect_equal(nrow(out), 25L)
  expect_equal(out$age, nd$age)
  expect_equal(is.na(out$prob), is.na(nd$age))
  expect_equal(is.na(out$ci_lower), is.na(nd$age))
})
