# Physicians Who Share a Practice: Clustering Sensitivity

## The reviewer’s question

Most mystery-caller studies sample physicians and fit a physician random
intercept. But two physicians in the same group practice may be booked
by the same front desk, so their calls are not independent. A reviewer
may ask: does your finding survive if you account for practices?

[`mysterycall_clustering_sensitivity()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clustering_sensitivity.md)
answers that by refitting your full and reduced models under four
random-effect structures and reporting the likelihood-ratio test of the
full model (for example, an insurance by scenario interaction) under
each.

## A simulated study

Sixty physicians in forty practices: twenty practices hold two
physicians, the rest one. Each physician is called four times (two
insurance arms, two scenarios), and the Medicaid penalty appears in one
scenario only.

``` r

set.seed(42)
n_phys <- 60
phys <- data.frame(npi = seq_len(n_phys),
                   practice = c(rep(1:20, each = 2), 21:40))
d <- phys[rep(seq_len(n_phys), each = 4), ]
d$insurance <- rep(c("BCBS", "Medicaid"), nrow(d) / 2)
d$scenario  <- rep(c("Incontinence", "Incontinence", "Prolapse", "Prolapse"), n_phys)
practice_effect  <- stats::rnorm(40, 0, 0.2)
physician_effect <- stats::rnorm(n_phys, 0, 0.4)
mu <- exp(3.3 + practice_effect[d$practice] + physician_effect[d$npi] +
          0.35 * (d$insurance == "Medicaid" & d$scenario == "Prolapse"))
d$bd <- stats::rnbinom(nrow(d), mu = mu, size = 4)
```

## Four structures

``` r

res <- mysterycall_clustering_sensitivity(
  d,
  full    = bd ~ insurance * scenario,
  reduced = bd ~ insurance + scenario,
  unit_col = "npi", cluster_col = "practice")
res
#>                  model   n n_units n_clusters        lrt_p aic_full
#> 1              primary 240      60         40 0.0007581016 2042.574
#> 2               nested 240      60         40 0.0006614776 2043.406
#> 3         cluster_only 240      60         40 0.0008654171 2053.961
#> 4 one_unit_per_cluster 160      40         40 0.0020129316 1354.175
```

- **`primary`**, `(1 | npi)`: the model in the paper.
- **`nested`**, `(1 | practice/npi)`: physicians within practices. This
  is the right check. It keeps the physician term and adds a practice
  term, so it can only absorb *more* dependence than the primary model.
- **`cluster_only`**, `(1 | practice)`: replaces the physician term with
  a practice term. It throws away physician identity, which usually
  carries most of the between-unit variance, and it fits worse. Compare
  `aic_full`.
- **`one_unit_per_cluster`**, `(1 | npi)` on a subset: all calls of one
  physician per practice (the physician with the most calls, ties broken
  by identifier), so no two physicians share a practice at all.

## Reading the result

If the interaction P is similar under `primary`, `nested` and
`one_unit_per_cluster`, sharing a practice is not driving the finding.

Do not treat `cluster_only` as the strictest test because its P value is
the largest. A model that discards the physician term is not stricter,
it is misspecified, and its larger AIC says so. It is reported so that
this mistake is visible rather than made.

Expect `one_unit_per_cluster` to have a larger P even when nothing is
wrong: it drops every second physician in shared practices, and less
data means less power. Report its N with it.

## How much sharing is there?

``` r

attr(res, "sharing")
#>        clusters shared_clusters calls_in_shared 
#>              40              20             160
```

`clusters` is the number of practices, `shared_clusters` the number
holding more than one physician, and `calls_in_shared` the calls in
those practices. If few practices are shared, the four structures will
agree almost by construction, and one sentence in the paper is enough.

## Scenario estimates under the nested model

The fitted full models are kept, so you can report the estimate that
matters under the nested structure, not only a P value.

``` r

nested <- attr(res, "models")$nested
emm <- emmeans::emmeans(nested, ~ insurance | scenario, type = "response")
emmeans::contrast(emm, "revpairwise", by = "scenario")
#> scenario = Incontinence:
#>  contrast        ratio     SE  df null z.ratio p.value
#>  Medicaid / BCBS 0.958 0.0972 Inf    1  -0.427  0.6691
#> 
#> scenario = Prolapse:
#>  contrast        ratio     SE  df null z.ratio p.value
#>  Medicaid / BCBS 1.573 0.1600 Inf    1   4.461 <0.0001
#> 
#> Tests are performed on the log scale
```

## A common slip

Restricting to “one physician per practice” with
`group_by(practice) |> slice(1)` on the call-level data keeps one *call*
per practice, not one physician. Every physician then has a single
observation, the physician random intercept cannot be separated from the
residual, and the result describes a different sample than the text
says. The helper selects physicians first and keeps all of their calls.

The function also refuses data in which one physician appears in more
than one practice, because nesting needs each physician inside a single
practice. Resolve those rows upstream (for example, assign each
physician the practice where most calls were placed) before running it.
