nb_df <- function() {
  set.seed(7)
  d <- expand.grid(npi = paste0("Dr", 1:30), scenario = c("A", "B", "C"),
                   insurance = c("BCBS", "Medicaid"), stringsAsFactors = TRUE)
  d$sex <- factor(rep(c("F", "M"), length.out = 30))[as.integer(d$npi)]
  mu <- exp(3.5 + 0.4 * (d$insurance == "Medicaid" & d$scenario == "A"))
  d$days <- rnbinom(nrow(d), mu = mu, size = 3)
  d
}

test_that("default family is unchanged and recorded", {
  skip_if_not_installed("lmerTest")
  res <- suppressMessages(mysterycall_interaction_screen(
    nb_df(), outcome_col = "days", random_effect = "npi", output_dir = NA))
  expect_named(res, c("interaction_results", "aic_results",
                      "best_interaction", "n_pairs_tested", "sentence"))
  expect_match(attr(res, "family"), "linear mixed models")
  expect_false(grepl("NB2", res$sentence))
})

test_that("nbinom2 screens by LRT and says so", {
  skip_if_not_installed("glmmTMB")
  d <- nb_df()
  res <- suppressMessages(mysterycall_interaction_screen(
    d, outcome_col = "days", random_effect = "npi", output_dir = NA,
    family = "nbinom2", alpha = 1))
  expect_equal(res$n_pairs_tested, 3L)
  expect_match(attr(res, "family"), "negative binomial")
  expect_match(res$sentence, "NB2")
  m1 <- glmmTMB::glmmTMB(days ~ insurance * scenario + (1 | npi), d, family = glmmTMB::nbinom2)
  m0 <- glmmTMB::glmmTMB(days ~ insurance + scenario + (1 | npi), d, family = glmmTMB::nbinom2)
  p  <- stats::anova(m0, m1)[["Pr(>Chisq)"]][2]
  got <- res$interaction_results$P_Value[res$interaction_results$Interaction %in%
                                           c("scenario * insurance", "insurance * scenario")]
  expect_equal(got, p)
})
