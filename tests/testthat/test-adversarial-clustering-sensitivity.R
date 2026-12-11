# Adversarial tests for mysterycall_clustering_sensitivity().

make_cs <- function(seed = 1) {
  set.seed(seed)
  # 30 units in 20 practices: practices 1-10 hold two units, 11-20 hold one.
  practice <- c(rep(1:10, each = 2), 11:20)
  n_calls <- rep(4L, 30); n_calls[c(2, 3)] <- 6L   # unit 2 beats 1, unit 3 beats 4
  d <- data.frame(npi = rep(sprintf("U%02d", 1:30), n_calls),
                  practice = rep(sprintf("P%02d", practice), n_calls),
                  stringsAsFactors = FALSE)
  d$ins <- rep(c("A", "B"), length.out = nrow(d))
  d$sc <- rep(c("x", "x", "y", "y"), length.out = nrow(d))
  d$bd <- stats::rnbinom(nrow(d), mu = 25, size = 3)
  d
}

test_that("errors that need no model fit", {
  skip_if_not_installed("glmmTMB")
  d <- make_cs()
  f <- bd ~ ins * sc; r <- bd ~ ins + sc
  expect_error(mysterycall_clustering_sensitivity(d, f, r, "nope", "practice"), "nope")
  expect_error(mysterycall_clustering_sensitivity(d, f, r, "npi", "nope"), "nope")
  expect_error(mysterycall_clustering_sensitivity(as.list(d), f, r, "npi", "practice"))
  expect_error(mysterycall_clustering_sensitivity(d, "bd ~ ins", r, "npi", "practice"))
  d1 <- d; d1$npi[1] <- NA
  expect_error(mysterycall_clustering_sensitivity(d1, f, r, "npi", "practice"), "must not be NA")
  d2 <- d; d2$practice[1] <- NA
  expect_error(mysterycall_clustering_sensitivity(d2, f, r, "npi", "practice"), "must not be NA")
  d3 <- d; d3$practice[d3$npi == "U01"][1] <- "P99"
  expect_error(mysterycall_clustering_sensitivity(d3, f, r, "npi", "practice"),
               "1 unit\\(s\\) appear in more than one cluster")
  d4 <- d3; d4$practice[d4$npi == "U05"][1] <- "P98"
  expect_error(mysterycall_clustering_sensitivity(d4, f, r, "npi", "practice"), "^2 unit")
})

test_that("bookkeeping: n, n_units, n_clusters and sharing per structure", {
  skip_if_not_installed("glmmTMB")
  skip_on_cran()
  d <- make_cs()
  res <- suppressWarnings(mysterycall_clustering_sensitivity(d, bd ~ ins * sc, bd ~ ins + sc,
                                                             "npi", "practice"))
  expect_identical(res$model, c("primary", "nested", "cluster_only", "one_unit_per_cluster"))
  expect_identical(nrow(d), 124L)
  expect_identical(res$n[1:3], rep(124L, 3))
  expect_identical(res$n_units, c(30L, 30L, 30L, 20L))
  expect_identical(res$n_clusters, rep(20L, 4))
  # one unit per practice: 10 shared practices keep the busier unit.
  # P01: U01 (4) vs U02 (6) -> U02; P02: U03 (6) vs U04 (4) -> U03;
  # P03..P10 tie at 4 -> the lower id (U05, U07, ..., U19); P11..P20 single units.
  keep <- c("U02", "U03", sprintf("U%02d", seq(5, 19, 2)), sprintf("U%02d", 21:30))
  expect_identical(res$n[4], as.integer(sum(d$npi %in% keep)))
  expect_identical(res$n[4], 6L + 6L + 8L * 4L + 10L * 4L)
  sh <- attr(res, "sharing")
  expect_identical(names(sh), c("clusters", "shared_clusters", "calls_in_shared"))
  expect_identical(unname(sh), c(20L, 10L, 84L))
  m <- attr(res, "models")
  expect_identical(names(m), res$model)
  expect_true(all(vapply(m, inherits, logical(1), "glmmTMB")))
  expect_identical(sort(unique(as.character(m$one_unit_per_cluster$frame$.unit))), sort(keep))
  expect_true(all(res$lrt_p >= 0 & res$lrt_p <= 1, na.rm = TRUE))
  expect_true(all(is.finite(res$aic_full) | is.na(res$aic_full)))
  expect_equal(res$aic_full[1], stats::AIC(m$primary))
})
