# Gating a Power-Curve Table

## The problem

A power-curve table lists, for each scenario, the number of matched
pairs, the physicians they imply, the calls those physicians receive,
and the simulated power. The counts are meant to multiply together, and
power is a probability. Two ordinary accidents break that:

- someone edits the pair count to explore a new grid and does not
  regenerate the physician and call columns, so a power figure is
  printed for a design nobody simulated;
- a simulation’s model fits fail silently and leave `NA` or `NaN` in the
  power column, which a plot drops without comment.

## The function

[`mysterycall_gate_power_curve()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_gate_power_curve.md)
returns the table invisibly when every row is consistent, and stops
otherwise. Use it between the simulation and the figure.

``` r

curve <- data.frame(
  pairs      = c(100, 150, 200),
  physicians = c(200, 300, 400),
  calls      = c(400, 600, 800),
  power      = c(0.52, 0.71, 0.84)
)
ok <- mysterycall_gate_power_curve(curve)
identical(ok, curve)
#> [1] TRUE
```

## Reading a failure

Each check names the failing rows:

``` r

edited <- curve
edited$pairs[2] <- 175   # grid edited, derived columns not regenerated
try(mysterycall_gate_power_curve(edited))
#> Error : GATE FAILED (power curve): 1 row(s): physicians != 2 x pairs; row(s): 2
#>   Fix the data or the code; do not relax the gate.
```

``` r

failed <- curve
failed$power[3] <- NaN   # every fit in this scenario failed
try(mysterycall_gate_power_curve(failed))
#> Error : GATE FAILED (power curve): 1 row(s) have missing or non-finite power; row(s): 3. A silently failed fit looks like a missing value here, not an error.
#>   Fix the data or the code; do not relax the gate.
```

``` r

wrong <- curve
wrong$calls <- wrong$physicians   # one call per physician, two arms planned
try(mysterycall_gate_power_curve(wrong))
#> Error : GATE FAILED (power curve): 3 row(s): calls != 2 x physicians; row(s): 1, 2, 3
#>   Fix the data or the code; do not relax the gate.
```

The checks, in order: power is finite and in `[0, 1]`; pairs, physicians
and calls are finite and non-negative; physicians equal `per_unit` times
pairs; calls equal `arms` times physicians.

## Other designs

Column names and multipliers are arguments. A design with three
physicians per site and one call each:

``` r

sites <- data.frame(n_sites = c(40, 60), n_docs = c(120, 180),
                    n_calls = c(120, 180), pow = c(0.61, 0.78))
invisible(mysterycall_gate_power_curve(
  sites, pairs_col = "n_sites", physicians_col = "n_docs",
  calls_col = "n_calls", power_col = "pow", per_unit = 3, arms = 1
))
```

## Pitfalls

- **The gate does not choose the denominator.** Whether power should be
  computed over all planned calls or only over calls expected to reach a
  scheduler is an estimand decision. The gate only checks that whatever
  denominator a row claims is the one its own columns imply.
- **Do not relax the gate to get a run through.** A failure means the
  table and the simulation disagree; regenerate the table.
