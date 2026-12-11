# Medicaid Refusal Rate on One or Two Denominators

## The problem: the same percentage, two denominators

A reviewer asked for the Medicaid refusal rate “among calls that reached
a person”, the denominator the commercial arm also has. The manuscript
reported it among calls with a yes or no answer. Both are legitimate;
printing one while describing the other is not. In the revision behind
this package the abstract and the results used different ones without
saying so.

[`mysterycall_medicaid_refusal_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refusal_rate.md)
always returns the numerator and the denominator with the percentage,
and computes both versions when asked.

## A runnable example

``` r

set.seed(11)
n <- 330
calls <- data.frame(insurance = "Medicaid",
                    reached = runif(n) < 0.95)
calls$status <- ifelse(calls$reached,
                       sample(c("1", "2", "4"), n, TRUE, prob = c(0.75, 0.18, 0.07)),
                       "4")

r <- mysterycall_medicaid_refusal_rate(calls$status, calls$insurance,
                                       reached = calls$reached)
str(r)
#> List of 5
#>  $ numerator          : int 62
#>  $ denominator        : int 298
#>  $ pct                : num 20.8
#>  $ reached_denominator: int 317
#>  $ reached_pct        : num 19.6
```

## How to read the output

- `numerator`: Medicaid calls coded 2 (refused).
- `denominator`: Medicaid calls coded 1 or 2.
- `pct`: `100 * numerator / denominator`.
- `reached_denominator`, `reached_pct`: present only when `reached` is
  given. The denominator is every Medicaid call that reached a person,
  including those where the answer was never determined, so
  `reached_pct` is usually the smaller of the two.

Print both with their counts:

``` r

with(r, sprintf("%d/%d (%.1f%%) of determinate answers; %d/%d (%.1f%%) of calls reaching a person",
                numerator, denominator, pct, numerator, reached_denominator, reached_pct))
#> [1] "62/298 (20.8%) of determinate answers; 62/317 (19.6%) of calls reaching a person"
```

`mysterycall_format_pct(n = , d = )` gives the same `"59/324 (18.2%)"`
form.

## Guards

A refusal requires reaching a person. A refusal outside `reached` means
the two fields disagree, and the function stops:

``` r

cat(tryCatch(
  mysterycall_medicaid_refusal_rate(c("2", "1"), c("Medicaid", "Medicaid"),
                                    reached = c(FALSE, TRUE)),
  error = function(e) conditionMessage(e)))
#> Some refusals fall outside `reached`; a refusal requires reaching a person.
```

Unknown codes are also an error, through
[`mysterycall_validate_medicaid_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_medicaid_status.md).

With no determinate answers, `pct` is `NA` rather than 0 or `NaN`:

``` r

mysterycall_medicaid_refusal_rate(c("4", NA), c("Medicaid", "Medicaid"))$pct
#> [1] NA
```

## Pitfalls

- Commercial calls never enter either denominator, and Medicaid-labelled
  calls coded 3 are excluded from the reached denominator too.
- `reached` must be logical with no `NA` and the same length as
  `status`.
- State in the Methods which denominator each printed rate uses. When a
  reviewer asks for the other one, it is already computed.
