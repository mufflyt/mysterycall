# A two-way rate table over ONE shared, named denominator. The data reproduce a refusal table
# from a mystery-caller manuscript in which Medicaid refusals were first printed as a rate and
# commercial refusals as "none", with no denominator.
d <- data.frame(
  insurance = rep(c("Medicaid", "Commercial"), each = 312),
  ownership = rep(rep(c("PE-backed", "Non-PE"), each = 156), 2),
  reached   = c(rep(TRUE, 148), rep(FALSE, 8), rep(TRUE, 128), rep(FALSE, 28),
                rep(TRUE, 154), rep(FALSE, 2), rep(TRUE, 132), rep(FALSE, 24)),
  refused   = c(rep(TRUE, 40), rep(FALSE, 116), rep(TRUE, 23), rep(FALSE, 133), rep(FALSE, 312)),
  stringsAsFactors = FALSE)
LAB <- "Calls that reached a live person"
cellv <- function(r, i, o, v) r[[v]][r$row == i & r$col == o]

test_that("every cell is counted over the same denominator and labelled", {
  r <- mysterycall_rate_table(d, "insurance", "ownership", "refused", "reached", denominator_label = LAB)
  expect_s3_class(r, "mysterycall_rate_table")
  expect_identical(nrow(r), 4L)
  expect_identical(cellv(r, "Medicaid", "PE-backed", "label"), "40/148 (27.0%)")
  expect_identical(cellv(r, "Medicaid", "Non-PE", "label"), "23/128 (18.0%)")
  expect_identical(cellv(r, "Commercial", "PE-backed", "label"), "0/154 (0.0%)")
  expect_identical(cellv(r, "Commercial", "Non-PE", "label"), "0/132 (0.0%)")
  expect_identical(sum(r$denominator), sum(d$reached))
  expect_identical(attr(r, "denominator_label"), LAB)
})

test_that("the denominator must be named", {
  expect_error(mysterycall_rate_table(d, "insurance", "ownership", "refused", "reached"), "denominator_label")
  expect_error(mysterycall_rate_table(d, "insurance", "ownership", "refused", "reached", denominator_label = "  "),
               "denominator_label")
  expect_error(mysterycall_rate_table(d, "insurance", "ownership", "refused", "reached", denominator_label = NA_character_),
               "denominator_label")
})

test_that("an event outside the denominator is refused", {
  bad <- d; bad$refused[149] <- TRUE          # a Medicaid call that reached nobody, counted as refused
  expect_error(mysterycall_rate_table(bad, "insurance", "ownership", "refused", "reached", denominator_label = LAB),
               "outside the denominator")
})

test_that("missing values inside the denominator and empty cells are refused", {
  na_ev <- d; na_ev$refused[1] <- NA
  expect_error(mysterycall_rate_table(na_ev, "insurance", "ownership", "refused", "reached", denominator_label = LAB),
               "NA inside the denominator")
  na_grp <- d; na_grp$ownership[1] <- NA
  expect_error(mysterycall_rate_table(na_grp, "insurance", "ownership", "refused", "reached", denominator_label = LAB),
               "NA inside the denominator")
  empty <- d; empty$reached[empty$insurance == "Commercial" & empty$ownership == "Non-PE"] <- FALSE
  expect_error(mysterycall_rate_table(empty, "insurance", "ownership", "refused", "reached", denominator_label = LAB),
               "empty denominator")
  # an NA group OUTSIDE the denominator is not this function's business
  out <- d; out$ownership[149] <- NA
  expect_no_error(mysterycall_rate_table(out, "insurance", "ownership", "refused", "reached", denominator_label = LAB))
})

test_that("printing states the denominator above the table", {
  r <- mysterycall_rate_table(d, "insurance", "ownership", "refused", "reached", denominator_label = LAB)
  out <- utils::capture.output(print(r))
  expect_match(out[1], "Denominator in every cell: Calls that reached a live person", fixed = TRUE)
  expect_true(any(grepl("40/148 (27.0%)", out, fixed = TRUE)) && any(grepl("0/132 (0.0%)", out, fixed = TRUE)))
})

test_that("it agrees with mysterycall_two_arm_rate() within one insurance type", {
  r <- mysterycall_rate_table(d, "insurance", "ownership", "refused", "reached", denominator_label = LAB)
  two <- mysterycall_two_arm_rate(d[d$insurance == "Medicaid", ], "ownership", "refused", "reached")
  for (o in two$arm) expect_identical(cellv(r, "Medicaid", o, "label"), two$label[two$arm == o])
})
