# Error class 4: duplicate calls per unit x arm, and name/NPI maps that are
# not one-to-one used as a cluster.

test_that("check_unit_ids reports duplicates within unit x arm", {
  d <- data.frame(npi = c("1", "1", "1", "2"), arm = c("M", "B", "M", "M"))
  expect_error(mysterycall_check_unit_ids(d, "npi", arm_col = "arm"), "repeated within 'arm': 1")
  r <- mysterycall_check_unit_ids(d, "npi", arm_col = "arm", action = "report")
  expect_identical(r$n, 1L)
  # One call per unit and arm is clean.
  expect_identical(nrow(mysterycall_check_unit_ids(d[-3, ], "npi", arm_col = "arm")), 0L)
  # Without an arm every repeat is a duplicate.
  expect_error(mysterycall_check_unit_ids(d[-3, ], "npi"), "repeated")
})

test_that("check_unit_ids catches names shared by NPIs and NPIs with two names", {
  d <- data.frame(npi = c("1", "2", "3", "3"),
                  last = c("Lee", " lee", "Ng", "Nguyen"),
                  arm = c("M", "M", "M", "B"))
  r <- mysterycall_check_unit_ids(d, "npi", name_col = "last", arm_col = "arm", action = "report")
  expect_true(any(grepl("different physicians merged", r$problem)))
  expect_true(any(grepl("one physician split", r$problem)))
  expect_match(r$examples[grepl("merged", r$problem)], "lee")
})

test_that("check_unit_ids flags missing ids and passes clean data", {
  d <- data.frame(npi = c("1", NA, ""), last = c("A", "B", "C"))
  expect_error(mysterycall_check_unit_ids(d, "npi"), "missing 'npi': 2")
  ok <- data.frame(npi = c("1", "2"), last = c("A", "B"))
  expect_identical(nrow(mysterycall_check_unit_ids(ok, "npi", name_col = "last")), 0L)
})

test_that("model helpers refuse to cluster on a last name that merges physicians", {
  skip_if_not_installed("lme4")
  set.seed(3)
  d <- data.frame(npi = rep(sprintf("1%09d", 1:30), each = 2),
                  last = rep(c(rep("Smith", 2), paste0("N", 3:30)), each = 2),
                  insurance = rep(c("Medicaid", "BCBS"), 30),
                  wait = rpois(60, 10))
  expect_error(mysterycall_lmm(d, outcome = "wait", predictors = "insurance",
                               random_intercept = "last"),
               "does not identify one physician")
  expect_error(mysterycall_hurdle_wait(transform(d, got = TRUE), "got", "wait", "insurance",
                                       random_intercept = "last"),
               "does not identify one physician")
  # A distinct last name per NPI is not refused by the guard.
  d$last <- rep(paste0("N", 1:30), each = 2)
  expect_no_error(mysterycall:::.mc_guard_cluster_id(d, "last"))
  # Clustering on the NPI itself, or on a non-name column, is never refused.
  expect_no_error(mysterycall:::.mc_guard_cluster_id(d, "npi"))
  expect_no_error(mysterycall:::.mc_guard_cluster_id(transform(d, last = "x"), "insurance"))
})

