# Accounting for Every Planned Cell and Every Completed Call

## The problem: 116 x 6 is not the number of calls

A reviewer read that 116 physicians were each to be called under 6
clinical scenarios and asked a fair question: 116 x 6 = 696, so why does
the analysis report a different number of completed calls? The honest
answer had four parts. Some cells were never called, some were called
twice, some calls were logged without a scenario, and a few were made
under a scenario the physician was not assigned. Without a
reconciliation, none of those could be stated exactly.

[`mysterycall_call_grid_accounting()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_call_grid_accounting.md)
produces that reconciliation and checks that it closes:

`cells completed + repeat calls + unlabelled calls + off-grid calls == completed calls`

## Simulated grid

``` r

set.seed(116)
scen <- paste0("S", 1:6)
planned <- expand.grid(npi = sprintf("P%03d", 1:116), scenario = scen,
                       stringsAsFactors = FALSE)
nrow(planned)
#> [1] 696

# One attempt per planned cell, 90% completed.
calls <- data.frame(planned, done = runif(nrow(planned)) < 0.90)
# 40 cells are never called at all.
calls <- calls[-sample(nrow(calls), 40), ]
# 25 repeat calls into cells already called.
rep_rows <- calls[sample(nrow(calls), 25), c("npi", "scenario")]
calls <- rbind(calls, data.frame(rep_rows, done = TRUE))
# 6 completed calls logged without a scenario.
calls <- rbind(calls, data.frame(npi = sample(planned$npi, 6), scenario = NA,
                                 done = TRUE))
# 4 completed calls under a scenario that is not on the grid.
calls <- rbind(calls, data.frame(npi = sample(planned$npi, 4), scenario = "S7",
                                 done = TRUE))
nrow(calls)
#> [1] 691
```

## The accounting

``` r

acc <- mysterycall_call_grid_accounting(planned, calls, "npi", "scenario", "done")
t(acc$totals)   # t() turns closure_ok TRUE into 1
#>                        [,1]
#> n_planned               696
#> n_cells_completed       591
#> n_cells_attempted_only   65
#> n_cells_never_called     40
#> n_completed_calls       622
#> n_repeat_calls           21
#> n_unlabelled              6
#> n_off_grid                4
#> closure_ok                1
#> n_sampled               116
#> n_reached               116
#> n_contributing          116
acc$totals$closure_ok
#> [1] TRUE
```

## How to read the output

`totals` is one row:

- `n_planned`: grid size, 696 here.
- `n_cells_completed`, `n_cells_attempted_only`, `n_cells_never_called`:
  these three sum to `n_planned`.
- `n_completed_calls`: every completed call, labelled or not.
- `n_repeat_calls`: completed calls beyond the first in a cell.
- `n_unlabelled`: completed calls with a missing or empty scenario.
- `n_off_grid`: completed, labelled, but not a planned cell.
- `closure_ok`: `TRUE` when the four parts sum to `n_completed_calls`.
- `n_sampled`, `n_reached`, `n_contributing`: physicians on the grid,
  with any completed call, and with a completed call in a planned cell.

``` r

with(acc$totals, n_cells_completed + n_repeat_calls + n_unlabelled + n_off_grid)
#> [1] 622
acc$totals$n_completed_calls
#> [1] 622
```

`cells` has one row per planned cell with its status, for a
supplementary table or for finding which cells to call back:

``` r

table(acc$cells$status)
#> 
#> attempted, not completed                completed             never called 
#>                       65                      591                       40
head(acc$cells[acc$cells$status == "never called", ])
#>     npi scenario n_attempts n_completed       status
#> 4  P004       S1          0           0 never called
#> 34 P034       S1          0           0 never called
#> 39 P039       S1          0           0 never called
#> 54 P054       S1          0           0 never called
#> 58 P058       S1          0           0 never called
#> 80 P080       S1          0           0 never called
```

These numbers give the Methods sentence directly: of 696 planned cells,
so many were completed; the completed calls also include so many
repeats, so many unlabelled calls and so many off-grid calls.

## Pitfalls

- `planned` must list each cell once; a repeated cell is an error.
- `completed_col` must be logical with no `NA`. Decide what an
  unresolved call is before counting.
- An empty string scenario counts as unlabelled, the same as `NA`.
- Decide in the protocol whether repeats are averaged, take the first
  call or are dropped; this function counts them but does not choose for
  you.
