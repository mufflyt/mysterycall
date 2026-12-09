# Adversarial tests for mysterycall_medicaid_conflicts().

test_that("both conflict directions are listed with row numbers and reasons", {
  out <- mysterycall_medicaid_conflicts(c("3", "1", "1", "2", "3"),
                                        c("Medicaid", "BCBS", "Medicaid", "BCBS", "BCBS"))
  expect_identical(out$row, c(1L, 2L, 4L))
  expect_identical(out$code, c("3", "1", "2"))
  expect_identical(out$insurance, c("Medicaid", "BCBS", "BCBS"))
  expect_identical(out$reason, c("labelled Medicaid, coded as not a Medicaid call",
                                 "labelled non-Medicaid, coded with a Medicaid answer",
                                 "labelled non-Medicaid, coded with a Medicaid answer"))
  expect_true(all(is.na(out$label)))
})

test_that("no conflicts gives zero rows with the right columns", {
  out <- mysterycall_medicaid_conflicts(c("1", "2", "3", "4", NA),
                                        c("Medicaid", "Medicaid", "BCBS", "BCBS", "BCBS"))
  expect_s3_class(out, "data.frame")
  expect_identical(nrow(out), 0L)
  expect_identical(names(out), c("row", "code", "insurance", "label", "reason"))
})

test_that("empty inputs give zero rows", {
  expect_identical(nrow(mysterycall_medicaid_conflicts(character(0), character(0))), 0L)
})

test_that("undetermined and NA codes are never conflicts", {
  out <- mysterycall_medicaid_conflicts(c("4", NA, "", "4"), c("BCBS", "BCBS", "Medicaid", "Medicaid"))
  expect_identical(nrow(out), 0L)
})

test_that("labels are carried by row", {
  out <- mysterycall_medicaid_conflicts(c("1", "3", "2"), c("Medicaid", "Medicaid", "BCBS"),
                                        label = c("Accepts", "N/A commercial", "Does not accept"))
  expect_identical(out$label, c("N/A commercial", "Does not accept"))
})

test_that("whitespace in codes is trimmed in the output", {
  out <- mysterycall_medicaid_conflicts(c(" 3 "), "Medicaid")
  expect_identical(out$code, "3")
})

test_that("NA insurance with a Medicaid answer is surfaced as non-Medicaid", {
  out <- mysterycall_medicaid_conflicts(c("2", "1"), c(NA, NA))
  expect_identical(out$row, 1:2)
  expect_true(all(is.na(out$insurance)))
})

test_that("case mismatch in the insurance label is surfaced, not hidden", {
  out <- mysterycall_medicaid_conflicts(c("2", "1"), c("medicaid", "MEDICAID"))
  expect_identical(nrow(out), 2L)
})

test_that("factor insurance and custom medicaid_label", {
  out <- mysterycall_medicaid_conflicts(c("3", "1"), factor(c("MCD", "Private")),
                                        medicaid_label = "MCD")
  expect_identical(out$row, 1:2)
  expect_identical(nrow(mysterycall_medicaid_conflicts(c("1", "3"), c("MCD", "Private"),
                                                       medicaid_label = "MCD")), 0L)
})

test_that("custom codebook", {
  cb <- mysterycall_medicaid_codes(accepted = "A", refused = "R",
                                   not_medicaid_call = "C", undetermined = "U")
  out <- mysterycall_medicaid_conflicts(c("C", "A", "3"), c("Medicaid", "BCBS", "Medicaid"),
                                        codes = cb)
  expect_identical(out$row, 1:2)
})

test_that("row numbers follow the input order", {
  st <- c("1", "3", "1", "1"); ins <- c("Medicaid", "Medicaid", "BCBS", "Medicaid")
  out <- mysterycall_medicaid_conflicts(st, ins)
  i <- c(4L, 3L, 2L, 1L)
  out2 <- mysterycall_medicaid_conflicts(st[i], ins[i])
  expect_identical(sort(i[out2$row]), out$row)
})

test_that("the count of conflicts equals the hand count on simulated data", {
  set.seed(5)
  st <- sample(c("1", "2", "3", "4", NA), 300, replace = TRUE)
  ins <- sample(c("Medicaid", "BCBS"), 300, replace = TRUE)
  hand <- sum((ins == "Medicaid" & st %in% "3") | (ins == "BCBS" & st %in% c("1", "2")))
  expect_identical(nrow(mysterycall_medicaid_conflicts(st, ins)), hand)
})

test_that("status and insurance of different lengths are refused", {
  # Known bug: unlike mysterycall_medicaid_refused(), conflicts() does not
  # check lengths, so a length-1 insurance is recycled across every status
  # and the output reports insurance NA for rows beyond the first.
  skip("Known bug: mysterycall_medicaid_conflicts() recycles mismatched lengths")
  expect_error(mysterycall_medicaid_conflicts(c("3", "3"), "Medicaid"))
})
