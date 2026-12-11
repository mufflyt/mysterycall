# Error class 2: effect sizes typed by hand, or a CI from a different SE.

make_counts <- function() {
  set.seed(11)
  data.frame(y = rpois(200, rep(c(5, 7.3), 100)),
             arm = factor(rep(c("BCBS", "Medicaid"), 100)),
             grp = factor(rep(1:20, each = 10)),
             scen = factor(rep(c("s1", "s2", "s3", "s4"), 50)))
}

test_that("report_effect takes estimate, SE, CI and p from one glm", {
  d <- make_counts()
  fit <- glm(y ~ arm, family = poisson(), data = d)
  r <- mysterycall_report_effect(fit, "armMedicaid")
  co <- coef(summary(fit))["armMedicaid", ]
  expect_equal(r$estimate, exp(co[[1]]))
  expect_equal(r$std_error, co[[2]])            # link scale, never exp(SE)
  expect_equal(r$conf_low, exp(co[[1]] - qnorm(0.975) * co[[2]]))
  expect_equal(r$conf_high, exp(co[[1]] + qnorm(0.975) * co[[2]]))
  expect_equal(r$p_value, co[[4]])
  expect_identical(r$label, "IRR")
  expect_identical(r$text, sprintf("IRR %.2f (95%% CI %.2f to %.2f)", r$estimate, r$conf_low, r$conf_high))
  expect_match(r$relative, "^[0-9]+% longer$")
})

test_that("report_effect refuses numbers as input", {
  expect_error(mysterycall_report_effect(0.336, "armMedicaid"), "not typed numbers")
  expect_error(mysterycall_report_effect(c(1.46, 1.21, 1.76), "x"), "not typed numbers")
  expect_error(mysterycall_report_effect("IRR 0.336", "x"), "not typed numbers")
})

test_that("report_effect errors on unknown and ambiguous terms", {
  d <- make_counts()
  fit <- glm(y ~ arm + scen, family = poisson(), data = d)
  expect_error(mysterycall_report_effect(fit, "insurance"), "not in the model")
  expect_error(mysterycall_report_effect(fit, "scen"), "matches several")
  # A unique prefix resolves to the one coefficient.
  expect_identical(mysterycall_report_effect(fit, "arm")$term, "armMedicaid")
})

test_that("report_effect refuses to exponentiate an identity link", {
  d <- make_counts()
  fit <- glm(y ~ arm, data = d)
  expect_error(mysterycall_report_effect(fit, "armMedicaid"), "identity link")
  r <- mysterycall_report_effect(fit, "armMedicaid", exponentiate = FALSE)
  expect_equal(r$estimate, unname(coef(fit)["armMedicaid"]))
  expect_true(is.na(r$relative))
})

test_that("report_effect labels logit models as OR and honours conf_level", {
  d <- make_counts(); d$b <- as.integer(d$y > 6)
  fit <- glm(b ~ arm, family = binomial(), data = d)
  r <- mysterycall_report_effect(fit, "armMedicaid", conf_level = 0.9, more = "higher odds",
                                 less = "lower odds")
  expect_identical(r$label, "OR")
  expect_match(r$text, "90% CI")
  expect_match(r$relative, "odds$")
})

test_that("report_effect reads lme4 and glmmTMB fits", {
  skip_if_not_installed("lme4")
  d <- make_counts()
  g <- suppressMessages(lme4::glmer(y ~ arm + (1 | grp), family = poisson(), data = d))
  r <- mysterycall_report_effect(g, "armMedicaid")
  expect_equal(r$std_error, coef(summary(g))["armMedicaid", 2])
  l <- suppressMessages(lme4::lmer(y ~ arm + (1 | grp), data = d))
  rl <- mysterycall_report_effect(l, "armMedicaid", exponentiate = FALSE)
  expect_equal(rl$p_value, 2 * pnorm(-abs(lme4::fixef(l)[["armMedicaid"]] / coef(summary(l))["armMedicaid", 2])))
  skip_if_not_installed("glmmTMB")
  t <- glmmTMB::glmmTMB(y ~ arm + (1 | grp), family = poisson(), data = d)
  rt <- mysterycall_report_effect(t, "armMedicaid")
  expect_equal(rt$std_error, summary(t)$coefficients$cond["armMedicaid", 2])
})

test_that("report_effect unwraps a package model object and rejects other classes", {
  d <- make_counts()
  fit <- glm(y ~ arm, family = poisson(), data = d)
  wrapped <- structure(list(model = fit), class = "mysterycall_nb_model")
  expect_equal(mysterycall_report_effect(wrapped, "armMedicaid")$estimate,
               mysterycall_report_effect(fit, "armMedicaid")$estimate)
  expect_error(mysterycall_report_effect(lm(y ~ arm, d), "armMedicaid"), "Unsupported")
})
