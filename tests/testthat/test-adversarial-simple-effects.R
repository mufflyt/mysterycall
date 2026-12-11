# Adversarial tests for mysterycall_simple_effects(): the multiplicity
# adjustment must span the whole family of by-group contrasts. Most checks use
# fast lm() fits (emmeans supports them); one small glmmTMB fit covers ratios.

se_data <- function(seed = 42, n_ins = 2, n_sc = 3, n_per = 12) {
  set.seed(seed)
  d <- expand.grid(rep = seq_len(n_per),
                   scenario = factor(LETTERS[seq_len(n_sc)]),
                   insurance = factor(c("BCBS", "Medicaid", "Aetna")[seq_len(n_ins)]))
  d$days <- 20 + 3 * (d$insurance == "Medicaid") + 4 * (d$scenario == "A") *
    (d$insurance == "Medicaid") + rnorm(nrow(d), 0, 4)
  d
}
lm_fit <- function(d) stats::lm(days ~ insurance * scenario, data = d)

test_that("bonferroni p_adjusted multiplies by the whole family size", {
  skip_if_not_installed("emmeans")
  se <- mysterycall_simple_effects(lm_fit(se_data()), "insurance", "scenario")
  expect_identical(nrow(se), 3L)
  expect_identical(se$family_size, rep(3L, 3))
  expect_equal(se$p_adjusted, pmin(1, 3 * se$p_raw))
  expect_equal(se$p_adjusted, stats::p.adjust(se$p_raw, "bonferroni"))
  expect_true(all(se$p_adjusted >= se$p_raw))
  expect_true(any(se$p_adjusted > se$p_raw))
  expect_identical(se$adjust, rep("bonferroni", 3))
})

test_that("result differs from emmeans' within-by adjustment, which is a no-op here", {
  skip_if_not_installed("emmeans")
  fit <- lm_fit(se_data())
  se <- mysterycall_simple_effects(fit, "insurance", "scenario")
  emm <- emmeans::emmeans(fit, specs = "insurance", by = "scenario")
  within <- as.data.frame(emmeans::contrast(emm, method = "revpairwise", adjust = "bonferroni"))
  # one contrast per by-group, so within-group Bonferroni leaves P unchanged
  expect_equal(within$p.value, se$p_raw)
  expect_false(isTRUE(all.equal(se$p_adjusted, within$p.value)))
})

test_that("p_raw equals emmeans' unadjusted P in the same order", {
  skip_if_not_installed("emmeans")
  fit <- lm_fit(se_data())
  se <- mysterycall_simple_effects(fit, "insurance", "scenario")
  ref <- as.data.frame(emmeans::contrast(emmeans::emmeans(fit, "insurance", by = "scenario"),
                                         method = "revpairwise", adjust = "none"))
  expect_equal(se$p_raw, ref$p.value)
  expect_equal(se$estimate, ref$estimate)
  expect_identical(se$scenario, as.character(ref$scenario))
  expect_identical(se$contrast, as.character(ref$contrast))
})

test_that("every p.adjust method matches p.adjust over the family", {
  skip_if_not_installed("emmeans")
  fit <- lm_fit(se_data())
  for (m in c("holm", "hochberg", "hommel", "BH", "BY", "fdr", "none")) {
    se <- mysterycall_simple_effects(fit, "insurance", "scenario", adjust = m)
    expect_equal(se$p_adjusted, stats::p.adjust(se$p_raw, method = m), info = m)
    expect_identical(unique(se$adjust), m)
  }
})

test_that("adjust = 'none' leaves P and CI unchanged", {
  skip_if_not_installed("emmeans")
  se <- mysterycall_simple_effects(lm_fit(se_data()), "insurance", "scenario", adjust = "none")
  expect_equal(se$p_adjusted, se$p_raw)
  expect_equal(se$lower_ci_adj, se$lower_ci)
  expect_equal(se$upper_ci_adj, se$upper_ci)
})

test_that("adjusted CI uses the family-wide Bonferroni critical value", {
  skip_if_not_installed("emmeans")
  fit <- lm_fit(se_data(n_ins = 3, n_sc = 2))
  se <- mysterycall_simple_effects(fit, "insurance", "scenario")
  expect_identical(nrow(se), 6L)              # 3 pairwise contrasts x 2 scenarios
  expect_identical(se$family_size, rep(6L, 6))
  ref <- as.data.frame(emmeans::contrast(emmeans::emmeans(fit, "insurance", by = "scenario"),
                                         method = "revpairwise", adjust = "none"))
  crit <- stats::qt(1 - 0.05 / (2 * 6), df = ref$df)
  expect_equal(se$lower_ci_adj, ref$estimate - crit * ref$SE, tolerance = 1e-8)
  expect_equal(se$upper_ci_adj, ref$estimate + crit * ref$SE, tolerance = 1e-8)
  expect_equal(se$p_adjusted, pmin(1, 6 * se$p_raw))
})

test_that("adjusted CIs contain the unadjusted CIs, which contain the estimate", {
  skip_if_not_installed("emmeans")
  se <- mysterycall_simple_effects(lm_fit(se_data(n_ins = 3)), "insurance", "scenario")
  expect_true(all(se$lower_ci_adj < se$lower_ci))
  expect_true(all(se$upper_ci_adj > se$upper_ci))
  expect_true(all(se$lower_ci < se$estimate & se$estimate < se$upper_ci))
})

test_that("output columns and names follow the by variable", {
  skip_if_not_installed("emmeans")
  se <- mysterycall_simple_effects(lm_fit(se_data()), "insurance", "scenario")
  expect_identical(names(se), c("scenario", "contrast", "estimate", "lower_ci", "upper_ci",
                                "lower_ci_adj", "upper_ci_adj", "p_raw", "p_adjusted",
                                "family_size", "adjust"))
  expect_identical(se$scenario, c("A", "B", "C"))
  expect_identical(unique(se$contrast), "Medicaid - BCBS")
  expect_type(se$scenario, "character")
})

test_that("swapping specs and by changes the family accordingly", {
  skip_if_not_installed("emmeans")
  se <- mysterycall_simple_effects(lm_fit(se_data()), "scenario", "insurance")
  expect_identical(nrow(se), 6L)              # 3 scenario pairs x 2 insurance arms
  expect_equal(se$p_adjusted, pmin(1, 6 * se$p_raw))
  expect_identical(names(se)[1], "insurance")
})

test_that("method = 'pairwise' flips sign but not P", {
  skip_if_not_installed("emmeans")
  fit <- lm_fit(se_data())
  a <- mysterycall_simple_effects(fit, "insurance", "scenario")
  b <- mysterycall_simple_effects(fit, "insurance", "scenario", method = "pairwise")
  expect_equal(b$estimate, -a$estimate)
  expect_equal(b$p_adjusted, a$p_adjusted)
  expect_identical(unique(b$contrast), "BCBS - Medicaid")
})

test_that("row order of the fitting data does not change the result", {
  skip_if_not_installed("emmeans")
  d <- se_data(); set.seed(9)
  a <- mysterycall_simple_effects(lm_fit(d), "insurance", "scenario")
  b <- mysterycall_simple_effects(lm_fit(d[sample(nrow(d)), ]), "insurance", "scenario")
  expect_equal(a, b)
})

test_that("idempotent: calling twice on one model gives identical output", {
  skip_if_not_installed("emmeans")
  fit <- lm_fit(se_data())
  expect_identical(mysterycall_simple_effects(fit, "insurance", "scenario"),
                   mysterycall_simple_effects(fit, "insurance", "scenario"))
})

test_that("bad arguments are rejected", {
  skip_if_not_installed("emmeans")
  fit <- lm_fit(se_data())
  expect_error(mysterycall_simple_effects(fit, "insurance", "scenario", adjust = "tukey"))
  expect_error(mysterycall_simple_effects(fit, c("insurance", "scenario"), "scenario"))
  expect_error(mysterycall_simple_effects(fit, "insurance", NA_character_))
  expect_error(mysterycall_simple_effects(fit, 1, "scenario"))
  expect_error(mysterycall_simple_effects(fit, "insurance", "nope"))
  expect_error(mysterycall_simple_effects(fit, "nope", "scenario"))
})

test_that("unicode factor levels survive into the output", {
  skip_if_not_installed("emmeans")
  d <- se_data(); levels(d$scenario) <- c("Cañada", "Zürich", "Oslo")
  se <- mysterycall_simple_effects(lm_fit(d), "insurance", "scenario")
  expect_identical(se$scenario, c("Cañada", "Zürich", "Oslo"))
})

test_that("glmmTMB nbinom2: ratios on the response scale, family-wide adjustment", {
  skip_if_not_installed("emmeans"); skip_if_not_installed("glmmTMB")
  set.seed(1)
  d <- expand.grid(npi = factor(1:25), scenario = factor(c("A", "B", "C")),
                   insurance = factor(c("BCBS", "Medicaid")))
  mu <- exp(3 + rnorm(25, 0, 0.3)[d$npi] + 0.4 * (d$insurance == "Medicaid"))
  d$days <- stats::rnbinom(nrow(d), mu = mu, size = 4)
  fit <- glmmTMB::glmmTMB(days ~ insurance * scenario + (1 | npi), data = d,
                          family = glmmTMB::nbinom2)
  se <- mysterycall_simple_effects(fit, "insurance", "scenario")
  expect_identical(unique(se$contrast), "Medicaid / BCBS")
  expect_true(all(se$estimate > 0))
  expect_equal(se$p_adjusted, pmin(1, 3 * se$p_raw))
  # ratio estimate sits at the geometric midpoint of its CI (log-scale symmetric)
  expect_equal(se$estimate, sqrt(se$lower_ci * se$upper_ci), tolerance = 1e-6)
  expect_equal(se$estimate, sqrt(se$lower_ci_adj * se$upper_ci_adj), tolerance = 1e-6)
  expect_true(all(se$lower_ci_adj < se$lower_ci))
  lnk <- mysterycall_simple_effects(fit, "insurance", "scenario", type = "link")
  expect_equal(lnk$estimate, log(se$estimate), tolerance = 1e-6)
  expect_equal(lnk$p_raw, se$p_raw)
})
