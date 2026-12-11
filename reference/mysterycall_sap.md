# Freeze a statistical analysis plan and refuse models it does not name

A prespecified analysis is only prespecified if the code that fits it is
checked against the plan. These three functions keep a plan in a small
plain-text lock file and stop the analysis when the formula about to be
fitted is not the one the plan names. The failure they prevent is real:
a power analysis reported a two-degree-of-freedom joint test of "any
ownership effect" as though it were the one-degree-of-freedom
interaction the plan named, and nothing in the code said otherwise.

## Usage

``` r
mysterycall_read_sap(path, verify = TRUE)

mysterycall_sap_hash(path)

mysterycall_gate_sap(formula, key, family = NULL, sap)
```

## Arguments

- path:

  Path to the lock file.

- verify:

  Logical; when `TRUE` (default) and the file contains a
  `# sha256 = <hash>` line, error if the body no longer matches it.
  Requires the digest package when a hash line is present.

- formula:

  The formula about to be fitted (a formula or a string).

- key:

  The analysis name in the plan, e.g. `"waittime_primary"`.

- family:

  Optional family name (string) the code uses; checked against
  `<key>_family` when the plan has one.

- sap:

  The plan: a list from `mysterycall_read_sap()`, or a path to a lock
  file.

## Value

- `mysterycall_read_sap()`: named list of character values.

- `mysterycall_sap_hash()`: a 64-character hex string.

- `mysterycall_gate_sap()`: invisibly, the plan's `<key>_estimand` (or
  `NULL` when absent), so the term to report is read from the plan
  rather than typed again. Errors with `"GATE FAILED (sap)"` on a
  mismatch.

## Details

- `mysterycall_read_sap()` reads the lock file into a named list and,
  when the file records a hash, verifies it.

- `mysterycall_sap_hash()` computes the SHA-256 of the file body (every
  line except a `# sha256 = ...` line), to record in the file.

- `mysterycall_gate_sap()` compares a formula (and optionally a family)
  with the plan's entry and errors on any difference.

## Lock file format

One `key = value` per line. Lines starting with `#` and blank lines are
ignored; only the first `=` splits, so values may contain `=` (as in
`subset = medicaid == 1`). For an analysis called `<key>` the gate reads
`<key>_formula` (required), `<key>_family` (optional) and returns
`<key>_estimand`. To freeze the file, append the line
`# sha256 = <mysterycall_sap_hash(path)>`; any later edit then fails
`mysterycall_read_sap()` until the hash is regenerated, which makes an
amendment a deliberate act.

    waittime_primary_formula  = days ~ arm * insurance + (1 | pair)
    waittime_primary_family   = nbinom2
    waittime_primary_estimand = arm:insurance
    waittime_primary_scale    = incidence rate ratio

## Formula comparison

Formulas are compared as text after collapsing whitespace, so
reformatting is safe but reordering terms (`b + a` for `a + b`) fails.
That is deliberate: the gate checks that the code says what the plan
says, not that the two are algebraically equivalent.

## Examples

``` r
lock <- tempfile(fileext = ".lock")
writeLines(c(
  "# frozen 2026-01-15",
  "primary_formula  = days ~ arm + (1 | pair)",
  "primary_family   = nbinom2",
  "primary_estimand = arm"
), lock)
sap <- mysterycall_read_sap(lock)
mysterycall_gate_sap(days ~ arm + (1 | pair), "primary", "nbinom2", sap = sap)
try(mysterycall_gate_sap(days ~ arm + age + (1 | pair), "primary", sap = sap))
#> Error : GATE FAILED (sap): the model does not match the frozen analysis plan.
#>     plan: days ~ arm + (1 | pair)
#>     code: days ~ arm + age + (1 | pair)
#>   If the plan should change, amend it, record why, and regenerate its hash. Do not edit the plan to match an exploratory model.
#>   Fix the data or the code; do not relax the gate.
```
