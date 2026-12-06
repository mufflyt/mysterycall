planned <- expand.grid(npi = 1:3, scenario = c("A", "B"), stringsAsFactors = FALSE)
calls <- data.frame(
  npi      = c(1, 1, 1, 2, 2, 2, 9),
  scenario = c("A", "A", "B", NA, "B", "C", "A"),
  done     = c(TRUE, TRUE, TRUE, TRUE, FALSE, TRUE, TRUE))

test_that("every completed call is accounted for", {
  r <- mysterycall_call_grid_accounting(planned, calls, "npi", "scenario", "done")
  t <- r$totals
  expect_identical(t$n_planned, 6L)
  expect_identical(t$n_cells_completed, 2L)       # 1-A, 1-B
  expect_identical(t$n_cells_attempted_only, 1L)  # 2-B
  expect_identical(t$n_cells_never_called, 3L)    # 2-A, 3-A, 3-B
  expect_identical(t$n_completed_calls, 6L)
  expect_identical(t$n_repeat_calls, 1L)
  expect_identical(t$n_unlabelled, 1L)
  expect_identical(t$n_off_grid, 2L)              # 2-C and npi 9
  expect_true(t$closure_ok)
  expect_identical(c(t$n_sampled, t$n_reached, t$n_contributing), c(3L, 3L, 1L))
  expect_identical(r$cells$status[r$cells$npi == 2 & r$cells$scenario == "B"],
                   "attempted, not completed")
})

test_that("inputs are validated", {
  expect_error(mysterycall_call_grid_accounting(rbind(planned, planned[1, ]), calls,
                                                "npi", "scenario", "done"), "repeats")
  bad <- calls; bad$done[1] <- NA
  expect_error(mysterycall_call_grid_accounting(planned, bad, "npi", "scenario", "done"))
})
