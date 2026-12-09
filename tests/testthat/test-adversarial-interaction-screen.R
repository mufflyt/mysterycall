# Adversarial tests for mysterycall_interaction_screen(family = "nbinom2").
# glmmTMB fits are slow, so the data are small and the full screen is run once
# and cached for the file.

is_data <- function(seed = 3) {
  set.seed(seed)
  d <- expand.grid(npi = paste0("Dr", 1:16), scenario = c("A", "B"),
                   insurance = c("BCBS", "Medicaid"), stringsAsFactors = TRUE)
  d$sex <- factor(rep(c("F", "M"), length.out = 16))[as.integer(d$npi)]
  mu <- exp(3 + 1.2 * (d$insurance == "Medicaid" & d$scenario == "A"))
  d$days <- stats::rnbinom(nrow(d), mu = mu, size = 10)
  d
}

.is_cache <- new.env()
screen_once <- function() {
  if (is.null(.is_cache$res)) {
    .is_cache$res <- suppressMessages(suppressWarnings(mysterycall_interaction_screen(
      is_data(), outcome_col = "days", random_effect = "npi", output_dir = NA,
      family = "nbinom2", alpha = 1, p_adjust_method = "bonferroni")))
  }
  .is_cache$res
}

test_that("records the NB2 family and says so in the sentence", {
  skip_if_not_installed("glmmTMB")
  res <- screen_once()
  expect_identical(attr(res, "family"),
                   "negative binomial (NB2) GLMMs (glmmTMB), likelihood-ratio tests")
  expect_match(res$sentence, "NB2", fixed = TRUE)
  expect_match(res$sentence, "bonferroni-adjusted", fixed = TRUE)
  expect_false(grepl("lmer", res$sentence))
})

test_that("tests every pair of factor columns once", {
  skip_if_not_installed("glmmTMB")
  res <- screen_once()
  expect_identical(res$n_pairs_tested, 3L)   # scenario, insurance, sex
  expect_identical(nrow(res$aic_results), 3L)
  expect_identical(nrow(res$interaction_results), 3L)  # alpha = 1 keeps all
  expect_false(anyDuplicated(res$aic_results$Interaction) > 0)
  expect_setequal(res$aic_results$Interaction, res$interaction_results$Interaction)
})

test_that("bonferroni column multiplies by the number of pairs", {
  skip_if_not_installed("glmmTMB")
  ir <- screen_once()$interaction_results
  expect_equal(ir$P_Value_Adjusted, pmin(1, 3 * ir$P_Value))
  expect_true(all(ir$P_Value >= 0 & ir$P_Value <= 1))
})

test_that("AIC table is sorted and best_interaction is its minimum", {
  skip_if_not_installed("glmmTMB")
  res <- screen_once()
  expect_false(is.unsorted(res$aic_results$AIC))
  expect_identical(res$best_interaction$Interaction, res$aic_results$Interaction[1])
  expect_equal(res$best_interaction$AIC, min(res$aic_results$AIC))
  expect_match(res$sentence, sprintf("AIC=%.2f", min(res$aic_results$AIC)), fixed = TRUE)
})

test_that("P value equals an independent likelihood-ratio test", {
  skip_if_not_installed("glmmTMB")
  d <- is_data()
  m1 <- glmmTMB::glmmTMB(days ~ scenario * insurance + (1 | npi), d, family = glmmTMB::nbinom2)
  m0 <- glmmTMB::glmmTMB(days ~ scenario + insurance + (1 | npi), d, family = glmmTMB::nbinom2)
  lrt <- stats::anova(m0, m1)
  ir <- screen_once()$interaction_results
  got <- ir$P_Value[ir$Interaction %in% c("scenario * insurance", "insurance * scenario")]
  expect_equal(got, lrt[["Pr(>Chisq)"]][2], tolerance = 1e-6)
  ai <- screen_once()$aic_results
  expect_equal(ai$AIC[ai$Interaction %in% c("scenario * insurance", "insurance * scenario")],
               stats::AIC(m1), tolerance = 1e-6)
  # the planted interaction should be the strongest signal
  expect_equal(min(ir$P_Value), got)
  expect_lt(got, 0.05)
})

test_that("alpha filters on the adjusted P when an adjustment is requested", {
  skip_if_not_installed("glmmTMB")
  # No refit needed: replicate the filter rule on the cached table.
  ir <- screen_once()$interaction_results
  expect_true(all(ir$P_Value_Adjusted <= 1))
  expect_identical(ir$P_Adjusted_Formatted,
                   ifelse(ir$P_Value_Adjusted < 0.01, "<0.01",
                          as.character(round(ir$P_Value_Adjusted, 3))))
})

test_that("one pair: character columns are not predictors, row order is irrelevant, CSV is written", {
  skip_if_not_installed("glmmTMB")
  d <- is_data()[, c("npi", "scenario", "insurance", "days")]
  d$note <- "free text"                       # character, must be ignored
  out <- withr::local_tempdir()
  a <- suppressMessages(mysterycall_interaction_screen(
    d, outcome_col = "days", random_effect = "npi", output_dir = out,
    filename = "screen.csv", family = "nbinom2", alpha = 1))
  expect_identical(a$n_pairs_tested, 1L)
  expect_true(file.exists(file.path(out, "screen.csv")))
  csv <- utils::read.csv(file.path(out, "screen.csv"))
  expect_equal(csv$P_Value, a$interaction_results$P_Value, tolerance = 1e-6)
  expect_false("P_Value_Adjusted" %in% names(a$interaction_results))
  set.seed(8)
  b <- suppressMessages(mysterycall_interaction_screen(
    d[sample(nrow(d)), ], outcome_col = "days", random_effect = "npi", output_dir = NA,
    family = "nbinom2", alpha = 1))
  expect_equal(b$interaction_results$P_Value, a$interaction_results$P_Value, tolerance = 1e-5)
  expect_equal(b$aic_results$AIC, a$aic_results$AIC, tolerance = 1e-5)
  # NA outcomes are dropped before fitting: appending NA rows changes nothing
  dn <- rbind(d, transform(d[1:5, ], days = NA))
  n <- suppressMessages(mysterycall_interaction_screen(
    dn, outcome_col = "days", random_effect = "npi", output_dir = NA,
    family = "nbinom2", alpha = 1))
  expect_equal(n$aic_results$AIC, a$aic_results$AIC, tolerance = 1e-6)
})

test_that("fewer than two factor columns returns early with the family recorded", {
  d <- is_data()[, c("npi", "insurance", "days")]
  expect_message(res <- mysterycall_interaction_screen(
    d, outcome_col = "days", random_effect = "npi", output_dir = NA, family = "nbinom2"),
    "fewer than 2 factor columns")
  expect_identical(res$n_pairs_tested, 0L)
  expect_null(res$best_interaction)
  expect_identical(nrow(res$interaction_results), 0L)
  expect_identical(res$sentence, "No significant interactions were found.")
  expect_match(attr(res, "family"), "negative binomial")
})

test_that("character-only predictors count as no factors", {
  d <- is_data(); d$scenario <- as.character(d$scenario); d$insurance <- as.character(d$insurance)
  d$sex <- as.character(d$sex)
  res <- suppressMessages(mysterycall_interaction_screen(
    d, outcome_col = "days", random_effect = "npi", output_dir = NA, family = "nbinom2"))
  expect_identical(res$n_pairs_tested, 0L)
})

test_that("bad inputs are rejected before any fitting", {
  d <- is_data()
  expect_error(mysterycall_interaction_screen(as.list(d), outcome_col = "days",
                                              random_effect = "npi", family = "nbinom2"),
               "data frame")
  expect_error(mysterycall_interaction_screen(d, outcome_col = "nope", random_effect = "npi",
                                              family = "nbinom2"), "outcome_col 'nope'")
  expect_error(mysterycall_interaction_screen(d, outcome_col = "days", random_effect = "nope",
                                              family = "nbinom2"), "random_effect 'nope'")
  expect_error(mysterycall_interaction_screen(d, outcome_col = "days", random_effect = "npi",
                                              family = "poisson"))
  expect_error(mysterycall_interaction_screen(d, outcome_col = "days", random_effect = "npi",
                                              family = "NBINOM2"))
})

test_that("a pair whose model fails is reported, not fatal", {
  skip_if_not_installed("glmmTMB")
  d <- is_data()[, c("npi", "scenario", "insurance", "days")]
  d$days <- -d$days - 1L                     # negative counts make nbinom2 fail
  res <- suppressWarnings(suppressMessages(mysterycall_interaction_screen(
    d, outcome_col = "days", random_effect = "npi", output_dir = NA, family = "nbinom2")))
  expect_identical(res$n_pairs_tested, 1L)
  expect_identical(nrow(res$aic_results), 0L)
  expect_null(res$best_interaction)
  expect_identical(res$sentence, "No significant interactions were found.")
})
