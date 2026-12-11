# Refuse a power-curve table that is not internally consistent

A power-curve table lists, per scenario, a number of matched pairs (or
sites), the physicians they imply, the calls those physicians receive,
and the simulated power. The counts are meant to multiply together, and
power is a probability. A row where they do not is a row where someone
edited one column (typically the pair count, to explore a new grid)
without regenerating the others, or where a simulation fit failed
silently and left `NA` or `NaN` behind. Either way the table would print
a power figure for a design nobody simulated.

## Usage

``` r
mysterycall_gate_power_curve(
  df,
  pairs_col = "pairs",
  physicians_col = "physicians",
  calls_col = "calls",
  power_col = "power",
  per_unit = 2,
  arms = 2,
  tol = 1e-08
)
```

## Arguments

- df:

  Data frame, one row per scenario.

- pairs_col, physicians_col, calls_col, power_col:

  Column names. Defaults `"pairs"`, `"physicians"`, `"calls"`,
  `"power"`.

- per_unit:

  Physicians per pair (or per sampling unit). Default `2` for a
  matched-pair design with one physician in each arm.

- arms:

  Calls per physician, usually one per insurance arm. Default `2`.

- tol:

  Absolute tolerance for the count identities. Default `1e-8`.

## Value

`df`, invisibly, when every row passes; otherwise an error naming the
failing rows.

## Details

The gate errors (`"GATE FAILED (power curve)"`) when any row has:

- power that is missing, not finite, or outside `[0, 1]`;

- a pair, physician or call count that is missing, not finite, or
  negative;

- physicians not equal to `per_unit` times pairs;

- calls not equal to `arms` times physicians.

It does not decide which denominator is scientifically right for a
scenario (all planned calls, or only those expected to reach a
scheduler); that is an estimand choice made by the caller. It only
checks that the denominator a row claims is the one its own columns
imply.

## Examples

``` r
curve <- data.frame(pairs = c(100, 150, 200),
                    physicians = c(200, 300, 400),
                    calls = c(400, 600, 800),
                    power = c(0.52, 0.71, 0.84))
mysterycall_gate_power_curve(curve)

curve$pairs[2] <- 175   # grid edited, derived columns not regenerated
try(mysterycall_gate_power_curve(curve))
#> Error : GATE FAILED (power curve): 1 row(s): physicians != 2 x pairs; row(s): 2
#>   Fix the data or the code; do not relax the gate.
```
