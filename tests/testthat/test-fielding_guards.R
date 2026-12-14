# Guards ported from a matched mystery-caller study in which (1) the randomised call order was
# never followed and nobody noticed until analysis, (2) pair eligibility decided after call
# exclusions admitted 181 pairs instead of the planned 156, (3) duplicate and uncoded records
# had to be resolved without the caller, and (4) some random draws depended on run order.

# ---- protocol deviations
calls <- data.frame(
  npi = rep(c("A", "B", "C", "D"), each = 2),
  insurance = rep(c("Medicaid", "Commercial"), 4),
  called = c("2026-08-24 09:10", "2026-08-26 10:00",    # A: Medicaid first, 2 days apart
             "2026-08-24 12:30", "2026-08-24 16:00",    # B: same day; first call in the lunch hour
             "2026-08-26", "2026-08-24",                # C: Commercial first, no clock times
             "2026-08-24 07:15", "2026-08-25 17:30"),   # D: 1 day apart, both outside the window
  assigned_first = rep(c("Commercial", "Medicaid", "Commercial", "Medicaid"), each = 2),
  caller = c("TG", "TG", "TG", NA, "", NA, "TG", "TG"),
  group = rep(c("PE", "Non-PE"), each = 4), stringsAsFactors = FALSE)
run <- function(d = calls, ...) mysterycall_protocol_deviations(d, "npi", "insurance", "called",
  assigned_first_col = "assigned_first", caller_col = "caller", group_col = "group", excluded_hours = 12L, ...)

test_that("each deviation is flagged on the right calls and nothing is dropped", {
  o <- run()
  expect_identical(nrow(o), nrow(calls))
  expect_identical(o$interval_days, c(2L, 2L, 0L, 0L, 2L, 2L, 1L, 1L))
  expect_identical(o$order_actual_first, c("Medicaid", "Medicaid", NA, NA, "Commercial", "Commercial", "Medicaid", "Medicaid"))
  expect_identical(o$dev_order_reversed, c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE))
  expect_identical(o$dev_same_day, c(FALSE, FALSE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE))
  expect_identical(o$dev_under_min_gap, c(FALSE, FALSE, TRUE, TRUE, FALSE, FALSE, TRUE, TRUE))
  expect_identical(o$dev_call_time_missing, c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, FALSE))
  expect_identical(o$dev_outside_window, c(FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE))
  expect_identical(o$dev_caller_missing, c(FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, FALSE, FALSE))
  expect_identical(o$called_second, c(FALSE, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, TRUE))
  expect_false(anyNA(o[grep("^dev_", names(o))]))
})

test_that("the ledger counts calls and units, by arm and by group", {
  led <- attr(run(), "ledger")
  r <- function(v) led[led$deviation == v, ]
  expect_identical(r("dev_order_reversed")$calls, 2L); expect_identical(r("dev_order_reversed")$units, 1L)
  expect_identical(r("dev_under_min_gap")$units, 2L)
  expect_identical(r("dev_caller_missing")$calls_Non.PE, 2L); expect_identical(r("dev_caller_missing")$calls_PE, 1L)
  expect_identical(r("dev_outside_window")$calls_Medicaid, 2L)
  expect_true(all(c("calls_Medicaid", "calls_Commercial", "calls_PE", "calls_Non.PE") %in% names(led)))
})

test_that("a design in which one arm is always called first shows up as reversals", {
  # every unit Medicaid first; half were assigned Commercial first
  d <- data.frame(npi = rep(1:20, each = 2), insurance = rep(c("Medicaid", "Commercial"), 20),
                  called = rep(c("2026-08-24", "2026-08-26"), 20),
                  assigned_first = rep(rep(c("Medicaid", "Commercial"), each = 2), 10))
  led <- attr(mysterycall_protocol_deviations(d, "npi", "insurance", "called", assigned_first_col = "assigned_first"), "ledger")
  expect_identical(led$units[led$deviation == "dev_order_reversed"], 10L)
})

test_that("hostile input is refused; optional columns are optional", {
  three <- calls; three$insurance[1] <- "Self-pay"
  expect_error(run(three), "exactly two arms")
  dup <- rbind(calls, calls[1, ])
  expect_error(run(dup), "more than one call in the same arm")
  bad <- calls; bad$assigned_first[1:2] <- "Medicare"
  expect_error(run(bad), "not arms")
  o <- mysterycall_protocol_deviations(calls, "npi", "insurance", "called")
  expect_false(any(c("dev_order_reversed", "dev_caller_missing") %in% names(o)))
  one <- calls[-2, ]                                             # unit A has a single call
  expect_true(all(is.na(run(one)$interval_days[one$npi == "A"])))
})

# ---- eligible pairs
pairs <- data.frame(pair = rep(c("p1", "p2", "p3"), each = 4),
                    eligible = c(rep(TRUE, 4), TRUE, TRUE, FALSE, FALSE, rep(TRUE, 4)))

test_that("a pair is eligible only if every row is, and the count can be pinned to the plan", {
  k <- mysterycall_eligible_pairs(pairs, "pair", "eligible", rows_per_pair = 4)
  expect_identical(as.character(k), c("p1", "p3"))
  expect_identical(attr(k, "n_pairs"), 3L); expect_identical(attr(k, "n_eligible"), 2L)
  expect_silent(mysterycall_eligible_pairs(pairs, "pair", "eligible", rows_per_pair = 4, expected_pairs = 2))
  expect_error(mysterycall_eligible_pairs(pairs, "pair", "eligible", rows_per_pair = 4, expected_pairs = 3), "declares 3")
  txt <- transform(pairs, eligible = as.character(eligible))
  expect_identical(as.character(mysterycall_eligible_pairs(txt, "pair", "eligible", rows_per_pair = 4)), c("p1", "p3"))
})

test_that("saboteur: deciding eligibility after rows were removed is refused", {
  after <- pairs[!(pairs$pair == "p2" & !pairs$eligible), ]   # the ineligible member's calls were excluded
  expect_true(all(after$eligible))                              # ...so p2 now LOOKS eligible
  expect_error(mysterycall_eligible_pairs(after, "pair", "eligible", rows_per_pair = 4), "BEFORE")
  expect_error(mysterycall_eligible_pairs(pairs, "pair", "eligible"), "rows_per_pair")
  na <- pairs; na$eligible[1] <- NA
  expect_error(mysterycall_eligible_pairs(na, "pair", "eligible", rows_per_pair = 4), "TRUE or FALSE")
})

# ---- adjudication
rec <- data.frame(record = 1:6, slot = c(1, 2, 2, 3, 4, 5), exclusions = c(0, 3, 3, NA, 0, 0))
RET <- data.frame(record = 3, key = 2, reason = "double entry", decided_by = "PI", decided_on = "2026-12-13")
EXC <- data.frame(key = c(3, 5), reason = c("no exclusion code", "contradictory fields"), decided_by = "PI", decided_on = "2026-12-13")
adj <- function(...) mysterycall_apply_adjudication(rec, "record", "slot", ..., exclusion_col = "exclusions")

test_that("signed entries retire a record and exclude a call, keeping the original code", {
  o <- adj(retired = RET, excluded = EXC)
  expect_identical(o$record, c(1L, 2L, 4L, 5L, 6L))
  expect_identical(o$exclusions, c(0, 3, 99, 0, 99))
  expect_identical(o$exclusions_original, c(0, 3, NA, 0, 0))
  expect_identical(attr(o, "adjudication"), list(retired = 1L, excluded = 2L))
})

test_that("an unresolved duplicate, an unsigned entry and a mis-aimed entry are refused", {
  expect_error(adj(), "does not choose")
  expect_error(adj(retired = transform(RET, decided_by = "")), "unsigned")
  expect_error(adj(retired = transform(RET, reason = NA)), "unsigned")
  expect_error(adj(retired = transform(RET, key = 9)), "not in the data on that key")
  expect_error(adj(retired = RET, excluded = transform(EXC, decided_on = c("2026-12-13", NA))), "unsigned")
  expect_error(adj(retired = RET, excluded = transform(EXC, key = c(3, 77))), "not in the data")
  expect_error(mysterycall_apply_adjudication(rec, "record", "slot", RET, EXC, exclusion_col = "exclusions",
                                              adjudicated_code = 9), "stay included")
  expect_error(mysterycall_apply_adjudication(rec, "record", "slot", RET, EXC), "exclusion_col")
})

# ---- seeds
seed_dir <- function(files) { d <- tempfile("seeds_"); dir.create(file.path(d, "tests"), recursive = TRUE)
  for (n in names(files)) writeLines(files[[n]], file.path(d, n)); d }

test_that("unseeded draws are found; seeded ones, comments and strings are not", {
  d <- seed_dir(list(
    "never.R" = "x <- rnorm(10)",
    "late.R" = c("x <- runif(3)", "set.seed(1)"),
    "ok.R" = c("set.seed(1)", "x <- sample(10)"),
    "comment.R" = c("# rnorm() was used here once", "msg <- \"do not call rnorm(\""),
    "infn.R" = c("f <- function(n) {", "  rnorm(n)", "}", "set.seed(2)", "f(3)"),
    "tests/test-a.R" = c("set.seed(9)", "test_that('seeded', {", "  set.seed(1); expect_length(rnorm(2), 2)", "})",
                         "test_that('unseeded', {", "  expect_length(rbinom(2, 1, .5), 2)", "})"),
    "boot.R" = c("set.seed(1)", "mysterycall_icc(", "  data = d,", "  outcome = \"y\")", "mysterycall_icc(d, seed = 4)")))
  r <- mysterycall_check_seeds(d)
  got <- function(f) r$problem[r$file == f]
  expect_match(got("never.R"), "never sets a seed"); expect_match(got("late.R"), "before the first seed")
  expect_identical(got("ok.R"), character(0)); expect_identical(got("comment.R"), character(0))
  expect_identical(got("infn.R"), character(0))
  expect_identical(r$line[r$file == "tests/test-a.R"], 5L)
  expect_match(got("boot.R"), "passes no seed"); expect_identical(r$line[r$file == "boot.R"], 2L)
  expect_identical(nrow(mysterycall_check_seeds(d, exclude = "never|late|test-a|boot")), 0L)
  expect_identical(names(mysterycall_check_seeds(d, files = "ok.R")), c("file", "line", "problem"))
})

test_that("flags already in the data are not counted again, and escaped quotes do not hide a string", {
  pre <- calls; pre$dev_legacy <- TRUE
  expect_false("dev_legacy" %in% attr(run(pre), "ledger")$deviation)
  d <- seed_dir(list("esc.R" = "expect_false(grepl(\"y <- \\\"rnorm(\\\" here\", z))"))
  expect_identical(nrow(mysterycall_check_seeds(d)), 0L)
})
