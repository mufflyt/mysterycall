# Adversarial tests for mysterycall_cluster_resample() and the cluster
# argument of mysterycall_bootstrap_ci()

make_d <- function() {
  data.frame(npi = rep(c("a", "b", "c", "d"), c(1, 2, 3, 4)), y = 1:10,
             stringsAsFactors = FALSE)
}

test_that("draws whole clusters: every drawn cluster keeps all its rows", {
  d <- make_d()
  for (s in 1:25) {
    out <- mysterycall_cluster_resample(d, "npi", seed = s)
    expect_identical(length(unique(out$.boot_cluster)), 4L)
    sizes <- tapply(out$npi, out$.boot_cluster, function(z) length(z))
    ids <- tapply(out$npi, out$.boot_cluster, function(z) unique(z))
    expect_true(all(vapply(ids, length, integer(1)) == 1L))
    expect_identical(as.integer(sizes), as.integer(table(d$npi)[unlist(ids)]))
    expect_true(all(out$y %in% d$y))
  }
})

test_that("a duplicated cluster gets distinct .boot_cluster ids", {
  d <- make_d()
  dup_seen <- FALSE
  for (s in 1:50) {
    out <- mysterycall_cluster_resample(d, "npi", seed = s)
    per_npi <- tapply(out$.boot_cluster, out$npi, function(z) length(unique(z)))
    if (any(per_npi > 1)) dup_seen <- TRUE
    expect_identical(sort(unique(out$.boot_cluster)), 1:4)
  }
  expect_true(dup_seen)
})

test_that("seed makes the draw reproducible and leaves the caller RNG alone", {
  d <- make_d()
  set.seed(99)
  before <- .Random.seed
  a <- mysterycall_cluster_resample(d, "npi", seed = 7)
  expect_identical(.Random.seed, before)
  b <- mysterycall_cluster_resample(d, "npi", seed = 7)
  expect_identical(a, b)
})

test_that("without seed the caller stream is used", {
  d <- make_d()
  set.seed(3); a <- mysterycall_cluster_resample(d, "npi")
  set.seed(3); b <- mysterycall_cluster_resample(d, "npi")
  expect_identical(a, b)
})

test_that("single cluster and single row work", {
  one <- data.frame(npi = "a", y = 1)
  out <- mysterycall_cluster_resample(one, "npi", seed = 1)
  expect_identical(nrow(out), 1L)
  expect_identical(out$.boot_cluster, 1L)
  big <- data.frame(npi = rep("a", 5), y = 1:5)
  expect_identical(mysterycall_cluster_resample(big, "npi", seed = 1)$y, 1:5)
})

test_that("factor, numeric and unicode cluster ids work", {
  d <- make_d()
  d$f <- factor(d$npi, levels = c("d", "c", "b", "a", "unused"))
  d$num <- as.numeric(factor(d$npi)) * 1e9
  d$u <- c("é", "日", "日", rep("x", 7))
  for (col in c("f", "num", "u")) {
    out <- mysterycall_cluster_resample(d, col, seed = 2)
    expect_true(all(out[[col]] %in% d[[col]]))
  }
})

test_that("refuses NA clusters, empty data and bad arguments", {
  d <- make_d()
  d$npi[3] <- NA
  expect_error(mysterycall_cluster_resample(d, "npi"), "NA")
  expect_error(mysterycall_cluster_resample(make_d()[0, ], "npi"))
  expect_error(mysterycall_cluster_resample(make_d(), "nope"))
  expect_error(mysterycall_cluster_resample(make_d(), c("npi", "y")))
  expect_error(mysterycall_cluster_resample(list(npi = 1), "npi"))
  expect_error(mysterycall_cluster_resample(make_d(), "npi", seed = "a"))
  d2 <- make_d(); d2$.boot_cluster <- 1
  expect_error(mysterycall_cluster_resample(d2, "npi"), ".boot_cluster")
})

test_that("row names are reset and columns preserved", {
  d <- make_d(); rownames(d) <- letters[1:10]
  out <- mysterycall_cluster_resample(d, "npi", seed = 1)
  expect_identical(rownames(out), as.character(seq_len(nrow(out))))
  expect_identical(names(out), c(names(d), ".boot_cluster"))
})

test_that("bootstrap_ci cluster: wider interval under strong clustering", {
  set.seed(10)
  d <- data.frame(npi = rep(1:30, each = 10))
  d$accepted <- rep(rbinom(30, 1, 0.5), each = 10)
  row <- mysterycall_bootstrap_ci(d, "accepted", n_boot = 500, seed = 1)
  cl <- mysterycall_bootstrap_ci(d, "accepted", n_boot = 500, seed = 1, cluster = "npi")
  expect_identical(cl$estimate, row$estimate)
  expect_identical(cl$n, row$n)
  expect_gt(cl$upper_ci - cl$lower_ci, 2 * (row$upper_ci - row$lower_ci))
})

test_that("bootstrap_ci cluster: default unchanged, NA outcome rows dropped first", {
  set.seed(4)
  d <- data.frame(g = rep(c("A", "B"), 50), y = rbinom(100, 1, 0.4),
                  npi = rep(1:20, 5))
  expect_identical(mysterycall_bootstrap_ci(d, "y", "g", n_boot = 200, seed = 1),
                   mysterycall_bootstrap_ci(d, "y", "g", n_boot = 200, seed = 1,
                                            cluster = NULL))
  d$y[1] <- NA; d$npi[1] <- NA
  expect_no_error(mysterycall_bootstrap_ci(d, "y", "g", n_boot = 200, seed = 1,
                                           cluster = "npi"))
  d$npi[2] <- NA
  expect_error(mysterycall_bootstrap_ci(d, "y", "g", n_boot = 200, seed = 1,
                                        cluster = "npi"), "NA")
  expect_error(mysterycall_bootstrap_ci(d, "y", cluster = "missing_col"))
})

test_that("bootstrap_ci cluster: seed leaves caller RNG untouched", {
  d <- data.frame(y = rep(0:1, 20), npi = rep(1:10, 4))
  set.seed(5); before <- .Random.seed
  mysterycall_bootstrap_ci(d, "y", n_boot = 100, seed = 2, cluster = "npi")
  expect_identical(.Random.seed, before)
})
