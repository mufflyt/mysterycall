# Freezing the Statistical Analysis Plan

## The problem

A prespecified analysis is only prespecified if the code that fits it is
checked against the plan. Otherwise the plan is a document and the model
is whatever the script says. One real failure: a power analysis reported
a two-degree-of-freedom joint test of “any ownership effect” as though
it were the one-degree-of-freedom interaction the plan named. Nothing in
the code said otherwise, because nothing in the code referred to the
plan at all.

## The lock file

The plan lives in a small plain-text file, one `key = value` per line.
For an analysis called `primary`, the gate reads `primary_formula`
(required), `primary_family` (optional) and returns `primary_estimand`.

``` r

lock <- tempfile(fileext = ".lock")
writeLines(c(
  "# Frozen analysis plan, 2026-01-15",
  "primary_formula  = days ~ arm * insurance + (1 | pair)",
  "primary_family   = nbinom2",
  "primary_subset   = offered == 1",
  "primary_estimand = arm:insurance",
  "primary_scale    = incidence rate ratio"
), lock)
sap <- mysterycall_read_sap(lock)
str(sap)
#> List of 5
#>  $ primary_formula : chr "days ~ arm * insurance + (1 | pair)"
#>  $ primary_family  : chr "nbinom2"
#>  $ primary_subset  : chr "offered == 1"
#>  $ primary_estimand: chr "arm:insurance"
#>  $ primary_scale   : chr "incidence rate ratio"
```

Only the first `=` splits a line, so `primary_subset` keeps its `==`.

## The gate

Call
[`mysterycall_gate_sap()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md)
immediately before fitting. When the formula matches, it returns the
planned estimand invisibly, so the term to report is read from the plan
instead of being typed again:

``` r

term <- mysterycall_gate_sap(days ~ arm * insurance + (1 | pair),
                             key = "primary", family = "nbinom2", sap = sap)
term
#> [1] "arm:insurance"
```

When the code fits a different model, the analysis stops:

``` r

res <- tryCatch(
  mysterycall_gate_sap(days ~ arm * insurance + age + (1 | pair),
                       key = "primary", sap = sap),
  error = function(e) conditionMessage(e)
)
cat(res)
#> GATE FAILED (sap): the model does not match the frozen analysis plan.
#>     plan: days ~ arm * insurance + (1 | pair)
#>     code: days ~ arm * insurance + age + (1 | pair)
#>   If the plan should change, amend it, record why, and regenerate its hash. Do not edit the plan to match an exploratory model.
#>   Fix the data or the code; do not relax the gate.
```

A family mismatch fails the same way:

``` r

try(mysterycall_gate_sap(days ~ arm * insurance + (1 | pair),
                         key = "primary", family = "poisson", sap = sap))
#> Error : GATE FAILED (sap): primary family: plan says nbinom2, code uses poisson
#>   Fix the data or the code; do not relax the gate.
```

## Freezing with a hash

To make an amendment a deliberate act, record the file’s SHA-256 in the
file.
[`mysterycall_sap_hash()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md)
hashes every line except the hash line itself, and
[`mysterycall_read_sap()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md)
checks it on every read. This needs the **digest** package.

``` r

if (requireNamespace("digest", quietly = TRUE)) {
  cat(sprintf("# sha256 = %s", mysterycall_sap_hash(lock)),
      file = lock, sep = "\n", append = TRUE)
  invisible(mysterycall_read_sap(lock))   # verifies quietly

  # A later, unrecorded edit to the plan:
  cat("primary_formula_note = changed after unblinding\n", file = lock,
      append = TRUE)
  try(mysterycall_read_sap(lock))
}
#> Error : GATE FAILED (sap): the plan at /tmp/RtmpOkBrIP/file3919f47d2d7df.lock was edited after it was frozen (recorded sha256 f27c2708554d6909c347c6cd5e052bddc7f38f31d201cec5fa1e430ce841698f, actual 8c8c2f2e6209b271e54e76d207301ce1d84d9be54f3ddd073f4a7ee8fcef9a7b). Record the amendment and regenerate the hash with mysterycall_sap_hash().
#>   Fix the data or the code; do not relax the gate.
```

## Reading the output

A failed gate is an ordinary R error whose message starts
`GATE FAILED (sap)` and shows the plan and code side by side. A script,
a `targets` pipeline, or CI stops there. The fix is either to correct
the code or to amend the plan, record why, and regenerate the hash:
never to edit the plan to match an exploratory model.

## Pitfalls

- **Formulas are compared as text.** Whitespace is collapsed, so
  reformatting is safe, but `b + a` does not match `a + b`. That is
  deliberate: the gate checks that the code says what the plan says.
- **Duplicate keys are an error**, because which one the analysis used
  would be ambiguous.
- **The hash is only as good as its review.** Anyone can regenerate it;
  what it guarantees is that an amendment shows up in version control as
  a change to the hash line.
