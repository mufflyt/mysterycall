# Adversarial tests for mysterycall_medicaid_refusal_rate().

test_that("known answer on the documented example", {
  st <- c("2", "1", "1", "4", "3")
  ins <- c("Medicaid", "Medicaid", "Medicaid", "Medicaid", "BCBS")
  r <- mysterycall_medicaid_refusal_rate(st, ins, reached = rep(TRUE, 5))
  expect_identical(r$numerator, 1L)
  expect_identical(r$denominator, 3L)
  expect_equal(r$pct, 100 / 3)
  expect_identical(r$reached_denominator, 4L)
  expect_equal(r$reached_pct, 25)
})

test_that("without reached only three elements are returned", {
  r <- mysterycall_medicaid_refusal_rate(c("2", "1"), c("Medicaid", "Medicaid"))
  expect_identical(names(r), c("numerator", "denominator", "pct"))
  expect_equal(r$pct, 50)
})

test_that("59 refusals of 324 determinate answers gives 18.2%", {
  st <- c(rep("2", 59), rep("1", 265), rep("4", 6), rep("3", 300))
  ins <- c(rep("Medicaid", 330), rep("BCBS", 300))
  r <- mysterycall_medicaid_refusal_rate(st, ins)
  expect_identical(r$numerator, 59L)
  expect_identical(r$denominator, 324L)
  expect_equal(round(r$pct, 1), 18.2)
})

test_that("NA and undetermined are excluded from the determinate denominator", {
  r <- mysterycall_medicaid_refusal_rate(c("2", NA, "4", "", "1"), rep("Medicaid", 5))
  expect_identical(r$numerator, 1L)
  expect_identical(r$denominator, 2L)
  expect_equal(r$pct, 50)
})

test_that("no determinate answers gives pct NA, not 0 or NaN", {
  r <- mysterycall_medicaid_refusal_rate(c("4", NA), c("Medicaid", "Medicaid"))
  expect_identical(r$denominator, 0L)
  expect_identical(r$numerator, 0L)
  expect_identical(r$pct, NA_real_)
  r0 <- mysterycall_medicaid_refusal_rate(character(0), character(0))
  expect_identical(r0$pct, NA_real_)
})

test_that("all refusals gives 100, no refusals gives 0", {
  expect_equal(mysterycall_medicaid_refusal_rate(rep("2", 3), rep("Medicaid", 3))$pct, 100)
  expect_equal(mysterycall_medicaid_refusal_rate(rep("1", 3), rep("Medicaid", 3))$pct, 0)
})

test_that("commercial and 'not a Medicaid call' rows never enter either denominator", {
  st <- c("2", "1", "3", "1", "2")
  ins <- c("Medicaid", "Medicaid", "Medicaid", "BCBS", "BCBS")
  r <- mysterycall_medicaid_refusal_rate(st, ins, reached = rep(TRUE, 5))
  expect_identical(r$numerator, 1L)
  expect_identical(r$denominator, 2L)
  expect_identical(r$reached_denominator, 2L)
})

test_that("reached denominator counts reached Medicaid calls including NA status", {
  r <- mysterycall_medicaid_refusal_rate(c("2", "1", NA, "4"), rep("Medicaid", 4),
                                         reached = c(TRUE, TRUE, TRUE, FALSE))
  expect_identical(r$denominator, 2L)
  expect_identical(r$reached_denominator, 3L)
  expect_equal(r$reached_pct, 100 / 3)
})

test_that("reached denominator is never smaller than the refusal count", {
  set.seed(8)
  st <- sample(c("1", "2", "3", "4", NA), 400, replace = TRUE)
  ins <- sample(c("Medicaid", "BCBS"), 400, replace = TRUE)
  reached <- st %in% c("1", "2", "3") | runif(400) < 0.5
  r <- mysterycall_medicaid_refusal_rate(st, ins, reached = reached)
  expect_gte(r$reached_denominator, r$numerator)
  expect_identical(r$reached_denominator,
                   sum(ins == "Medicaid" & !st %in% "3" & reached))
  expect_identical(r$numerator, sum(ins == "Medicaid" & st %in% "2"))
  expect_identical(r$denominator, sum(ins == "Medicaid" & st %in% c("1", "2")))
})

test_that("a refusal outside reached is an error", {
  expect_error(mysterycall_medicaid_refusal_rate(c("2", "1"), rep("Medicaid", 2),
                                                 reached = c(FALSE, TRUE)),
               "outside `reached`")
})

test_that("an acceptance outside reached is tolerated", {
  r <- mysterycall_medicaid_refusal_rate(c("2", "1"), rep("Medicaid", 2), reached = c(TRUE, FALSE))
  expect_identical(r$reached_denominator, 1L)
  expect_equal(r$reached_pct, 100)
})

test_that("reached must be logical, complete and the right length", {
  st <- c("2", "1"); ins <- rep("Medicaid", 2)
  expect_error(mysterycall_medicaid_refusal_rate(st, ins, reached = c(TRUE, NA)))
  expect_error(mysterycall_medicaid_refusal_rate(st, ins, reached = c(1, 1)))
  expect_error(mysterycall_medicaid_refusal_rate(st, ins, reached = TRUE))
  expect_error(mysterycall_medicaid_refusal_rate(st, ins, reached = c("TRUE", "TRUE")))
})

test_that("reached all FALSE with no refusals gives reached_pct NA", {
  r <- mysterycall_medicaid_refusal_rate(c("1", "4"), rep("Medicaid", 2), reached = c(FALSE, FALSE))
  expect_identical(r$reached_denominator, 0L)
  expect_identical(r$reached_pct, NA_real_)
})

test_that("unknown codes and length mismatch propagate as errors", {
  expect_error(mysterycall_medicaid_refusal_rate(c("2", "8"), rep("Medicaid", 2)), "'8'")
  expect_error(mysterycall_medicaid_refusal_rate(c("2", "1"), "Medicaid"), "same length")
})

test_that("factor and numeric inputs give the same rate", {
  a <- mysterycall_medicaid_refusal_rate(c("2", "1", "1"), rep("Medicaid", 3))
  b <- mysterycall_medicaid_refusal_rate(factor(c(2, 1, 1)), factor(rep("Medicaid", 3)))
  c2 <- mysterycall_medicaid_refusal_rate(c(2, 1, 1), rep("Medicaid", 3))
  expect_identical(a, b); expect_identical(a, c2)
})

test_that("custom label and codebook", {
  cb <- mysterycall_medicaid_codes(accepted = "A", refused = "R",
                                   not_medicaid_call = "C", undetermined = "U")
  r <- mysterycall_medicaid_refusal_rate(c("R", "A", "C", "U"), rep("MCD", 4),
                                         reached = rep(TRUE, 4), medicaid_label = "MCD", codes = cb)
  expect_identical(r$numerator, 1L)
  expect_identical(r$denominator, 2L)
  expect_identical(r$reached_denominator, 3L)
})

test_that("row order does not change the rate", {
  set.seed(9)
  st <- sample(c("1", "2", "3", "4", NA), 120, replace = TRUE)
  ins <- sample(c("Medicaid", "BCBS"), 120, replace = TRUE)
  reached <- rep(TRUE, 120); i <- sample(120)
  expect_identical(mysterycall_medicaid_refusal_rate(st, ins, reached),
                   mysterycall_medicaid_refusal_rate(st[i], ins[i], reached[i]))
})

test_that("duplicated rows double numerator and denominator, leaving pct unchanged", {
  st <- c("2", "1", "1", "4"); ins <- rep("Medicaid", 4)
  a <- mysterycall_medicaid_refusal_rate(st, ins)
  b <- mysterycall_medicaid_refusal_rate(rep(st, 2), rep(ins, 2))
  expect_identical(b$numerator, 2L * a$numerator)
  expect_identical(b$denominator, 2L * a$denominator)
  expect_equal(b$pct, a$pct)
})
