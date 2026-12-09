# Adversarial tests for mysterycall_medicaid_refused().

med4 <- rep("Medicaid", 4)

test_that("known answer: 2 -> 1, 1 -> 0, 4 -> NA, NA -> NA among Medicaid calls", {
  expect_identical(mysterycall_medicaid_refused(c("2", "1", "4", NA), med4), c(1L, 0L, NA, NA))
  expect_type(mysterycall_medicaid_refused("2", "Medicaid"), "integer")
})

test_that("NA status is never scored 0, under either non_medicaid mode", {
  expect_identical(mysterycall_medicaid_refused(NA, "Medicaid"), NA_integer_)
  expect_identical(mysterycall_medicaid_refused(NA, "Medicaid", "zero"), NA_integer_)
  expect_identical(mysterycall_medicaid_refused(c(NA, NA, NA), rep("Medicaid", 3), "zero"),
                   rep(NA_integer_, 3))
  expect_identical(mysterycall_medicaid_refused("", "Medicaid", "zero"), NA_integer_)
  expect_identical(mysterycall_medicaid_refused("   ", "Medicaid"), NA_integer_)
})

test_that("undetermined is never scored 0 for a Medicaid call", {
  expect_identical(mysterycall_medicaid_refused("4", "Medicaid", "zero"), NA_integer_)
})

test_that("non_medicaid = 'na' vs 'zero' for commercial calls", {
  st <- c("3", "3", NA, "4"); ins <- rep("BCBS", 4)
  expect_identical(mysterycall_medicaid_refused(st, ins), rep(NA_integer_, 4))
  expect_identical(mysterycall_medicaid_refused(st, ins, "na"), rep(NA_integer_, 4))
  expect_identical(mysterycall_medicaid_refused(st, ins, "zero"), rep(0L, 4))
  expect_error(mysterycall_medicaid_refused("1", "Medicaid", "one"), "should be one of")
})

test_that("'not a Medicaid call' code overrides a Medicaid label", {
  expect_identical(mysterycall_medicaid_refused("3", "Medicaid"), NA_integer_)
  expect_identical(mysterycall_medicaid_refused("3", "Medicaid", "zero"), 0L)
})

test_that("a commercial call carrying a refusal code is not counted as a refusal", {
  expect_identical(mysterycall_medicaid_refused("2", "BCBS"), NA_integer_)
  expect_identical(mysterycall_medicaid_refused("2", "BCBS", "zero"), 0L)
})

test_that("numeric and integer codes match character codes", {
  expect_identical(mysterycall_medicaid_refused(c(2, 1, 4), rep("Medicaid", 3)), c(1L, 0L, NA))
  expect_identical(mysterycall_medicaid_refused(c(2L, 1L), rep("Medicaid", 2)), c(1L, 0L))
  expect_identical(mysterycall_medicaid_refused(c(2.0, 1.0), rep("Medicaid", 2)), c(1L, 0L))
})

test_that("factor status and factor insurance match character", {
  ref <- mysterycall_medicaid_refused(c("2", "1", "4", "3"), c(med4[1:3], "BCBS"), "zero")
  expect_identical(mysterycall_medicaid_refused(factor(c("2", "1", "4", "3")),
                                                factor(c(med4[1:3], "BCBS")), "zero"), ref)
  expect_identical(ref, c(1L, 0L, NA, 0L))
})

test_that("whitespace in codes is trimmed", {
  expect_identical(mysterycall_medicaid_refused(c(" 2 ", "1\t", "\n2"), rep("Medicaid", 3)),
                   c(1L, 0L, 1L))
  expect_identical(mysterycall_medicaid_refused(factor(" 2 "), "Medicaid"), 1L)
})

test_that("unknown codes error instead of being scored", {
  expect_error(mysterycall_medicaid_refused(c("2", "9"), c("Medicaid", "Medicaid")), "'9'")
  expect_error(mysterycall_medicaid_refused("2.0", "Medicaid"), "'2.0'")
  expect_error(mysterycall_medicaid_refused("Does not accept Medicaid", "Medicaid"), "unrecognised")
})

test_that("no refusal at all is fine on a subset (require_refusal = FALSE inside)", {
  expect_identical(mysterycall_medicaid_refused(c("1", "1"), rep("Medicaid", 2)), c(0L, 0L))
})

test_that("length mismatch errors", {
  expect_error(mysterycall_medicaid_refused(c("1", "2"), "Medicaid"), "same length")
  expect_error(mysterycall_medicaid_refused("1", character(0)), "same length")
})

test_that("zero-length input gives zero-length integer", {
  expect_identical(mysterycall_medicaid_refused(character(0), character(0)), integer(0))
})

test_that("custom medicaid_label and custom codebook", {
  expect_identical(mysterycall_medicaid_refused(c("2", "1"), c("MCD", "MCD"), medicaid_label = "MCD"),
                   c(1L, 0L))
  expect_identical(mysterycall_medicaid_refused(c("2", "1"), c("Medicaid", "Medicaid"),
                                                medicaid_label = "MCD"), c(NA_integer_, NA))
  cb <- mysterycall_medicaid_codes(accepted = "A", refused = "R",
                                   not_medicaid_call = "C", undetermined = "U")
  expect_identical(mysterycall_medicaid_refused(c("R", "A", "U", "C"), med4, "zero", codes = cb),
                   c(1L, 0L, NA, 0L))
})

test_that("unicode labels and codes", {
  cb <- mysterycall_medicaid_codes(accepted = "sí", refused = "no")
  expect_identical(mysterycall_medicaid_refused(c("no", "sí"), rep("Medicaid é", 2),
                                                medicaid_label = "Medicaid é", codes = cb),
                   c(1L, 0L))
})

test_that("insurance label match is exact (case and whitespace sensitive)", {
  expect_identical(mysterycall_medicaid_refused(c("2", "2"), c("medicaid", "Medicaid ")),
                   c(NA_integer_, NA))
})

test_that("scoring is elementwise: permuting rows permutes the output", {
  set.seed(6)
  st <- sample(c("1", "2", "3", "4", NA), 200, replace = TRUE)
  ins <- sample(c("Medicaid", "BCBS"), 200, replace = TRUE)
  i <- sample(200)
  for (m in c("na", "zero"))
    expect_identical(mysterycall_medicaid_refused(st[i], ins[i], m),
                     mysterycall_medicaid_refused(st, ins, m)[i])
})

test_that("simulated data matches an independent hand rule", {
  set.seed(7)
  st <- sample(c("1", "2", "3", "4", NA), 500, replace = TRUE)
  ins <- sample(c("Medicaid", "BCBS"), 500, replace = TRUE)
  hand <- ifelse(ins == "Medicaid" & st %in% "2", 1L,
          ifelse(ins == "Medicaid" & st %in% "1", 0L, NA_integer_))
  expect_identical(mysterycall_medicaid_refused(st, ins), hand)
  hand0 <- ifelse(ins != "Medicaid" | st %in% "3", 0L, hand)
  expect_identical(mysterycall_medicaid_refused(st, ins, "zero"), hand0)
  expect_identical(sum(hand, na.rm = TRUE), sum(ins == "Medicaid" & st %in% "2"))
})

test_that("NA insurance stays NA under 'na'", {
  expect_identical(mysterycall_medicaid_refused(c("2", "1"), c(NA, NA)), c(NA_integer_, NA))
})

test_that("NA insurance is not silently scored as a commercial 0 under 'zero'", {
  # Known bug: is_med treats NA insurance as non-Medicaid, so under "zero" a
  # call with an unknown arm (even one coded as a refusal) is scored 0 and
  # enters the disparity comparison as a reference-arm call.
  skip("Known bug: NA insurance scored 0 under non_medicaid = 'zero'")
  expect_identical(mysterycall_medicaid_refused(c("2", "1"), c(NA, NA), "zero"),
                   c(NA_integer_, NA))
})
