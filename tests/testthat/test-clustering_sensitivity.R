skip_if_not_installed("glmmTMB")

set.seed(42)
n_phys <- 60
phys <- data.frame(npi = seq_len(n_phys), practice = c(rep(1:20, each = 2), 21:40))
d <- phys[rep(seq_len(n_phys), each = 4), ]
d$ins <- rep(c("A", "B"), nrow(d) / 2)
d$sc  <- rep(c("x", "x", "y", "y"), n_phys)
u <- stats::rnorm(n_phys, 0, 0.4)[d$npi]
d$bd <- stats::rnbinom(nrow(d), mu = exp(3 + u + 0.4 * (d$ins == "B" & d$sc == "y")), size = 4)

test_that("four structures are fitted and the one-per-cluster subset keeps whole units", {
  r <- mysterycall_clustering_sensitivity(d, bd ~ ins * sc, bd ~ ins + sc, "npi", "practice")
  expect_identical(r$model, c("primary", "nested", "cluster_only", "one_unit_per_cluster"))
  expect_identical(r$n[1:3], rep(nrow(d), 3L))
  expect_identical(r$n_clusters[4], 40L)
  expect_identical(r$n_units[4], 40L)
  expect_identical(r$n[4], 40L * 4L)
  expect_true(all(r$lrt_p > 0 & r$lrt_p < 1))
  expect_identical(unname(attr(r, "sharing")), c(40L, 20L, 160L))
})

test_that("a unit in two clusters is refused", {
  bad <- d; bad$practice[1] <- 99
  expect_error(mysterycall_clustering_sensitivity(bad, bd ~ ins * sc, bd ~ ins + sc, "npi", "practice"),
               "more than one cluster")
})
