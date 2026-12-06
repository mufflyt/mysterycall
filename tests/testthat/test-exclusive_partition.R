d <- data.frame(refused  = c(TRUE, TRUE, FALSE, FALSE, NA),
                referral = c(TRUE, FALSE, TRUE, FALSE, TRUE))

test_that("a refusal that is also a referral is counted once, as a refusal", {
  r <- mysterycall_exclusive_partition(d, c(Refusal = "refused", Referral = "referral"))
  expect_identical(as.character(r$category),
                   c("Refusal", "Refusal", "Referral", "included", "Referral"))
  expect_identical(r$counts$n, c(2L, 2L, 1L))
  expect_identical(r$counts$n_flagged, c(2L, 3L, NA))
  expect_identical(r$counts$n_reassigned, c(0L, 1L, NA))
  expect_equal(sum(r$counts$n), nrow(d))
})

test_that("sidecar CSV and input checks", {
  f <- tempfile(fileext = ".csv")
  r <- mysterycall_exclusive_partition(d, c("refused", "referral"), sidecar = f)
  expect_equal(read.csv(f)$n, r$counts$n)
  bad <- d; bad$referral <- as.integer(bad$referral)
  expect_error(mysterycall_exclusive_partition(bad, c("refused", "referral")), "logical")
  expect_error(mysterycall_exclusive_partition(d, "refused", remainder = "refused"), "clashes")
})
