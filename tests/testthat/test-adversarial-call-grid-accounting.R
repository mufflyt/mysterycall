# Adversarial tests for mysterycall_call_grid_accounting().
# Rule: cells completed + repeat calls + unlabelled + off-grid == completed
# calls; every planned cell gets exactly one status.

acc <- mysterycall_call_grid_accounting

planned_small <- expand.grid(npi = 1:2, scenario = c("A", "B"), stringsAsFactors = FALSE)
calls_small <- data.frame(npi = c(1, 1, 1, 2, 2), scenario = c("A", "A", "B", NA, "B"),
                          done = c(TRUE, TRUE, TRUE, TRUE, FALSE))

test_that("small known answer from the documented example", {
  r <- acc(planned_small, calls_small, "npi", "scenario", "done")
  t <- r$totals
  expect_identical(t$n_planned, 4L)
  expect_identical(t$n_cells_completed, 2L)
  expect_identical(t$n_cells_attempted_only, 1L)
  expect_identical(t$n_cells_never_called, 1L)
  expect_identical(t$n_completed_calls, 4L)
  expect_identical(t$n_repeat_calls, 1L)
  expect_identical(t$n_unlabelled, 1L)
  expect_identical(t$n_off_grid, 0L)
  expect_true(t$closure_ok)
  expect_identical(t$n_sampled, 2L)
  expect_identical(t$n_reached, 2L)
  expect_identical(t$n_contributing, 1L)
  expect_identical(r$cells$status, c("completed", "never called", "completed",
                                     "attempted, not completed"))
  expect_identical(r$cells$n_attempts, c(2L, 0L, 1L, 1L))
  expect_identical(r$cells$n_completed, c(2L, 0L, 1L, 0L))
})

# 116 physicians x 6 scenarios = 696 planned cells.
build_116 <- function() {
  sc <- paste0("S", 1:6)
  planned <- expand.grid(npi = sprintf("P%03d", 1:116), scenario = sc,
                         stringsAsFactors = FALSE)
  # Base: physicians 1-100 complete every scenario once (600 completed cells).
  base <- expand.grid(npi = sprintf("P%03d", 1:100), scenario = sc, stringsAsFactors = FALSE)
  base$done <- TRUE
  # Physicians 101-110: one failed attempt in S1 only (10 attempted-only cells).
  fail <- data.frame(npi = sprintf("P%03d", 101:110), scenario = "S1", done = FALSE)
  # Physicians 111-116: never called (36 never-called cells), except 116 gets an
  # unlabelled completed call, so it is reached but contributes nothing.
  # Repeats: physicians 1-25 have a second completed call in S2 (25 repeats),
  # physician 1 a third in S2 (1 more repeat).
  rep_calls <- data.frame(npi = c(sprintf("P%03d", 1:25), "P001"), scenario = "S2", done = TRUE)
  # Unlabelled completed calls: 7 (NA and "" both count), plus 2 unlabelled failures.
  unl <- data.frame(npi = c("P001", "P002", "P003", "P050", "P116", "P051", "P052",
                            "P060", "P061"),
                    scenario = c(NA, "", NA, "", NA, NA, "", NA, ""),
                    done = c(rep(TRUE, 7), FALSE, FALSE))
  # Off-grid: completed, labelled, not a planned cell: scenario S7 (3 calls) and
  # an unsampled physician P999 in S1 (2 calls); plus 1 failed off-grid call.
  off <- data.frame(npi = c("P010", "P011", "P012", "P999", "P999", "P013"),
                    scenario = c("S7", "S7", "S7", "S1", "S1", "S7"),
                    done = c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE))
  calls <- rbind(base, fail, rep_calls, unl, off)
  list(planned = planned, calls = calls)
}

test_that("116 x 6 grid: every completed call is accounted for (hand count)", {
  g <- build_116()
  r <- acc(g$planned, g$calls, "npi", "scenario", "done")
  t <- r$totals
  # Hand count:
  #   completed calls = 600 base + 26 repeats + 7 unlabelled + 5 off-grid = 638
  expect_identical(nrow(g$calls), 600L + 10L + 26L + 9L + 6L)
  expect_identical(t$n_planned, 696L)
  expect_identical(t$n_completed_calls, 638L)
  expect_identical(t$n_cells_completed, 600L)
  expect_identical(t$n_repeat_calls, 26L)
  expect_identical(t$n_unlabelled, 7L)
  expect_identical(t$n_off_grid, 5L)
  expect_identical(600L + 26L + 7L + 5L, 638L)
  expect_true(t$closure_ok)
  expect_identical(t$n_cells_attempted_only, 10L)
  expect_identical(t$n_cells_never_called, 696L - 600L - 10L)
  expect_identical(t$n_cells_completed + t$n_cells_attempted_only + t$n_cells_never_called,
                   t$n_planned)
  expect_identical(t$n_sampled, 116L)
  # reached: physicians 1-100, plus P116 (unlabelled) and P999 (off-grid)
  expect_identical(t$n_reached, 102L)
  expect_identical(t$n_contributing, 100L)
  # cell-level checks
  c1 <- r$cells[r$cells$npi == "P001" & r$cells$scenario == "S2", ]
  expect_identical(c1$n_completed, 3L)
  expect_identical(r$cells$status[r$cells$npi == "P105" & r$cells$scenario == "S1"],
                   "attempted, not completed")
  expect_identical(r$cells$status[r$cells$npi == "P105" & r$cells$scenario == "S2"],
                   "never called")
  expect_identical(sum(r$cells$n_completed), 600L + 26L)
  expect_identical(nrow(r$cells), 696L)
})

test_that("116 x 6 grid: row permutation gives identical totals and cells", {
  g <- build_116()
  r <- acc(g$planned, g$calls, "npi", "scenario", "done")
  set.seed(3)
  r2 <- acc(g$planned, g$calls[sample(nrow(g$calls)), ], "npi", "scenario", "done")
  expect_identical(r2$totals, r$totals)
  expect_identical(r2$cells, r$cells)
})

test_that("independent base-R recomputation of the totals", {
  g <- build_116()
  r <- acc(g$planned, g$calls, "npi", "scenario", "done")
  cl <- g$calls
  lab <- !is.na(cl$scenario) & cl$scenario != ""
  pk <- paste(g$planned$npi, g$planned$scenario)
  ck <- paste(cl$npi, cl$scenario)
  in_grid <- lab & ck %in% pk
  per_cell <- table(ck[in_grid & cl$done])
  expect_identical(r$totals$n_cells_completed, length(per_cell))
  expect_identical(r$totals$n_repeat_calls, as.integer(sum(per_cell - 1L)))
  expect_identical(r$totals$n_off_grid, sum(cl$done & lab & !in_grid))
})

test_that("factor columns behave like character columns", {
  pf <- planned_small; pf$scenario <- factor(pf$scenario)
  cf <- calls_small; cf$scenario <- factor(cf$scenario)
  expect_identical(acc(pf, cf, "npi", "scenario", "done")$totals,
                   acc(planned_small, calls_small, "npi", "scenario", "done")$totals)
})

test_that("whitespace in a scenario label makes the call off grid, not silently matched", {
  cw <- data.frame(npi = 1, scenario = "A ", done = TRUE)
  t <- acc(planned_small, cw, "npi", "scenario", "done")$totals
  expect_identical(t$n_off_grid, 1L)
  expect_identical(t$n_cells_completed, 0L)
  expect_true(t$closure_ok)
})

test_that("no calls at all: every cell never called, closure trivially holds", {
  empty <- data.frame(npi = numeric(0), scenario = character(0), done = logical(0))
  t <- acc(planned_small, empty, "npi", "scenario", "done")$totals
  expect_identical(t$n_completed_calls, 0L)
  expect_identical(t$n_cells_never_called, 4L)
  expect_identical(t$n_reached, 0L)
  expect_true(t$closure_ok)
})

test_that("all calls failed: zero completed, attempted cells flagged", {
  cf <- data.frame(npi = c(1, 2), scenario = c("A", "B"), done = FALSE)
  r <- acc(planned_small, cf, "npi", "scenario", "done")
  expect_identical(r$totals$n_cells_attempted_only, 2L)
  expect_identical(r$totals$n_contributing, 0L)
  expect_identical(r$totals$n_reached, 0L)
})

test_that("single planned cell, single call", {
  p1 <- data.frame(npi = "X", scenario = "A")
  r <- acc(p1, data.frame(npi = "X", scenario = "A", done = TRUE), "npi", "scenario", "done")
  expect_identical(r$cells$status, "completed")
  expect_true(r$totals$closure_ok)
})

test_that("ids that differ only in type still match after pasting", {
  # integer 1 and character "1" form the same key
  r <- acc(planned_small, transform(calls_small, npi = as.character(npi)),
           "npi", "scenario", "done")
  expect_identical(r$totals$n_cells_completed, 2L)
})

test_that("input validation", {
  expect_error(acc(planned_small[0, ], calls_small, "npi", "scenario", "done"))
  expect_error(acc(planned_small, calls_small, "npi", "scenario", "missing"))
  expect_error(acc(planned_small, calls_small[, -2], "npi", "scenario", "done"))
  expect_error(acc(rbind(planned_small, planned_small[1, ]), calls_small,
                   "npi", "scenario", "done"), "repeats a cell")
  cna <- calls_small; cna$done[1] <- NA
  expect_error(acc(planned_small, cna, "npi", "scenario", "done"))
  c01 <- calls_small; c01$done <- as.integer(c01$done)
  expect_error(acc(planned_small, c01, "npi", "scenario", "done"))
})

test_that("unicode identifiers and scenarios", {
  p <- data.frame(npi = c("Jos\u00e9", "Fran\u00e7ois"), scenario = "Ni\u00f1o")
  cl <- data.frame(npi = c("Jos\u00e9", "Jos\u00e9"), scenario = "Ni\u00f1o", done = TRUE)
  t <- acc(p, cl, "npi", "scenario", "done")$totals
  expect_identical(t$n_repeat_calls, 1L)
  expect_identical(t$n_cells_never_called, 1L)
  expect_true(t$closure_ok)
})

test_that("deterministic: running twice gives identical output", {
  g <- build_116()
  expect_identical(acc(g$planned, g$calls, "npi", "scenario", "done"),
                   acc(g$planned, g$calls, "npi", "scenario", "done"))
})
