# mysterycall

![mysterycall hex-sticker
logo](https://github.com/mufflyt/mysterycall/assets/44621942/3c4faeb4-7fe5-42e8-b2bf-7832588c6f57)

[![Project Status:
Active](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
[![Lifecycle:
stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)
[![R ≥
4.1](https://img.shields.io/badge/R-%E2%89%A54.1-276DC3?logo=r&logoColor=white)](https://cran.r-project.org/)
[![R-CMD-check](https://github.com/mufflyt/mysterycall/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/mufflyt/mysterycall/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/mufflyt/mysterycall/actions/workflows/pkgdown.yaml/badge.svg)](https://github.com/mufflyt/mysterycall/actions/workflows/pkgdown.yaml)
[![Codecov test
coverage](https://codecov.io/gh/mufflyt/mysterycall/branch/main/graph/badge.svg)](https://app.codecov.io/gh/mufflyt/mysterycall?branch=main)
[![License:
MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![ORCID](https://img.shields.io/badge/ORCID-0000--0002--2044--1693-A6CE39?logo=orcid&logoColor=white)](https://orcid.org/0000-0002-2044-1693)
[![GitHub last
commit](https://img.shields.io/github/last-commit/mufflyt/mysterycall)](https://github.com/mufflyt/mysterycall/commits/main)
[![GitHub
issues](https://img.shields.io/github/issues/mufflyt/mysterycall)](https://github.com/mufflyt/mysterycall/issues)
[![pkgdown
docs](https://img.shields.io/badge/docs-pkgdown-blue.svg)](https://mufflyt.github.io/mysterycall/)

## Statement of Need

Measuring patient access to healthcare requires assembling a provider
roster, placing calls under a standardized script, recording wait times
and refusal rates, and then modelling disparities by insurance type,
race, or geography. Each step involves bespoke data-engineering work
that research teams currently solve ad hoc: custom scripts to loop
around the NPI API’s 1,200-record cap, manual regular expressions to
parse name fields, silent
[`dplyr::left_join()`](https://dplyr.tidyverse.org/reference/mutate-joins.html)
calls that multiply rows when a lookup table has duplicates, and
hand-crafted Poisson models that lack overdispersion diagnostics.

**mysterycall** consolidates this work into a single, tested, documented
pipeline. It provides taxonomy-based NPI search that bypasses the record
cap, NANP phone validation with state-geography checks and an optional
live carrier line-status lookup that never rings the line, physician
name parsing with credential and surname disambiguation, safe join
wrappers that enforce coverage and uniqueness guarantees, Poisson
mixed-effects modelling with IRR reporting, and publication-ready table
export (drive-time isochrones and mapping are available through the
companion `mysterymaps` package). The target users are clinical
researchers and health-services researchers who conduct mystery-caller
or audit studies and need reproducible, auditable workflows rather than
one-off scripts.

## Installation

``` r

# install.packages("pak")
pak::pkg_install("mufflyt/mysterycall")
```

mysterycall hard-depends on two GitHub-only sibling packages, declared
in `Remotes:` so `pak` installs them automatically:

- **mufflyaccess** (`mufflyt/mufflyaccess`) — the ecosystem’s constants
  and SSOT normalization utilities; mysterycall delegates state
  normalization to its `standardize_state_name()`.
- **mysterynpi** (`mufflyt/mysterynpi`) — the name-parsing and
  NPI-validation SSOT. The physician-name parser delegates its
  ordering-critical decisions to `extract_suffix()`,
  `strip_parenthetical()` and `strip_name_noise()`. The NPI checksum is
  a vectorised *copy* of `npi_luhn_ok()` rather than a call to it,
  because the two need different `NA` contracts — `NA` must not
  propagate into a
  [`filter()`](https://dplyr.tidyverse.org/reference/filter.html) here —
  so
  [`mysterycall_luhn_check()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_luhn_check.md)
  carries a do-not-re-derive comment and the drift risk is managed
  rather than eliminated.

This mirrors how `mysterymaps` and `mysterymedicaid` already depend on
mysterycall itself.

The package loads quickly. Heavier modelling and Census packages are
optional and loaded only when first needed:

``` r

install.packages("lme4")                               # mixed-effects models
install.packages("censusapi")                          # Census block-group data
```

## Quick start

A typical mystery caller study builds a provider roster, then analyzes
the call outcomes:

``` r

library(mysterycall)
library(dplyr)

# ── 1. Build a provider roster ────────────────────────────────────────────────

# Search by taxonomy across all 50 states (bypasses the 1,200-record API cap)
all_states <- c(
  "AL","AK","AZ","AR","CA","CO","CT","DE","FL","GA","HI","ID","IL","IN",
  "IA","KS","KY","LA","ME","MD","MA","MI","MN","MS","MO","MT","NE","NV",
  "NH","NJ","NM","NY","NC","ND","OH","OK","OR","PA","RI","SC","SD","TN",
  "TX","UT","VT","VA","WA","WV","WI","WY"
)

gyn_onc <- mysterycall_search_taxonomy("Gynecologic Oncology", states = all_states)

# Validate NPI numbers before downstream lookups
gyn_onc_valid <- mysterycall_validate_npi(gyn_onc)

# Enrich with CMS Physician Compare demographics
gyn_onc_enriched <- mysterycall_get_clinician_data(gyn_onc_valid)

# ── 2. Analyze acceptance and wait-time disparities ───────────────────────────

# `calls` is your completed call log: one row per call to a provider in the
# roster above, with an `insurance` arm and recorded outcomes/wait times.

# Medicaid vs. private acceptance rate with Wilson CIs and a gap sentence
rates <- mysterycall_acceptance_rate_calc(calls, insurance_col = "insurance")
print(rates)

# Wait-time model: incidence rate ratios by insurance, clustered by practice
fit <- mysterycall_poisson_model(
  calls,
  outcome = "business_days_until_appointment",
  predictors = "insurance",
  random_intercept = "practice"
)
mysterycall_irr_plot(fit)
```

> **Geocoding, drive-time isochrones, and mapping now live in the
> companion [`mysterymaps`](https://github.com/mufflyt/mysterymaps)
> package** (`mysterymaps::mysterymaps_geocode()`,
> `mysterymaps::mysterymaps_isochrones_for_df()`,
> `mysterymaps::mysterymaps_map_base()`). `mysterycall` focuses on the
> mystery-caller study design, analysis, and manuscript outputs.

## Gallery

[TABLE]

**Participant flow** — validated before it is drawn; the arithmetic must
close or
[`mysterycall_flow_spec()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_spec.md)
refuses (`mysterycall_strobe_diagram`)

![STROBE participant flow diagram: 1,154 abstracts to 1,106 to 1,051,
with two exclusion boxes and a nested published/not-published
split](reference/figures/fig-strobe-flow-validated.png)

## Statistical reporting

STROBE says what to report about a study’s design. **SAMPL**
(Statistical Analyses and Methods in the Published Literature) says how
to report the numbers themselves. mysterycall follows it by default, so
a methods section can cite the guideline rather than restate it.

![Bar chart of checklist items per section for the SAMPL and CRiSP
reporting checklists shipped with
mysterycall](reference/figures/fig-reporting-checklists.png)

Every interval and p-value in the package goes through one of two
formatters, so the convention lives in one place instead of being
retyped at each call site:

``` r

mysterycall_format_ci(1.05, 1.57)      #> "1.05 to 1.57"
mysterycall_format_ci(-0.45, -0.12)    #> "-0.45 to -0.12"
mysterycall_format_p(0.0004, name = "p")  #> "p < 0.001"
```

SAMPL asks that interval endpoints be separated with “to” rather than a
dash. That reads as typographic fussiness until an endpoint goes
negative, where `-0.45--0.12` is genuinely ambiguous and
`-0.45 to -0.12` is not. Ratio measures hide the problem because they
cannot be negative; mixed-model betas and risk differences do not.

House styles differ, so the separator is an argument rather than a
constant, following the pattern of `gtsummary`’s JAMA and Lancet journal
themes:

``` r

options(mysterycall.ci_sep = " - ")   # one setting, whole document
```

Three fillable checklists ship for the supplementary file, and they do
not overlap:

| Checklist | Covers | Items |
|----|----|----|
| [`mysterycall_strobe_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_checklist.md) | Observational design, auto-checked against a fitted model | 16 |
| [`mysterycall_crisp_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_crisp_checklist.md) | Simulated-patient method: caller training, detection, ethics of deception | 20 |
| [`mysterycall_sampl_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sampl_checklist.md) | How the numbers themselves are reported | 27 |

See
[`vignette("reporting-conventions")`](https://mufflyt.github.io/mysterycall/articles/reporting-conventions.md)
for the full appendix, including the three places the package
deliberately departs from SAMPL and why.

## Working with a fitted model

A fitted model answers the usual R accessors, so it can be handled like
any other model object. Each delegates to the underlying `lme4` or
`glmmTMB` fit rather than recomputing anything:

``` r

fit <- mysterycall_poisson_model(
  calls, outcome = "business_days_until_appointment",
  predictors = "insurance", random_intercept = "practice"
)

coef(fit)      # fixed effects on the log scale; exp() gives the IRRs
confint(fit)   # Wald intervals, at the level the model was fitted with
nobs(fit)      # rows the engine fitted -- asserted equal to fit$n
summary(fit)   # cohort, dispersion, convergence and the IRR table
```

The denominator is guaranteed. Fitting engines apply their own
`na.action`, so a value that only becomes undefined inside the model
formula – [`log()`](https://rdrr.io/r/base/Log.html) of a non-positive
exposure, say – used to be dropped by the engine while the object still
reported the pre-fit cohort. Every fitter that reports an `n` now
reconciles it against the rows the engine actually used and refuses a
mismatch, so `fit$n` is the number to put in the manuscript and
`fit$n + fit$n_dropped` is the number you supplied.

See
[`vignette("model-objects")`](https://mufflyt.github.io/mysterycall/articles/model-objects.md)
for the full appendix.

## How mysterycall compares to alternatives

| Capability | mysterycall | `npi` package | `humaniformat` | Manual `dplyr` |
|----|----|----|----|----|
| NPI search — state-looping to bypass 1,200-record cap | ✅ | ❌ | ❌ | ❌ |
| NANP phone validation + state-geography check | ✅ | ❌ | ❌ | ❌ |
| Live carrier line-status check (no ring) + Twilio dialing layer | ✅ | ❌ | ❌ | ❌ |
| Physician name parsing with DO/Vietnamese disambiguation | ✅ | ❌ | Partial | ❌ |
| Safe joins with coverage enforcement | ✅ | ❌ | ❌ | ❌ |
| Drive-time isochrones + Census overlay (via companion `mysterymaps`) | ✅ | ❌ | ❌ | ❌ |
| Poisson GLMM with IRR reporting | ✅ | ❌ | ❌ | ❌ |
| Reported cohort reconciled against the fitted cohort | ✅ | ❌ | ❌ | ❌ |
| Disparities table with Wilson CIs | ✅ | ❌ | ❌ | ❌ |
| Green Journal–compliant figure export | ✅ | ❌ | ❌ | ❌ |

`npi` and `humaniformat` are excellent single-purpose packages.
`mysterycall` integrates them into a validated, end-to-end study
pipeline with audit trails, coverage guards, and publication-ready
output.

## Core functions

| Stage | Function | Description |
|----|----|----|
| **Find providers** | [`mysterycall_search_taxonomy()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_search_taxonomy.md) | NPI search by taxonomy; loops over states to bypass the 1,200-record cap |
|  | [`mysterycall_search_and_process_npi()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_search_and_process_npi.md) | NPI search by first/last name |
|  | [`mysterycall_validate_npi()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_npi.md) | Remove invalid NPI numbers before enrichment |
|  | [`mysterycall_get_clinician_data()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_clinician_data.md) | Pull demographics from CMS Physician Compare |
|  | [`mysterycall_genderize()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_genderize.md) | Estimate physician gender via the Genderize.io API |
| **Phone validation** | [`mysterycall_validate_phone()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_phone.md) | Offline NANP syntax check + area-code/practice-state geography match |
|  | [`mysterycall_live_phone_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_live_phone_status.md) | Live carrier status (connected/disconnected, mobile/landline) via RealPhoneValidation — does not ring the line |
|  | [`mysterycall_no_longer_in_service()`](https://mufflyt.github.io/mysterycall/reference/mystercall_no_longer_in_service.md) | Confirmatory Twilio dialing layer for a small sample (places a real call) |
| **Census** | [`mysterycall_get_census_data()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_census_data.md) | ACS block-group demographics by state FIPS |
| **Geospatial** | *(moved to [`mysterymaps`](https://github.com/mufflyt/mysterymaps))* | Geocoding, drive-time isochrones, isochrone/block-group overlap, and Leaflet/HRR maps |
| **Analysis** | [`mysterycall_hurdle_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_hurdle_wait.md) | Two-part model: whether an appointment was offered, then the wait among offers |
|  | [`mysterycall_lmm()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_lmm.md) | Mixed-effects wait-time model with practice/caller clustering |
| **Data integrity** | [`mysterycall_guard_contaminated_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_guard_contaminated_wait.md) | Refuse to analyse a wait column that has been fill-down contaminated |
|  | [`mysterycall_flag_exclusion_discrepancy()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_exclusion_discrepancy.md) | Find excluded calls that nonetheless carry a wait time |
|  | [`mysterycall_reconcile_inclusion()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_reconcile_inclusion.md) | Crosswalk REDCap exclusion codes against label strings |
|  | [`mysterycall_flag_repeat_physicians()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_repeat_physicians.md) | Detect duplicate-entry and repeat-call contamination |
| **Tables** | [`mysterycall_table_overall()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table_overall.md) | Table 1 summary (via `arsenal`) |
|  | [`mysterycall_table_percentages()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table_percentages.md) | Column-percentage tables |
| **Participant flow** | [`mysterycall_flow_spec()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_spec.md) | Validate that a STROBE/CONSORT flow closes; fails naming the step |
|  | [`mysterycall_strobe_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_diagram.md) | Draw a validated flow spec; ggplot2 only, no Graphviz |
| **Reporting** | [`mysterycall_format_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_ci.md) | Interval string with a settable separator (SAMPL: “to”, not a dash) |
|  | [`mysterycall_format_p()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_p.md) | Exact p-values, never “NS”; `name=` for prose |
|  | [`mysterycall_sampl_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sampl_checklist.md) | 27-item statistical-reporting checklist |
|  | [`mysterycall_crisp_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_crisp_checklist.md) | 20-item simulated-patient methodology checklist |
|  | [`mysterycall_strobe_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_checklist.md) | 16-item STROBE checklist, auto-checked against a model |

## Built-in datasets

| Dataset | Description |
|----|----|
| `taxonomy` | NUCC taxonomy codes (v23.1) for all OBGYN subspecialties |
| `acog_districts` | State → ACOG district + Census subregion crosswalk |
| `acgme` | All 318 ACGME-accredited OBGYN residency programs |
| `physicians` | Sample roster of 4,659 OBGYN subspecialists with coordinates |
| `fips` | State FIPS codes and abbreviations |
| `city_state_to_lat_long` | City/state → lat/lon lookup table |
| `acog_presidents` | Historical ACOG presidents data |
| `adi_zcta` | Area Deprivation Index by ZCTA (33,774 rows; mean 100, SD 20) |
| `svi_zcta` | CDC Social Vulnerability Index by ZCTA (33,774 rows) |
| `zcta_tract_xwalk` | ZCTA to census-tract crosswalk with land-area weights (168,048 rows) |
| `medicaid_expansion` | State ACA Medicaid-expansion status and adoption date (51 rows) |
| `medicaid_fee_index` | KFF state Medicaid-to-Medicare fee index (51 rows) |
| `kff_hhi` | KFF hospital-market concentration (HHI) by MSA (387 rows) |
| `healthgrades_ages` | Physician age/credential records scraped from Healthgrades (88,416 rows) |

``` r

# Example: find all OBGYN taxonomy codes
library(mysterycall)
library(dplyr)
library(stringr)

taxonomy |>
  filter(str_detect(Classification, fixed("GYN", ignore_case = TRUE))) |>
  select(Code, Specialization)
#> # A tibble: 11 × 2
#>    Code       Specialization
#>    <chr>      <chr>
#>  1 207V00000X Obstetrics & Gynecology
#>  2 207VF0040X Female Pelvic Medicine and Reconstructive Surgery
#>  3 207VX0201X Gynecologic Oncology
#>  4 207VM0101X Maternal & Fetal Medicine
#>  5 207VE0102X Reproductive Endocrinology
#>  ...
```

## Learn more

Full documentation, function reference, and worked vignettes:
**<https://mufflyt.github.io/mysterycall/>**

**Getting started** - [Searching the NPI Database by
Taxonomy](https://mufflyt.github.io/mysterycall/articles/my-vignette.html) -
[Search & Process
NPI](https://mufflyt.github.io/mysterycall/articles/search_and_process_npi.html) -
[Workflow
Orchestration](https://mufflyt.github.io/mysterycall/articles/workflow-orchestration.html)

**Data quality** - [Phone Validation, Name Parsing, and Safe
Joins](https://mufflyt.github.io/mysterycall/articles/data-quality.html) -
[Appendix: Validating Phone Numbers Without Ringing Them (live carrier
status)](https://mufflyt.github.io/mysterycall/articles/phone-live-status.html)

**Analysis and reporting** - [Statistical Analysis (Poisson GLMMs,
disparities, bootstrap
CIs)](https://mufflyt.github.io/mysterycall/articles/statistical-analysis.html) -
[Provider Classification (RUCA, practice setting, census
region)](https://mufflyt.github.io/mysterycall/articles/provider-classification.html) -
[Table
Generation](https://mufflyt.github.io/mysterycall/articles/table-generation.html) -
[Appendix: Statistical Reporting Conventions
(SAMPL)](https://mufflyt.github.io/mysterycall/articles/reporting-conventions.html) -
[Appendix: A Participant Flow That
Closes](https://mufflyt.github.io/mysterycall/articles/participant-flow.html) -
[Get Census
Data](https://mufflyt.github.io/mysterycall/articles/get_census_data.html)

## Citing mysterycall

``` r

citation("mysterycall")
```

> Muffly, T. (2026). *mysterycall: Mystery Caller Study Tools for
> Healthcare Access Research* (R package version 1.7.0).
> <https://github.com/mufflyt/mysterycall>

## Contributing

Contributions are welcome. New to the codebase? Start with
[ARCHITECTURE.md](https://mufflyt.github.io/mysterycall/ARCHITECTURE.md)
— a map of how the package is organized (the two-phase collection →
analysis pipeline, the subsystem families, and the project-specific
conventions). Then read
[CONTRIBUTING.md](https://mufflyt.github.io/mysterycall/CONTRIBUTING.md)
for the development workflow, coding style, and pull-request process.
Bug reports and feature requests are best filed as [GitHub
issues](https://github.com/mufflyt/mysterycall/issues).

## Code of conduct

Please note that this project is released with a [Contributor Code of
Conduct](https://mufflyt.github.io/mysterycall/CODE_OF_CONDUCT.md). By
participating you agree to abide by its terms.

## License

MIT © Tyler Muffly. See
[LICENSE.md](https://mufflyt.github.io/mysterycall/LICENSE.md) for the
full text.
