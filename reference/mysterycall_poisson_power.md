# Sample-size calculation for a Poisson mystery caller study

Computes the number of providers per insurance arm needed to detect a
specified Incidence Rate Ratio (IRR) in a mystery caller study with a
count outcome (e.g. business days until appointment).

## Usage

``` r
mysterycall_poisson_power(
  irr,
  lambda_ref,
  alpha = 0.05,
  power = 0.8,
  both_arms = TRUE,
  icc = 0,
  calls_per_cluster = 2L,
  theta = Inf,
  design = NULL
)
```

## Arguments

- irr:

  Numeric. The minimum detectable incidence rate ratio. Must be positive
  and not equal to 1.

- lambda_ref:

  Numeric. Expected mean wait time (days) for the reference insurance
  group (e.g. BCBS). Must be positive.

- alpha:

  Numeric. Two-sided type I error rate. Default `0.05`.

- power:

  Numeric. Desired statistical power (1 - beta). Default `0.80`.

- both_arms:

  Logical. When `TRUE`, each provider is called with **both** insurance
  types (paired design, `design = "within"`). Default `TRUE`.

- icc:

  Numeric in \[0, 1). For `design = "between"`, the intraclass
  correlation of providers within a cluster (e.g. same practice). For
  `design = "within"`, the within-physician correlation between the two
  insurance arms. Default `0`.

- calls_per_cluster:

  Integer. Average calls per cluster, used only when
  `design = "between"` and `icc > 0`. Default `2L`.

- theta:

  Numeric. Negative binomial dispersion (`size`). Default `Inf`
  (Poisson), which warns because wait times are usually overdispersed.

- design:

  `"between"` or `"within"`. Default `NULL` takes `"within"` when
  `both_arms = TRUE` and `"between"` otherwise; a value that contradicts
  `both_arms` is an error.

## Value

A named list with elements:

- `n_per_arm`:

  Providers needed per insurance arm.

- `n_total`:

  Total providers needed.

- `n_total_calls`:

  Total calls placed (= `n_per_arm * 2` or `n_total * 2` for paired
  design).

- `irr`, `lambda_ref`, `lambda_trt`:

  Input parameters plus derived treatment-arm mean.

- `alpha`, `power`:

  Input parameters.

- `design_effect`:

  Design effect applied (see Details).

- `theta`, `design`:

  Input dispersion and resolved design.

## Details

The per-arm variance of a log mean count is \\v_j = 1/\lambda_j +
1/\theta\\ for a negative binomial outcome with dispersion \\\theta\\
(Poisson when \\\theta = \infty\\). With \\\lambda_0\\ the reference arm
(e.g. BCBS) and \\\lambda_1 = \text{IRR} \times \lambda_0\\:

\$\$n = \frac{(z\_{\alpha/2} + z\_\beta)^2 (v_0 + v_1)\\\text{DE}}{(\log
\text{IRR})^2}\$\$

The design effect DE depends on `design`:

- `"between"`:

  Each provider is called under one insurance (unpaired) and providers
  cluster in groups of `calls_per_cluster` with intraclass correlation
  `icc`: \\\text{DE} = 1 + (m - 1)\\\rho\\, the cluster-randomised
  inflation.

- `"within"`:

  Each provider is called under both insurances (paired). `icc` is then
  the within-physician correlation \\\rho\\ between a provider's two log
  outcomes, and the paired contrast has variance \\v_0 + v_1 -
  2\rho\sqrt{v_0 v_1}\\ (for equal variances \\2\sigma^2(1 - \rho)\\),
  so \\\text{DE} = (v_0 + v_1 - 2\rho\sqrt{v_0 v_1}) / (v_0 + v_1) \le
  1\\: clustering reduces the variance of the contrast.

In the paired design `n_per_arm` is also the number of providers.

## See also

[`mysterycall_cochran_n()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_cochran_n.md),
[`mysterycall_poisson_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_poisson_model.md)

Other power analysis:
[`mysterycall_cochran_n()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_cochran_n.md),
[`mysterycall_equation_figure()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_equation_figure.md),
[`mysterycall_power_calc()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_power_calc.md)

## Examples

``` r
# Detect IRR = 1.40 (Medicaid 40% longer waits) vs BCBS mean of 14 days
mysterycall_poisson_power(irr = 1.40, lambda_ref = 14)
#> Warning: theta = Inf assumes Poisson variance; wait times are usually overdispersed, so supply a negative binomial theta.
#> Poisson power: IRR=1.40, lambda_ref=14.0, lambda_trt=19.6 | n_per_arm=9, n_total=9, calls=18
#> $n_per_arm
#> [1] 9
#> 
#> $n_total
#> [1] 9
#> 
#> $n_total_calls
#> [1] 18
#> 
#> $irr
#> [1] 1.4
#> 
#> $lambda_ref
#> [1] 14
#> 
#> $lambda_trt
#> [1] 19.6
#> 
#> $alpha
#> [1] 0.05
#> 
#> $power
#> [1] 0.8
#> 
#> $design_effect
#> [1] 1
#> 
#> $theta
#> [1] Inf
#> 
#> $design
#> [1] "within"
#> 

# Higher power
mysterycall_poisson_power(irr = 1.40, lambda_ref = 14, power = 0.90)
#> Warning: theta = Inf assumes Poisson variance; wait times are usually overdispersed, so supply a negative binomial theta.
#> Poisson power: IRR=1.40, lambda_ref=14.0, lambda_trt=19.6 | n_per_arm=12, n_total=12, calls=24
#> $n_per_arm
#> [1] 12
#> 
#> $n_total
#> [1] 12
#> 
#> $n_total_calls
#> [1] 24
#> 
#> $irr
#> [1] 1.4
#> 
#> $lambda_ref
#> [1] 14
#> 
#> $lambda_trt
#> [1] 19.6
#> 
#> $alpha
#> [1] 0.05
#> 
#> $power
#> [1] 0.9
#> 
#> $design_effect
#> [1] 1
#> 
#> $theta
#> [1] Inf
#> 
#> $design
#> [1] "within"
#> 

# Smaller effect (IRR = 1.20)
mysterycall_poisson_power(irr = 1.20, lambda_ref = 14)
#> Warning: theta = Inf assumes Poisson variance; wait times are usually overdispersed, so supply a negative binomial theta.
#> Poisson power: IRR=1.20, lambda_ref=14.0, lambda_trt=16.8 | n_per_arm=31, n_total=31, calls=62
#> $n_per_arm
#> [1] 31
#> 
#> $n_total
#> [1] 31
#> 
#> $n_total_calls
#> [1] 62
#> 
#> $irr
#> [1] 1.2
#> 
#> $lambda_ref
#> [1] 14
#> 
#> $lambda_trt
#> [1] 16.8
#> 
#> $alpha
#> [1] 0.05
#> 
#> $power
#> [1] 0.8
#> 
#> $design_effect
#> [1] 1
#> 
#> $theta
#> [1] Inf
#> 
#> $design
#> [1] "within"
#> 
```
