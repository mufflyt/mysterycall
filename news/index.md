# Changelog

## mysterycall 1.7.0

### Analysis guards (behaviour changes: these used to run silently)

Guards against analysis errors found in older mystery-caller study code.

- [`mysterycall_clean_data()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_data.md)
  and
  [`mysterycall_clean_data_keep_identifiers()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_data_keep_identifiers.md)
  now **stop** when an exclusion label contradicts the outcome: an
  exclusion reason on a call with a wait time, “Able to contact” with no
  wait time and no reason, or a Medicaid reason on a non-Medicaid
  `insurance_col` arm. New arguments
  `exclusion_col = "reason_for_exclusions"`, `contact_value` and
  `on_contradiction = c("error", "flag")`; `"flag"` warns and adds a
  `.exclusion_contradiction` column, and `exclusion_col = NULL` skips
  the check. The check runs only when both `exclusion_col` and
  `wait_col` are present.
- [`mysterycall_clean_data()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_data.md)
  `fill_cols` now fill (down, then up) **within each `id_col` physician
  only**, before deduplication. They used to fill down the whole sheet
  after deduplication, copying the previous physician’s academic
  affiliation or rurality into the next. Filling `insurance_col` or
  `id_col` is an error, and without an `id_col` nothing is filled
  (warning). Rows that used to inherit a neighbour’s value are now `NA`.
- [`mysterycall_clean_data()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_data.md)
  errors on a `recode_*` map that maps `NA`, `"NA"` or `""` to a
  category: a missing value is never turned into one.
- [`mysterycall_flag_exclusion_discrepancy()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_exclusion_discrepancy.md)
  checks all three contradictions above (the Medicaid one with the new
  `arm_col`), adds a `rule` column, and treats a blank reason as no
  reason.
- [`mysterycall_count_business_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_count_business_days.md)
  and
  [`mysterycall_business_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_business_days.md)
  warn on a weekend call date (the date is not moved), warn on a
  negative interval in the base-R fallback too (it was silently `NA`),
  error on a calendar name that is not registered with bizdays, and warn
  on a calendar with no holidays.
- [`mysterycall_kaplan_meier()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_kaplan_meier.md)
  errors on a negative wait (it was clamped to
  0.  and, for a wait beyond `max_days`, censors it there and says so
      (it was clamped silently and kept as an event).
- [`mysterycall_lmm()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_lmm.md),
  [`mysterycall_nb_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_model.md),
  [`mysterycall_poisson_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_poisson_model.md),
  [`mysterycall_hurdle_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_hurdle_wait.md),
  [`mysterycall_interaction_screen()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_interaction_screen.md)
  and
  [`mysterycall_plot_interaction()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_plot_interaction.md)
  error when the random-effect column is a name (`last`, `first_name`,
  `physician_name` and similar), the data hold an `npi` column, and the
  name does not map one-to-one onto NPIs.
  [`mysterycall_interaction_screen()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_interaction_screen.md)
  defaults to `random_effect = "last"`, so it is the most likely to be
  affected.
- [`mysterycall_safe_left_join()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_safe_left_join.md)
  and
  [`mysterycall_safe_inner_join()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_safe_inner_join.md)
  error on a `by` made only of name columns; new
  `allow_name_key = FALSE`.
- [`mysterycall_two_arm_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_two_arm_rate.md),
  [`mysterycall_disparities_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_disparities_table.md)
  and
  [`mysterycall_table1()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table1.md)
  gain `unit_col`. When given, a paired or mixed design (a physician in
  more than one arm) is an error, because their tests assume independent
  arms
  ([`mysterycall_table1()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table1.md)
  allows it with `p_value = FALSE`). Without `unit_col` they behave as
  before and are documented as unpaired only.
- [`mysterycall_table1()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table1.md)
  prints `k/n (pct%)` in a cell whose denominator is smaller than the
  column’s stated N because of missing values. Complete columns keep the
  old `k (pct%)` form.
- [`mysterycall_assign_scenarios()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_assign_scenarios.md)
  errors when `generalist_level` matches no row (with a near-match
  suggestion), warns on `scenario_map` names that match no row, and
  asserts balance within each location group.
  [`mysterycall_assign_blinded_slots()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_assign_blinded_slots.md)
  asserts parity balance within each arm.

New functions:

- [`mysterycall_check_design()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_design.md):
  paired, independent or mixed, with counts.
- [`mysterycall_report_effect()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_report_effect.md):
  estimate, SE, Wald CI and p of one term from one fitted model (glm,
  lme4, glmmTMB), formatted as `"IRR 1.46 (95% CI 1.21 to 1.76)"` and
  `"46% longer"`; refuses numbers, unknown or ambiguous terms, and
  exponentiating an identity link.
- [`mysterycall_check_unit_ids()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_unit_ids.md):
  duplicates per unit (or unit x arm), missing IDs, and name/NPI maps
  that merge or split physicians.
- [`mysterycall_percent_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_percent_table.md):
  one denominator, checked against a stated n; a multi-response table
  must be labelled.
- [`mysterycall_fill_within()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_fill_within.md):
  fill within a unit only; refuses the arm.
- [`mysterycall_filter_values()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_filter_values.md):
  errors on a requested value with no match.
- [`mysterycall_check_balance()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_balance.md):
  assignment balance within strata.
- [`mysterycall_pack_fields()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_pack_fields.md)
  /
  [`mysterycall_unpack_fields()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_pack_fields.md):
  a combined field that round-trips commas, semicolons, quotes,
  newlines, `NA`, `""` and non-ASCII text.

### Shared helpers from the cross-project survey

- New `mysterycall_wilson_ci(x, n, conf_level = 0.95)`: vectorized
  Wilson score interval returning `x`, `n`, `proportion`, `lower`,
  `upper`. `n = 0` or `NA` gives an `NA` row; bounds are exactly 0 at
  `x = 0` and 1 at `x = n`; values are not rounded.
- New `mysterycall_phone_key(x)`: one NANP normalizer to a 10-digit
  matching key or `NA`. Strips `+1`/`1` and punctuation, removes
  extensions (`x12`, `ext. 12`, `#12`) instead of merging them, and
  refuses wrong lengths, area codes or exchanges starting 0/1, N11
  codes, the 555-01xx fictional range and repeated-digit numbers.
  [`mysterycall_validate_phone()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_phone.md)
  and `mysterycall_cluster_id(phone_cols =)` keep their looser rules.
- New `mysterycall_cluster_resample(data, cluster, seed = NULL)`: one
  cluster bootstrap draw with a `.boot_cluster` id per drawn copy;
  refuses `NA` cluster ids; a `seed` leaves the caller’s RNG untouched.
- [`mysterycall_bootstrap_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_bootstrap_ci.md)
  gains `cluster = NULL` to resample whole clusters (within each
  `group_col` level) instead of rows.
- New `mysterycall_data_fingerprint(data, cols = NULL)`: SHA-256 of the
  analysis columns, sensitive to values, row and column order, names and
  types, and stable across sessions.
- [`mysterycall_stamp()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_stamp.md)
  gains `data = NULL` and records `data_fingerprint`;
  [`mysterycall_check_stamps()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_stamps.md)
  errors when stamps carrying a fingerprint disagree. The stamp `hash`
  is unchanged.
- New
  `mysterycall_check_resamples(n_requested, n_success, min_fraction = 0.8, strict = FALSE)`:
  refuses impossible counts and warns (or errors) when too few resamples
  succeeded.
- New
  `mysterycall_leakage_scan(data, outcome, predictors = NULL, min_n = 10)`:
  flags predictors that copy a binary outcome, perfectly separate it, or
  are missing exactly when it is one class.
- [`mysterycall_logistic_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_logistic_model.md)
  and
  [`mysterycall_auto_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_auto_model.md)
  gain `leakage_check = TRUE`: when the outcome is binary they warn
  (never error) about predictors the scan flags.
- New
  `mysterycall_select_primary_call(data, unit, cell, valid_col, order_col = NULL, rule = c("first_valid", "first"))`:
  one row per unit x cell that keeps failed-only cells (flagged
  `.failed_only`) instead of dropping them, with `.n_attempts`.
- New `mysterycall_apply_exclusion_crosswalk(codes, crosswalk)`: maps
  raw exclusion codes to categories and errors on `NA` or unmapped
  codes.
- [`mysterycall_stratified_sample()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_stratified_sample.md)
  accepts several `group_col` columns and a `dedup_col`, samples
  uniformly within each stratum, records strata that fell short in a
  `"shortfall"` attribute, and warns when rows with `NA` strata are
  dropped. A single `group_col` draws exactly as before.
- `digest` moves from Suggests to Imports.

### Behaviour changes

- Log-link ICCs use the Nakagawa, Johnson & Schielzeth (2017)
  observation-level variance: `log(1 + 1/lambda)` (Poisson) and
  `log(1 + 1/lambda + 1/theta)` (negative binomial), with `lambda` the
  mean fitted count, instead of the logit `pi^2/3` (plus
  `trigamma(1/theta)`). ICCs from
  [`mysterycall_icc()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_icc.md),
  [`mysterycall_random_effect_variance()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_random_effect_variance.md)
  and the `state_icc` mapping in
  [`mysterycall_adjusted_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_adjusted_power.md)
  change; the NB ICC now tends to the Poisson ICC as theta grows.
  Binomial models keep `pi^2/3`.

- [`mysterycall_icc_report()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_icc_report.md)
  reports a caller-effect ICC (share of outcome variance attributable to
  callers; higher is worse). The `kappa` element and the Landis-Koch
  “agreement” labels are removed.
  [`mysterycall_icc_sentence()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_icc_sentence.md)
  uses the stored `conf_level` instead of a hardcoded 95%.

- [`mysterycall_poisson_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_poisson_power.md)
  gains `theta = Inf` (per-arm variance `1/lambda + 1/theta`; warns that
  Poisson ignores overdispersion) and `design`. In the paired design
  (`both_arms = TRUE`, `design = "within"`), `icc` is the
  within-physician correlation and reduces n; the `1 + (m - 1) * icc`
  inflation now applies only to `design = "between"`.

- [`mysterycall_power_calc()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_power_calc.md)
  gains `design = c("between", "within")` (`within` uses design effect
  `1 - icc`), and power mode now evaluates power at `n / design effect`
  (it ignored the ICC before).

- [`mysterycall_nb_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_power.md)
  and
  [`mysterycall_adjusted_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_adjusted_power.md)
  return `n_failed`, compute power over successful fits only, and warn
  when more than 5% of fits fail. The NB power print no longer says
  “Physicians/group”.

- [`mysterycall_classify_ruca()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_classify_ruca.md)
  classifies secondary codes by their primary code
  ([`floor()`](https://rdrr.io/r/base/Round.html)), so 3.1 is now Urban
  (was Suburban) and 6.1 is Suburban (was Rural), matching codes 3
  and 6. 99 (“not coded”) and any primary code outside 1-10 now return
  `na_label` instead of “Rural”.

- [`mysterycall_prevalence_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_prevalence_ci.md)
  returns a row for every category even with zero events: a logical
  variable always gives `FALSE` and `TRUE` rows (a zero-event `TRUE` row
  used to vanish together with its upper bound), factors keep unused
  levels, and in the grouped path every group lists every category. New
  column `n_missing`; `NA` values are still excluded from `total` and an
  all-`NA` block gives `NA` proportions.

- [`mysterycall_bootstrap_predictor_stability()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_bootstrap_predictor_stability.md)
  matches coefficients to predictors through the model’s term mapping
  (`"age"` no longer matches `"age_cat"` or `"language"`), divides by
  the number of successful fits instead of `n_boot` (new column
  `N_Success`, warning when none succeed), and gains `cluster = NULL`
  (resample whole clusters) and `seed = NULL` (reproducible, caller RNG
  untouched). Retention frequencies can change.

- [`mysterycall_predict_appointment()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_predict_appointment.md)
  keeps rows with a missing covariate in place (`NA` prediction and
  interval) instead of recycling standard errors onto the wrong rows,
  warns when an interval cannot be computed, messages when `re.form`
  includes random effects (the interval still reflects only fixed-effect
  uncertainty) and records this in `attr(, "ci_basis")`.

- [`mysterycall_recalibration_assessment()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_recalibration_assessment.md)
  errors on a `family` other than `"binomial"` or `"poisson"` (it used
  to fall back to Poisson silently), requires a 0/1 outcome for
  `"binomial"`, and gains
  `basis = c("apparent", "held_out", "external")`. The default
  `"apparent"` warns, because calibration on the fitting data is
  intercept 0 / slope 1 by construction; the basis is returned in the
  result. Pass the real basis to silence the warning.

- [`mysterycall_impute_calls()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_impute_calls.md)
  now uses the Barnard and Rubin (1999) small-sample degrees of freedom
  (complete-data df = observations minus fixed effects) that its
  documentation already claimed; it computed Rubin’s

  1987. formula before. Pooled intervals and p-values are slightly wider
        in small samples, and the df is finite when the
        between-imputation variance is 0.

- `withr` moved from Suggests to Imports: package code calls it
  unconditionally (seeded resampling, slot assignment, bootstrap CIs).

- [`mysterycall_clean_data()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_data.md)
  and
  [`mysterycall_clean_data_keep_identifiers()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_data_keep_identifiers.md)
  now decode `transfers_col` from the REDCap 1-4 dropdown (1 = none, 4 =
  more than two) to a 0-3 count and add `<transfers_col>_censored`. The
  old documentation said “No recode is applied”, which left every row
  off by one. Values outside 1-4 are an error, so a column that already
  holds a count fails loudly instead of shifting. New argument
  `transfers_coding = c("redcap", "count")`; pass `"count"` for the old
  behaviour. Callers that never set `transfers_col` (the default) are
  unaffected.

- [`mysterycall_strip_suite()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strip_suite.md)
  (and so
  [`mysterycall_street_addresses_agree()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_street_address_agreement.md)
  and the `address1_no_unit` column) ends each unit designator at a word
  boundary. `"100 Flagler St"` used to key to `"100 ST"` and agree with
  `"100 Florida St"`; Stewart, Stevens, Unity, Roomy and similar street
  names were truncated the same way. Designators glued to a number
  (`"STE100"`) and the plural forms `SUITES`, `STES`, `APTS`, `FLR` are
  still removed, and a designator word followed by a street suffix
  (`"100 Unit St"`) is kept.
  [`mysterycall_normalize_units()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_normalize_units.md)
  and the `DEPT` stripper in the address comparison had the same flaw
  and are fixed the same way.

- [`mysterycall_strip_suite()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strip_suite.md)
  removes multi-number unit designators whole: `"Ste 110&115"`,
  `"Suite 110/115"`, `"Ste 110-115"`, `"Ste 110, 115"` and
  `"#110 & 115"`. The street key used to keep the extra numbers
  (`"STE &110&115"` keyed to `"STE 110 115"`). Only 1-4 digit unit
  numbers after the separator are taken, so a following city or
  five-digit ZIP is kept.

- [`mysterycall_geocode_city_state()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_geocode_city_state.md)
  returns `NA` coordinates for a missing, blank, whitespace-only or
  literal `"NA"` city. The bundled table has one New Jersey row with no
  city, and those inputs matched it and got real coordinates; blank-city
  reference rows are now dropped before the join.

### Bug fixes

- [`mysterycall::mysterycall_geocode_city_state()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_geocode_city_state.md)
  works from a script that never ran
  [`library(mysterycall)`](https://mufflyt.github.io/mysterycall/). It
  fetched the gazetteer with `get(envir = asNamespace())`, which cannot
  see lazy data unless the package is attached; it now reads
  [`mysterycall::city_state_to_lat_long`](https://mufflyt.github.io/mysterycall/reference/city_state_to_lat_long.md).

### New functions

- [`mysterycall_decode_redcap_transfers()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_decode_redcap_transfers.md):
  the transfers dropdown decoded to a 0-3 count with a censoring flag
  for “more than two”. Accepts codes or REDCap labels.
- [`mysterycall_haversine_miles()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_haversine_miles.md):
  exported, vectorised great-circle distance with one missing-value
  policy (NA in, NA out) and range checks that catch most swapped
  latitude/longitude columns.
- [`mysterycall_as_logical_flag()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_as_logical_flag.md):
  yes/no text to logical that keeps missing values `NA` and errors on
  unrecognised values instead of calling them “no”.
- [`mysterycall_impute_standardize()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_impute_standardize.md):
  median-impute then z-score, recording the imputed count, impute value,
  centre and scale as attributes.
- Analysis gates, each an error when it fails:
  [`mysterycall_read_sap()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md),
  [`mysterycall_sap_hash()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md)
  and
  [`mysterycall_gate_sap()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sap.md)
  (a frozen analysis plan, verified by hash, that the fitted formula
  must match);
  [`mysterycall_estimand_drift()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_estimand_drift.md)
  (reporting scale vs plan, hard-coded scales, orphaned estimands);
  [`mysterycall_validate_row_contract()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_row_contract.md)
  (YAML row rules: counts, uniqueness, pair balance, ID coverage,
  cross-file key agreement);
  [`mysterycall_gate_power_curve()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_gate_power_curve.md)
  (power finite in \[0, 1\], physicians = per-unit x pairs, calls = arms
  x physicians).
- [`mysterycall_cluster_id()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_cluster_id.md)
  gains `phone_cols`: phone columns are normalised (punctuation,
  extension, leading country code) before coalescing, so physicians
  sharing a scheduling line share a cluster.

### Internal

- [`mysterycall_luhn_check()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_luhn_check.md)
  delegates the checksum to
  [`mysterynpi::npi_luhn_ok()`](https://mufflyt.github.io/mysterynpi/reference/npi_luhn_ok.html),
  keeping its `NA` -\> `FALSE` policy.
- [`mysterycall_assign_region()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_assign_region.md)
  resolves two-letter codes through
  [`mufflyaccess::standardize_state_name()`](https://mufflyt.github.io/mufflyaccess/reference/standardize_state_name.html)
  instead of a hand-written table. Outputs are identical for all 50
  states, DC, PR and the territories.
- `yaml` added to Suggests (YAML row contracts).
- Eight new vignettes, one per new function or function family.

### Earlier development changes shipped in this release

### Fixes found by the adversarial suite

- [`mysterycall_verify_documents()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_documents.md)
  normalises .txt and .md text like .docx (dashes, non-breaking spaces,
  curly quotes), so a correct pattern no longer misses; a zero-row
  claims table returns zero rows with `all_ok = TRUE`.
- [`mysterycall_audit_strobe_quotes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_audit_strobe_quotes.md)
  extracts curly-quoted passages from plain-text checklists. When
  nothing is extracted it warns and sets `all_ok = NA` instead of a
  vacuous `TRUE`.
- `mysterycall_medicaid_refused(non_medicaid = "zero")` keeps a call
  with `NA` insurance as `NA` unless it is coded “not a Medicaid call”.
- [`mysterycall_within_unit_difference()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_within_unit_difference.md)
  groups cells by integer ids rather than a separator-joined key, so
  unit ids containing `"\r"` survive. Units with an `NA` stratum are
  left out of the stratum rows with a warning giving the count, and
  still count in `"overall"`.
- [`mysterycall_two_arm_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_two_arm_rate.md)
  errors on eligible rows with an `NA` arm and on an arm with no
  eligible rows (previously reported P = 1 beside “0/0 (NA)”).
- [`mysterycall_medicaid_codes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_codes.md)
  requires each code to be a single non-empty value;
  [`mysterycall_medicaid_conflicts()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_conflicts.md)
  errors on inputs of unequal length.
- [`mysterycall_exclusive_partition()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_exclusive_partition.md)
  returns zero counts on zero-row data without a warning.
- [`mysterycall_format_pct()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_pct.md)
  returns `character(0)` for empty input, prints large counts without
  scientific notation and errors when `n > d`.
- [`mysterycall_format_p()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_p.md)
  returns `character(0)` for empty input, ignores a zero-length `test`
  and requires `test` to have length 1 or the length of `p`.
- The
  [`mysterycall_agrees_at_precision()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_agrees_at_precision.md)
  example now agrees (`1.2971` prints as `"1.30"`; `1.2949` did not).

### Reporting safeguards (lessons from a journal revision)

Each of these closes a gap that produced an error in a submitted
manuscript. All are additive: existing defaults and outputs are
unchanged.

- [`mysterycall_simple_effects()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_simple_effects.md):
  simple effects (for example, insurance within each scenario) with the
  multiplicity adjustment applied across the whole family.
  `emmeans::contrast(by = , adjust = "bonferroni")` adjusts within each
  by-group, which is a no-op when each group holds one contrast; raw and
  adjusted P are now reported side by side.
- [`mysterycall_interaction_screen()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_interaction_screen.md)
  gains `family = c("gaussian", "nbinom2")`. `"nbinom2"` fits glmmTMB
  negative binomial GLMMs and tests each pair by likelihood-ratio test.
  The family used is recorded in `attr(, "family")`.
- [`mysterycall_format_p()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_p.md)
  gains `test = NULL`, appending the test name
  (`"P = 0.07, Fisher exact"`).
  [`mysterycall_test_categorical()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_test_categorical.md)
  adds `method_requested` and `auto_switched`, so prose can name the
  test that ran.
- [`mysterycall_format_pct()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_pct.md)
  gains `n`/`d` to print `"59/324 (18%)"`. New
  [`mysterycall_two_arm_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_two_arm_rate.md)
  counts events in two arms over one shared logical denominator, runs
  Fisher’s exact test, and refuses events that fall outside the
  denominator.
- [`mysterycall_verify_documents()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_documents.md)
  checks each printed number appears in every named document (.docx read
  with tracked changes accepted, base R only) and agrees with the
  analysis at printed precision. With
  [`mysterycall_agrees_at_precision()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_agrees_at_precision.md),
  [`mysterycall_check_ratio_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_ratio_ci.md)
  (estimate at the geometric CI midpoint; CI excludes 1 exactly when P
  \< alpha) and
  [`mysterycall_audit_strobe_quotes()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_audit_strobe_quotes.md)
  (checklist quotations present in the manuscript).
- [`mysterycall_stamp()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_stamp.md)
  and
  [`mysterycall_check_stamps()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_stamps.md):
  tag reported values with a hash of model formula, data date and
  calendar, and fail when a set mixes runs (a supplement built from an
  older model).
- [`mysterycall_exclusive_partition()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_exclusive_partition.md):
  one flow-diagram category per row by precedence (a refusal that is
  also a referral counts once, as a refusal), with a sum-to-total check
  and optional sidecar CSV.
- [`mysterycall_call_grid_accounting()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_call_grid_accounting.md):
  planned cells completed, attempted only, or never called; repeat,
  unlabelled and off-grid calls; a closure check against completed
  calls; sampled, reached and contributing physicians.
- [`mysterycall_us_federal_holidays()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_us_federal_holidays.md):
  the observed federal holiday list in base R (now the source for
  [`mysterycall_us_federal_calendar()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_us_federal_calendar.md)).
  Without bizdays, the business-day helpers count weekdays minus these
  holidays, matching bizdays, instead of returning calendar days.
- [`mysterycall_medicaid_refused()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_medicaid_refused.md)
  and companions (`_codes()`, `_validate_medicaid_status()`,
  `_definite()`, `_disparity_scope()`, `_conflicts()`,
  `_refusal_rate()`): classify Medicaid refusal from the stable REDCap
  code instead of the display label, keep unknown answers `NA`, fail on
  unrecognised codes, and report the refusal rate on determinate answers
  and, with `reached =`, on calls that reached a live person. The
  existing label-based
  [`mysterycall_clean_medicaid_col()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_medicaid_col.md)
  is unchanged.
- [`mysterycall_within_unit_difference()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_within_unit_difference.md):
  paired treatment-minus-reference differences within each unit (each
  office as its own control), repeat calls averaged first, with t,
  signed-rank and sign tests per stratum and overall.
- [`mysterycall_clustering_sensitivity()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clustering_sensitivity.md):
  refits an interaction under physician, physician-within-practice,
  practice-only and one-physician-per-practice random effects, reporting
  each likelihood-ratio P and AIC.
- Adversarial tests (`tests/testthat/test-adversarial-*.R`) for every
  function above, and one vignette per function in a new “Reporting
  Safeguards” article group.

### Documentation

- [`mysterycall_prepare_calls()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_prepare_calls.md)
  described its wait-time output as “(calendar days)”. The function has
  not behaved that way since the canonical outcome was introduced: it
  returns `business_days_until_appointment`, computed with
  [`mysterycall_count_business_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_count_business_days.md),
  and keeps `calendar_days` alongside only for the calendar-vs-business
  sensitivity analysis. The `@param` text for `business_days_col`
  already said “canonical”, so the summary line contradicted the
  documentation two screens below it.

  This matters more than a typo. A reader checking which outcome the
  pipeline produces reads the one-line description, not the parameter
  list, and calendar days are not interchangeable with business days: in
  a study of 578 completed encounters the two agreed on 48, and calendar
  days overstated the wait by a median of 11 days. Someone trusting the
  summary would either mis-specify a prespecified business-day analysis
  or re-derive an outcome the package already computes correctly.

### Data integrity

- [`mysterycall_acceptance_rate_calc()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_acceptance_rate_calc.md)
  computed reachability per call row rather than per physician
  ([\#288](https://github.com/mufflyt/mysterycall/issues/288)). With
  duplicate call rows, a physician who was reachable in one row and
  unreachable in another was subtracted from the denominator, so the
  numerator could exceed it – producing acceptance rates above 100%, and
  crashing the whole calculation when
  [`prop.test()`](https://rdrr.io/r/stats/prop.test.html) inside the
  Wilson interval was handed `k > n`. One doubly-entered office was
  enough. A physician with both a reachable and an unreachable row is
  now treated as reached: they count in the denominator, and in the
  numerator when any of their rows accepts. The stale `wait_col`
  documentation is corrected to match the code, which counts a same-day
  wait of `0` as accepted.
- The ZIP-5 core fabricated valid-looking ZIPs out of corrupted input
  ([\#287](https://github.com/mufflyt/mysterycall/issues/287)). It took
  the first five digits of any run of six or more, so a ZIP+4 that had
  lost its leading zero (`"21011234"`) became `21011` instead of
  `02101`, scientific notation (`"1.2e5"`) was reassembled into `00001`,
  and a phone number typed into the ZIP column became a ZIP. Digit runs
  now have to match a shape a ZIP can actually have: 7-8 digits are a
  lost-zero ZIP+4, padded back before truncating; 9 digits are an intact
  unseparated ZIP+4; 6 or 10+ digits are missing rather than truncated.
- [`read_table()`](https://readr.tidyverse.org/reference/read_table.html)’s
  NPI coercion rounded fractional corruption into a different,
  valid-looking NPI
  ([\#287](https://github.com/mufflyt/mysterycall/issues/287)):
  `sprintf("%.0f")` turned `123456789.5` into `123456790`, printed `Inf`
  as `"Inf"`, and passed scientific-notation-scale digit strings through
  unchanged. Coercion now goes through
  [`mufflyaccess::canon_npi()`](https://mufflyt.github.io/mufflyaccess/reference/canon_npi.html),
  and a fractional value becomes missing with a warning rather than a
  neighbouring provider’s identifier.
- [`mysterycall_luhn_check()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_luhn_check.md)
  accepted checksum-passing values that cannot be NPIs
  ([\#283](https://github.com/mufflyt/mysterycall/issues/283)). CMS
  issues NPIs beginning 1 or 2, and roughly one in ten arbitrary
  ten-digit strings passes the Luhn checksum by chance, so
  `"0103000788"` was accepted – a state provider number that happens to
  satisfy the checksum would otherwise join as a phantom NPI. The
  leading-digit format is now enforced, and
  [`mysterycall_validate_npi()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_npi.md)
  delegates to this function instead of
  [`npi::npi_is_valid()`](https://docs.ropensci.org/npi/reference/npi_is_valid.html)
  so the two validation paths cannot disagree.
- [`.mc_state_to_abbr()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_state_to_abbr.md)
  recognised neither DC nor Puerto Rico and passed unrecognised values
  through unchanged
  ([\#283](https://github.com/mufflyt/mysterycall/issues/283)); it now
  delegates to the `mufflyaccess` single source of truth.
- [`.safe_divide()`](https://mufflyt.github.io/mysterycall/reference/dot-safe_divide.md)
  was scalar-only and errored on any vector input
  ([\#283](https://github.com/mufflyt/mysterycall/issues/283)); it is
  now elementwise.

### New functions

- Street-address agreement primitives
  ([\#282](https://github.com/mufflyt/mysterycall/issues/282)):
  [`mysterycall_street_address_key()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_street_address_key.md),
  [`mysterycall_street_address_agreement()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_street_address_agreement.md)
  and
  [`mysterycall_street_addresses_agree()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_street_address_agreement.md).
  They return a three-verdict vocabulary – `corroborates`, `conflicts`,
  `uninformative` – so a missing address is recorded as evidence of
  nothing rather than counted as disagreement. Unit designators are
  dropped and roadway suffixes excluded before comparison, so
  `"123 Main St"` cannot corroborate `"123 Oak St"` on the strength of
  both being streets. Every verdict carries a reason from a closed
  vocabulary, so a linkage decision can be audited afterwards.
- Organization-name agreement primitives
  ([\#282](https://github.com/mufflyt/mysterycall/issues/282)):
  [`mysterycall_org_names_agree()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_org_names_agree.md),
  [`mysterycall_org_tokens()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_org_tokens.md),
  [`mysterycall_count_meaningful_org_tokens()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_count_meaningful_org_tokens.md),
  [`mysterycall_weighted_token_similarity()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_weighted_token_similarity.md)
  and the exported `MYSTERYCALL_GENERIC_ORG_TOKENS` vocabulary. A
  substring match alone is not enough: at least `min_meaningful_tokens`
  non-generic tokens must appear on both sides, so “University Medical
  Center” does not match “University Medical Center Hospital” on words
  half the market shares.
- [`vignette("entity-agreement")`](https://mufflyt.github.io/mysterycall/articles/entity-agreement.md):
  appendix on the agreement primitives, the three-verdict vocabulary,
  why absence is `uninformative` rather than a conflict, and how the
  primitives relate to the safe-join guards. The eight new exports had
  reference documentation but appeared in no vignette.

### Changed

- `mysterynpi` and `mufflyaccess` are now hard dependencies, declared in
  `Imports` with `Remotes` so `pak` installs the GitHub-only siblings
  automatically
  ([\#283](https://github.com/mufflyt/mysterycall/issues/283)). This
  mirrors how `mysterymaps` and `mysterymedicaid` already depend on
  `mysterycall`.
- Physician-name parsing delegates its ordering-critical decisions to
  `mysterynpi`
  ([\#283](https://github.com/mufflyt/mysterycall/issues/283)).
  Parentheticals were never stripped, so a nickname was parsed into
  `middle_name` and a maiden name was parsed as the surname, and
  generational suffixes were only captured after a comma. The package’s
  case-preserved, verbatim-credential output contract is unchanged.
- The three ZIP-5 normalisers shared one
  [`.zip5_core()`](https://mufflyt.github.io/mysterycall/reference/dot-zip5_core.md),
  parameterised only by their documented minimum-digit contracts,
  instead of re-implementing extract/truncate/pad independently
  ([\#283](https://github.com/mufflyt/mysterycall/issues/283)).

### Error messages

- Omitting a required argument from
  [`mysterycall_poisson_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_poisson_model.md),
  [`mysterycall_nb_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_model.md)
  or
  [`mysterycall_logistic_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_logistic_model.md)
  reported `argument "required" is missing, with no default`
  ([\#289](https://github.com/mufflyt/mysterycall/issues/289)) – the
  internal parameter name of
  [`validate_required_columns()`](https://mufflyt.github.io/mysterycall/reference/validate_required_columns.md),
  surfaced by lazy evaluation when the missing argument was finally
  forced inside the validator. The error named neither the function’s
  own argument nor the caller, so there was no way to tell which of
  `outcome`, `predictors` or `random_intercept` had been left out. Each
  is now checked with [`missing()`](https://rdrr.io/r/base/missing.html)
  before validation runs, and the error names the argument and says what
  to supply: “`random_intercept` is required: supply the grouping column
  for the random intercept.”

### Infrastructure

- The nightly portability gate was failing on two non-ASCII em-dashes in
  the first-line comments of `R/flow_spec.R` and `R/strobe_diagram.R`,
  introduced with the participant-flow work in
  [\#265](https://github.com/mufflyt/mysterycall/issues/265). Escapes
  are not interpreted in comments, so these have to be ASCII.
- [`mysterycall_street_addresses_agree()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_street_address_agreement.md)
  was exported but absent from the pkgdown reference index, which failed
  the repo-hygiene gate. Indexed beside its topic, as the repository
  already does for eight other multi-alias topics.
- The nightly roxygen pin moves to 8.1.1 to match
  `Config/roxygen2/version`. The doc-drift gate compares generated
  output against the checked-in files and reports a version mismatch
  rather than drift when the two disagree, so the pin has to track
  DESCRIPTION.

### New functions

- Fitted-model objects now respond to the standard R accessors:
  [`coef()`](https://rdrr.io/r/stats/coef.html),
  [`vcov()`](https://rdrr.io/r/stats/vcov.html),
  [`confint()`](https://rdrr.io/r/stats/confint.html),
  [`nobs()`](https://rdrr.io/r/stats/nobs.html),
  [`formula()`](https://rdrr.io/r/stats/formula.html),
  [`fitted()`](https://rdrr.io/r/stats/fitted.values.html),
  [`residuals()`](https://rdrr.io/r/stats/residuals.html) and
  [`summary()`](https://rdrr.io/r/base/summary.html) are registered for
  `mysterycall_poisson_model`, `mysterycall_nb_model`, `mysterycall_lmm`
  and `mysterycall_logistic_model`. Each delegates to the underlying
  `lme4` or `glmmTMB` fit rather than recomputing anything, so
  [`coef()`](https://rdrr.io/r/stats/coef.html) returns the fixed
  effects the engine reports
  ([`stats::coef()`](https://rdrr.io/r/stats/coef.html) on a `merMod`
  returns the per-group coefficient matrix instead, which is why these
  are needed). Previously [`coef()`](https://rdrr.io/r/stats/coef.html),
  [`fitted()`](https://rdrr.io/r/stats/fitted.values.html) and
  [`residuals()`](https://rdrr.io/r/stats/residuals.html) fell through
  to the `*.default` methods, which look for list elements these objects
  do not have and so returned `NULL` with no error – a silent `NULL` in
  place of a coefficient vector.
  [`summary()`](https://rdrr.io/r/base/summary.html) returns a classed
  `mysterycall_model_summary` with a
  [`print()`](https://rdrr.io/r/base/print.html) method. The methods are
  deliberately *not* defined for the table and report classes, which are
  formatted results rather than fitted models, and they raise an
  explicit error on an object whose `$model` element is absent. See
  [`vignette("statistical-analysis")`](https://mufflyt.github.io/mysterycall/articles/statistical-analysis.md),
  section 3.9.
- [`confint()`](https://rdrr.io/r/stats/confint.html) reports Wald
  intervals at the confidence level the model was **fitted** with, not a
  hard-coded 0.95, so it cannot disagree with the interval already in
  `$irr_table` / `$coef_table` / `$or_table`. For
  [`mysterycall_lmm()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_lmm.md)
  it uses the Satterthwaite *t* quantile with the per-term degrees of
  freedom, matching the fitter; a normal quantile is anticonservative at
  small residual df. `conf_level` is now recorded on all four
  fitted-model objects to make this possible.

### Data integrity

- [`mysterycall_poisson_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_poisson_model.md),
  [`mysterycall_nb_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_model.md),
  [`mysterycall_lmm()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_lmm.md),
  [`mysterycall_logistic_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_logistic_model.md)
  and
  [`mysterycall_gee()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_gee.md)
  now assert that the number of rows the fitting engine used equals the
  complete-case cohort they report as `n`. Fitting engines apply their
  own `na.action`, so a value that only becomes undefined inside the
  model formula was dropped by the engine without passing through the
  complete-case filter: a 120-row frame with three negative exposures
  produced a model fitted on 117 rows while the object reported
  `n = 120`, `n_dropped = 0`. Every denominator derived from that object
  was wrong by three and nothing said so.
- An exposure column used as a log offset must now be strictly positive
  and finite. `log(0)` is `-Inf` and `log(x)` for `x < 0` is `NaN`, and
  the offending rows were silently dropped by the engine. The error
  names the column, the count, the offending values and the rows **in
  the caller’s data frame**. Values are never replaced with a small
  positive constant; that choice belongs to the analyst.
- `NaN` is now distinguished from `NA` in outcomes and exposures.
  Because `is.na(NaN)` is `TRUE`, a `NaN` was previously swept into the
  missing-data count and excluded silently. `NA` remains a declared
  exclusion that is reported in `n_dropped`; `NaN` and infinite values
  are refused.
- `subset` and `na.action` are refused by name when passed through `...`
  to the model fitters, because they make the engine fit a different set
  of rows than the function reports. The check uses
  [`pmatch()`](https://rdrr.io/r/base/pmatch.html), so R’s partial
  argument matching (`subs =`) cannot slip past it. Filter `data` before
  calling instead, so the exclusion is counted.
- [`mysterycall_calculate_spatial_density()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_calculate_spatial_density.md),
  [`mysterycall_calculate_hq_distance()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_calculate_hq_distance.md)
  and
  [`mysterycall_assign_area_covariates()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_assign_area_covariates.md)
  now validate geographic coordinates. A latitude of 500 was accepted
  and returned a plausible neighbour count, because the haversine
  formula is finite for any real argument. Latitude must lie in
  `[-90, 90]` and longitude in `[-180, 180]`; non-numeric input, `NaN`
  and infinite values are refused with a message naming the argument,
  the offending values and their positions. Latitude and longitude are
  never silently reordered – a pair inside both domains cannot be known
  to be transposed – so the error only suggests checking for a swap.

### Bug fixes

- [`mysterycall_nb_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_model.md)
  reported a wrong dispersion statistic for any fit that was not a plain
  NB2. It formed the numerator from
  [`fitted()`](https://rdrr.io/r/stats/fitted.values.html) and the
  denominator from `sqrt(mu + mu^2/theta)`, which are two different
  models: for a zero-inflated fit (a `ziformula` through `...`)
  [`fitted()`](https://rdrr.io/r/stats/fitted.values.html) is the
  zero-inflation-marginal mean while the variance term is the
  conditional variance, inflating the statistic by a factor of about 2.6
  on a sample with 29% structural zeros. With a non-constant
  `dispformula`, [`sigma()`](https://rdrr.io/r/stats/sigma.html) returns
  `NA`, every residual was `NA`, and `sum(na.rm = TRUE)` reported a
  dispersion of exactly 0 – read as extreme underdispersion. Both values
  reach a manuscript through
  [`mysterycall_strobe_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_checklist.md),
  [`mysterycall_model_comparison_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_model_comparison_table.md)
  and [`print()`](https://rdrr.io/r/base/print.html). The Pearson
  residual now comes from the fitting engine, which forms it from the
  variance of the model as fitted. **A model without zero-inflation is
  numerically unchanged**, verified to machine precision.
- [`mysterycall_calculate_spatial_density()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_calculate_spatial_density.md)
  returned a density of `0` for a point with a missing coordinate, which
  is indistinguishable from a genuinely isolated practice and biases any
  model built on the result. It now returns `NA_integer_` and reports
  how many points and targets were affected.
- A non-integer count outcome produced roughly 1,900 muffled
  per-observation engine warnings, stored them all on the result object,
  and flipped `convergence$converged` to `FALSE` – misfiling a units
  error as an optimizer failure. It is now reported once, as the data
  problem it is.

### Breaking changes (with backward compatibility)

- `convergence$converged` now reports the optimizer, and the Hessian for
  `glmmTMB`, rather than being cleared by any warning at all. A warning
  about something unrelated no longer makes a converged model look
  failed, and a boundary-singular `lme4` fit whose optimizer returned
  code 0 is now reported as converged – singularity is a property of the
  data and continues to be reported separately in
  `convergence$singular`. Every captured warning is available in the new
  top-level `$fit_warnings`. `$convergence` keeps its previous shape and
  the content of its `$messages`.
- The count fitters gain `strict_counts = FALSE`. The default keeps the
  existing warning for a fractional outcome; `TRUE` refuses the fit. A
  count of days is integer-valued by construction, whereas elapsed time
  measured in days may legitimately carry decimals – in which case a
  count distribution is the wrong model for it. Values are never rounded
  or truncated under either setting.
- Fitted-model objects gain `conf_level`, `dispersion_details` and
  `fit_warnings` elements. Code that reads named elements is unaffected;
  code asserting an exact [`names()`](https://rdrr.io/r/base/names.html)
  set will see the new fields.

### Documentation

- [`vignette("statistical-analysis")`](https://mufflyt.github.io/mysterycall/articles/statistical-analysis.md)
  no longer describes the confidence intervals in
  [`mysterycall_poisson_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_poisson_model.md)’s
  `irr_table` as “95 % profile likelihood confidence intervals …
  preferred over Wald intervals”. They are Wald intervals:
  `exp(estimate ± z × SE)`. The mislabel appeared in the reading guide
  for section 3.4 and in three illustrative manuscript sentences, any of
  which a reader could have copied into a paper, stating a method the
  package did not use.
  ([`mysterycall_simple_poisson()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_simple_poisson.md)
  does compute genuine profile intervals via
  [`stats::confint()`](https://rdrr.io/r/stats/confint.html) on its
  `glm`, with `use_profile_ci = TRUE` by default, and falls back to Wald
  with a message – so the label was only wrong for the GLMM fitters.)
  The package’s own prose generators were never affected: they emit a
  neutral “95% CI” without naming a method.
- [`vignette("statistical-analysis")`](https://mufflyt.github.io/mysterycall/articles/statistical-analysis.md)
  gains section 3.9 on the standard model accessors, and its
  overdispersion section now documents what the object actually holds.
  It had shown `$overdispersion` as a list with `$pearson_chisq`,
  `$residual_df`, `$ratio` and `$interpretation` elements; it is a
  numeric scalar, and the computation is recorded separately in
  `$dispersion_details`.
- `$dispersion_details` records the method, the formula verbatim, the
  Pearson chi-square, the denominator actually used, the observation and
  parameter counts, the engine’s own residual df for comparison, how
  many residuals were not finite, and the assumptions – so the statistic
  can be reproduced rather than taken on trust. `pearson_chisq / df`
  equals `overdispersion` exactly. The reported value is unchanged for a
  plain fit; the two denominator conventions in use differ by the number
  of random-effect variance components, which is why both are recorded.

### Tests

- New: direct tests for
  [`mysterycall_calculate_spatial_density()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_calculate_spatial_density.md),
  which had none despite being exported, including agreement with
  [`sf::st_distance()`](https://r-spatial.github.io/sf/reference/geos_measures.html)
  as an independent geodesic reference; a cohort-and-offset suite
  covering the analytic-cohort invariant; a review-findings suite; and
  an adversarial contract suite for the count fitters that fails when a
  safety mechanism is absent rather than confirming the functions merely
  run.
- Fault injection confirms the suite detects the defects it claims to
  prevent: 14 deliberate defects were injected one at a time and all 14
  were caught by the test written for each.

### Internal

- The participant-flow functions now share a single count formatter
  (`.fmt_count()`):
  [`mysterycall_strobe_flow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_flow.md)’s
  private `.fmt_n()` and the inline `format(..., big.mark = ",")` calls
  in
  [`mysterycall_flow_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_diagram.md)
  and
  [`mysterycall_plot_inclexcl()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_plot_inclexcl.md)
  were replaced with it. Box counts still read “1,234” exactly as
  before; this only removes duplicated formatting logic.
- The opaque white background that
  [`mysterycall_flow_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_diagram.md)
  and
  [`mysterycall_strobe_flow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_flow.md)
  (ggplot2 engine) each set inline is now a single shared helper
  (`.mc_flow_white_bg()`), added as one `+ theme()` layer. The rendered
  figures are unchanged; this removes the duplicated theme code.

### Documentation

- The participant-flow / STROBE diagram help pages now point to a single
  recommended entry point.
  [`?mysterycall_flow_spec`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_spec.md)
  gains a “Choosing a participant-flow function” section that explains
  when to use each of the five drawers and names the validated
  [`mysterycall_flow_spec()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_spec.md) +
  [`mysterycall_strobe_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_diagram.md)
  pair as the recommended path. Every drawer
  ([`mysterycall_strobe_flow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_flow.md),
  [`mysterycall_flow_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_diagram.md),
  [`mysterycall_flowchart()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flowchart.md),
  [`mysterycall_plot_inclexcl()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_plot_inclexcl.md),
  [`mysterycall_strobe_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_diagram.md))
  now carries a consistent `@seealso` that cross-links the others and
  the recommended pair, so a reader landing on any one of them is no
  longer left to choose blindly.
  ([`mysterycall_flowchart()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flowchart.md)’s
  `@seealso` previously pointed only at an unrelated model function.)
- The descriptions of
  [`mysterycall_strobe_flow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_flow.md),
  [`mysterycall_flowchart()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flowchart.md),
  and
  [`mysterycall_plot_inclexcl()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_plot_inclexcl.md)
  now state, up front, that the validated
  [`mysterycall_flow_spec()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_spec.md) +
  [`mysterycall_strobe_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_diagram.md)
  pair is preferred when a participant flow’s arithmetic must be
  guaranteed to close. Each notes it remains fully supported for its own
  niche (the mystery-caller waterfall, and the DiagrammeR/Graphviz
  flowcharts) – this is a doc-only steer, no runtime deprecation warning
  and no behaviour change.

### Validation

- [`mysterycall_flow_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_diagram.md)
  now checks its numbers before drawing, so a flow diagram cannot be
  silently rendered with figures that disagree with the study. A
  participant count that grows down the flow, or an itemised exclusion
  larger than the step it leaves, is now an error; an itemised exclusion
  whose count does not reconcile the two boxes it sits between is a
  warning (the diagram is still drawn). Unexplained drops remain allowed
  – a bare `identified -> analysed` diagram is unaffected – so the check
  fires only on numbers that are itemised and contradict each other.
  This brings the count-taking diagram in line with the arithmetic
  guarantee
  [`mysterycall_flow_spec()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_spec.md)
  gives
  [`mysterycall_strobe_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_diagram.md).

- [`mysterycall_strobe_flow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_flow.md)
  now validates its waterfall before drawing. Each exclusion box is a
  derived difference (`n_total - n_calldate`, `n_calldate - n_included`,
  `n_logistic - n_waittime`), so an inconsistent set of counts
  previously drew a *negative* exclusion. A count that grows down the
  waterfall is now an error; a per-code `excl_detail` breakdown that
  sums to more than the screening total it decomposes is a warning (a
  partial breakdown that sums to less is still allowed).

### Bug fixes

- [`mysterycall_flow_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_diagram.md)
  now paints an opaque white background instead of the transparent one
  [`theme_void()`](https://ggplot2.tidyverse.org/reference/ggtheme.html)
  produced. The CONSORT diagram is black text and box outlines, so the
  previously transparent PNG disappeared against dark viewers, dark-mode
  PDF readers, and journal proofing tools. The theme now fills
  `plot.background`/`panel.background` white and
  [`ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html) is
  passed `bg = "white"`, matching
  [`mysterycall_strobe_flow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_flow.md)
  and
  [`mysterycall_strobe_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_diagram.md).
  A regression test checks the saved PNG’s corner pixel is opaque white.
  \## Continuous integration

- R-devel is no longer in the per-push `R-CMD-check` matrix. RSPM ships
  binaries built for released R, so on R-devel pak compiles all 57
  Suggests from source, which does not fit that workflow’s 60-minute
  budget: the job was cancelled on six of the last eight pushes to main,
  still inside “Installing system requirements” when the timeout fired.
  It never reached `R CMD check`, so those runs were not devel failing
  and being tolerated – they were devel never being tested, while the
  run reported “cancelled” and the platform went unverified.

- Coverage moves rather than disappears: `nightly.yaml` already runs
  devel with `timeout-minutes: 150` for that platform, and the same
  diagnosis written out beside it. Paying a two-and-a-half-hour source
  compile on every push to reproduce a check that runs each night buys
  nothing.

### New functions

- [`mysterycall_flow_spec()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_spec.md)
  and
  [`mysterycall_strobe_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_diagram.md):
  a participant flow that refuses to draw wrong numbers. Every R package
  for this problem – `flowchart`, `consort`, `ggconsort`, `dtrackr`,
  `vtree` – generates a diagram from data, which keeps typed numbers out
  of the picture and then stops. None checks that the boxes close. A
  spine reading 1,154 -\> 1,106 with a 48 exclusion is right; one
  reading 1,154 -\> 1,100 with a 48 exclusion is a reporting error no
  renderer will notice, because a renderer draws what it is handed.
  [`mysterycall_strobe_flow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_flow.md)
  has the same gap: it accepts `n_total`, `n_included` and `n_logistic`
  from the caller and draws them.
- [`mysterycall_flow_spec()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flow_spec.md)
  validates first: each spine step minus the exclusions leaving it must
  equal the next step, every split’s children must sum to their parent,
  and no count may be negative, fractional, `NA` or duplicated. Failure
  names the step – “Screened (100) minus 5 excluded is 95, but the next
  step Analysed is 90” – rather than reporting that something,
  somewhere, is off. Separating validation from drawing is the point:
  the same check runs in a test suite, where a stale figure is actually
  caught, instead of only at render time on the author’s machine.
- [`mysterycall_strobe_diagram()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_diagram.md)
  draws a validated spec and accepts nothing else. ggplot2 only, no
  Graphviz or htmlwidget path, so writing a PNG needs no headless
  browser and the diagram rebuilds in a plain CI container. Handles a
  spine of any length, several exclusion reasons per step, and splits
  nested to any depth, each child drawn beneath its own parent.
- Tests follow the technique in `test-strobe-logistic-n.R` and assert on
  the DRAWN box labels, not only the computed values, because a diagram
  can derive every count correctly and still put the wrong one in a box.
- The figure is saved on an opaque white background.
  [`ggplot2::theme_void()`](https://ggplot2.tidyverse.org/reference/ggtheme.html)
  leaves the background blank, which wrote a fully transparent PNG –
  invisible on a white page, and wrong the moment the figure is placed
  in a Word manuscript or on a coloured slide, where whatever sits
  behind it shows through the boxes. `background = NA` keeps a
  transparent figure for anyone who wants one deliberately.

### New functions

- [`mysterycall_sampl_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_sampl_checklist.md):
  a fillable SAMPL (Statistical Analyses and Methods in the Published
  Literature) reporting checklist. STROBE covers what to report about
  the design; SAMPL covers how the numbers themselves are reported – an
  effect size with a confidence interval rather than a bare p value,
  exact p values instead of inequalities, a denominator behind every
  percentage, the test named and justified, the clustering unit stated.
  27 items across eight sections, tailored to the estimands a
  mystery-caller audit produces (proportions, rate ratios, wait times,
  repeated calls to one practice). Companion to
  [`mysterycall_strobe_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_checklist.md)
  and
  [`mysterycall_crisp_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_crisp_checklist.md).

- [`mysterycall_format_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_ci.md)
  and
  [`mysterycall_format_p()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_p.md)
  are now exported. They were always the package’s convention; they were
  just never available to anyone. `format_ci()` takes a `sep` argument
  defaulting to `getOption("mysterycall.ci_sep", " to ")` rather than
  hardcoding the separator, following the pattern of `gtsummary`’s JAMA
  and Lancet journal themes, which make the same “to” choice and expose
  it as a `ci.sep` setting. `format_p()` takes `name` so one function
  serves both the bare `"< 0.001"` a table cell wants and the
  `"p < 0.001"` prose wants.

  Twenty-two internal sites reimplemented the same `if (p < 0.001)`
  branch, and `.mc_format_p()` described itself as the single source of
  truth while being the minority spelling. All twenty-two now route
  through the exported function, so that comment is finally accurate.
  Output is unchanged throughout, including
  [`mysterycall_results_paragraph()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_results_paragraph.md)’s
  unspaced `"p="`, which is pinned by its own `@return` docs.

  Three sites deliberately do not route:
  [`forest_plot()`](https://mufflyt.github.io/mysterycall/reference/forest_plot.md)’s
  AMA-style formatter (capital `P`, no leading zero, two-tier digits) is
  a different convention rather than a duplicate, and two others emit
  significance stars rather than p-values.

### Documentation and tooling

- [`vignette("reporting-conventions")`](https://mufflyt.github.io/mysterycall/articles/reporting-conventions.md):
  an appendix recording how the package prints numbers and why. Covers
  the SAMPL items enforced mechanically, the two formatters that own the
  convention, how to change the house style with one option, the three
  checklists, and the three places the package deliberately departs from
  SAMPL
  ([`forest_plot()`](https://mufflyt.github.io/mysterycall/reference/forest_plot.md)’s
  AMA p-values, and two star-coded screening displays).

- `.github/scripts/check-pkgdown-index.R`, wired into `repo-hygiene`:
  fails in about a second when a documented topic is missing from the
  pkgdown reference index. pkgdown already enforces this, but only at
  the end of a roughly fifteen-minute site build, which is how long it
  took to discover that
  [`mysterycall_format_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_ci.md)
  and
  [`mysterycall_format_p()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_p.md)
  had been exported without being listed. Matches on `\alias{}` as
  pkgdown does, so a topic indexed under any of its aliases counts.

- `tools/run-test-subset.R`: run only the test files matching a pattern,
  in one session. The full suite takes tens of minutes locally because
  many files fit `lme4` or `glmmTMB` models, which makes checking a
  narrow change expensive enough to skip.

### Statistical reporting (SAMPL)

The package now reports numbers the way SAMPL asks, which changes some
output strings.

- Confidence intervals, IQRs, and ranges separate their endpoints with ”
  to ” instead of a hyphen, in all 31 formatters that build them
  (`table1`, `table2`, `model_table`, `combined_results_table`,
  `multi_model_table`, `manuscript_helpers`, `disparities_table`,
  `literature_table`, `forest_plot`, `icc`, `outcome_analysis`,
  `descriptive_stats`, `abstract_numbers`, `results_paragraph`,
  `write_results_paragraph`, `predicted_means`, `acceptance_rate_calc`,
  `nb_power`, `impute_calls`, `categorical`, `simple_poisson`,
  `prepare_calls`).

  A second pass caught eight more that used a Unicode en dash rather
  than an ASCII hyphen, so the first sweep missed them:
  `wait_time_sentence`, `insurance_wait_sentence`,
  `interaction_sentences`, and the three cells of `sensitivity_table`.
  Year ranges (`2019-2021`) and wait-time band labels (`"0-30"`) keep
  their dash; they are category names, not estimates, and cannot take a
  negative endpoint.

  This fixes a real defect, not only a style rule.
  [`mysterycall_multi_model_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_multi_model_table.md)
  labels its column “Beta (95% CI)” for linear mixed models, and a
  negative estimate rendered as `-0.28 (-0.45--0.12)`. It now reads
  `-0.28 (-0.45 to -0.12)`. The same applied to the percentage-point
  differences in
  [`mysterycall_disparities_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_disparities_table.md).

- [`mysterycall_irr_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_irr_table.md)
  no longer adds significance stars by default (`add_significance_stars`
  now defaults to `FALSE`). SAMPL asks for exact p values rather than
  codes against alpha, and the confidence interval already carries what
  the stars stand in for. The default footnote drops the “\* p \< 0.05;
  \*\* p \< 0.01” ladder to match; pass `TRUE` for a journal whose house
  style requires stars.

### Bug fixes

- [`mysterycall_geocode_address()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_geocode_address.md)
  no longer loses coordinates, or dies, on a ragged Census batch
  response. The API answers a matched address with twelve fields and an
  unmatched one with three (`id`, `input_address`, `No_Match`). The
  parser read that with
  [`readr::read_csv()`](https://readr.tidyverse.org/reference/read_delim.html),
  which sizes the frame from the first row and ignores the remaining
  `col_names`, so behaviour depended on which address happened to sort
  first: a batch led by a matched address was fine, a batch led by an
  unmatched one came back with three columns and silently discarded the
  coordinates of every matched address behind it, and an all-unmatched
  batch left `lon_lat` absent entirely and errored with “Can’t recycle
  input of size 0 to size 1”.

  The silent case is the dangerous one, since an unmatched address is an
  ordinary answer and nothing downstream could tell dropped coordinates
  from genuinely unlocatable ones. Parsing now runs against the full
  twelve-column superset with short rows padded, so the result no longer
  depends on row order.

### Data integrity

- New
  [`mysterycall_guard_contaminated_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_guard_contaminated_wait.md)
  refuses to analyse a wait-time column that has been fill-down
  (last-observation-carried-forward) contaminated. Unlike
  [`mysterycall_flag_exclusion_discrepancy()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_exclusion_discrepancy.md),
  which returns the offending rows for adjudication, this one stops. It
  checks three signatures in decreasing order of certainty: a wait
  recorded with no appointment date, a wait recorded on an excluded
  call, and consecutive identical waits where the later row has no
  appointment of its own to justify them.

  The motivating defect was real. A 2020 enrichment of the 2019 FPMRS
  mystery-caller data carried a numeric wait that was non-missing on all
  352 rows, including all 165 excluded ones; those rows held zero
  appointment dates and 116 were never contacted, yet 127 repeated the
  wait of the nearest preceding included row. It does not look broken –
  every value is a plausible number of business days and the
  contaminated mean (23.8) sits close to the honest one (23.0). The
  damage is only visible when you ask which rows the numbers are
  attached to.

  A non-numeric wait column is refused rather than passed, because the
  same file also carries a banded categorical wait and reporting a clean
  bill of health for a column the guard never examined is the false
  assurance it exists to prevent. Repeated waits are only flagged when
  unjustified: three consecutive 10s each holding their own appointment
  date pass.

### Documentation

- README: corrected the built-in datasets table. It documented a
  `census_summaries` dataset that does not exist and omitted seven that
  do (`adi_zcta`, `svi_zcta`, `zcta_tract_xwalk`, `medicaid_expansion`,
  `medicaid_fee_index`, `kff_hhi`, `healthgrades_ages`), now listed with
  row counts.
- README: added the data-integrity and analysis functions to the
  core-functions table. Twenty exported functions in that family were
  previously invisible in the README despite being the package’s most
  distinctive capability.
- README: removed a paragraph that restated the Statement of Need
  verbatim.

### Internal / CI

- [`mysterycall_forest_plot()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_forest_plot.md)
  now builds its horizontal error-bar layer inside an isolated
  [`suppressWarnings()`](https://rdrr.io/r/base/warning.html), matching
  [`mysterycall_irr_plot()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_irr_plot.md)
  and
  [`mysterycall_plot_disparities()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_plot_disparities.md).
  [`ggplot2::geom_errorbarh()`](https://ggplot2.tidyverse.org/reference/geom_linerange.html)
  is soft-deprecated in ggplot2 \>= 4.0.0; suppressing the lifecycle
  warning at construction keeps the runnable example clean under
  `R CMD check --run-donttest`, letting the `R-CMD-check` gate run with
  `error-on: "warning"`.

### Documentation

- Added `ARCHITECTURE.md`, a codebase-orientation guide for
  contributors: the two-phase collection → analysis pipeline, the
  subsystem `@family` map, the documentation model (hand-checked-in
  `.Rd` + `devtools::document()`), the project-specific conventions
  (validation, optional-dependency guards, RNG hygiene, the phase-2
  column contract), and where to start reading. Linked from the README
  and `CONTRIBUTING.md`.
- [`mysterycall_run_analysis()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_run_analysis.md)
  and
  [`mysterycall_run_workflow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_run_workflow.md)
  now cross-link each other via `@seealso`, so the collection and
  analysis halves of the pipeline are discoverable from either help
  page.
- Documented the return value of
  [`print.mysterycall_screen_predictors()`](https://mufflyt.github.io/mysterycall/reference/print.mysterycall_screen_predictors.md).

### Robustness / hardening

- [`mysterycall_insurance_wait_sentence()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_insurance_wait_sentence.md)
  now derives the direction word from the *displayed* rounded
  percentage: a difference that rounds to `0%` reads “similar” instead
  of “0% longer/shorter” (previously the word came from the unrounded
  IRR).

- **RNG side-effects removed.** Eleven functions that set a random seed
  internally
  ([`mysterycall_nb_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_power.md),
  [`mysterycall_marginal_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_marginal_power.md),
  [`mysterycall_adjusted_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_adjusted_power.md),
  [`mysterycall_twopart_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_twopart_power.md),
  [`mysterycall_icc()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_icc.md),
  [`mysterycall_bootstrap_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_bootstrap_ci.md),
  [`mysterycall_build_matched_controls()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_build_matched_controls.md),
  [`mysterycall_split_and_save()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_split_and_save.md),
  [`mysterycall_stratified_sample()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_stratified_sample.md),
  and the internal validation / interaction-screen helpers) now use
  [`withr::local_seed()`](https://withr.r-lib.org/reference/with_seed.html)
  instead of [`set.seed()`](https://rdrr.io/r/base/Random.html). They
  remain fully reproducible for a given seed, but no longer clobber the
  caller’s global random-number stream as a side effect.

- **Locale-independent reproducibility.** The reference-category pick in
  [`mysterycall_nb_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_model.md),
  [`mysterycall_poisson_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_poisson_model.md),
  [`mysterycall_logistic_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_logistic_model.md),
  and
  [`mysterycall_lmm()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_lmm.md)
  — and the audit-artifact key ordering shared by
  [`mysterycall_clean_phase1()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_phase1.md)
  and
  [`mysterycall_verify_artifact()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_artifact.md)
  — now sort with `method = "radix"`, so the chosen baseline level and
  the provenance hash no longer depend on the machine’s `LC_COLLATE`
  locale.

- **Empty-sequence safety.** Replaced `for (i in 1:n)` with `seq_len(n)`
  in the internal validation and spatial-density loops so a zero count
  iterates zero times instead of running backwards.

- **Silent-skip → warning.**
  [`mysterycall_summarize_demographics()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_summarize_demographics.md)
  now warns when a *supplied* `female_col` / `setting_col` is not found
  in the data (previously it silently returned `NA`, indistinguishable
  from “not requested”).

- **Input validation.**
  [`mysterycall_wait_time_by_group()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_wait_time_by_group.md)
  now asserts the outcome column is numeric before computing
  medians/quantiles.

- **Optional-dependency guards.**
  [`mysterycall_clean_phase1()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_phase1.md)
  and
  [`mysterycall_verify_artifact()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_artifact.md)
  now include `digest` (and, for the former, `jsonlite`) in their
  up-front [`requireNamespace()`](https://rdrr.io/r/base/ns-load.html)
  checks — those packages are used unconditionally to build the
  provenance hash, so a missing one now yields the friendly install
  message instead of a cryptic error mid-run.

- **Defensive p-value fallback.**
  [`mysterycall_lmm()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_lmm.md)
  had a dead `if … else "t value"` branch; it now falls back to `NULL`
  with a downstream guard, returning `NA` p-values rather than erroring
  if a model summary lacks the t-statistic column.

- **File output.**
  [`mysterycall_export_results_docx()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_export_results_docx.md)
  now creates the target directory if it does not exist, matching the
  other writers in the package.

### Consistency

- P-value formatting is now consistent across the package: a single
  internal formatter (`.mc_format_p()`) emits the spaced canonical
  `"< 0.001"` below threshold. Six functions that previously emitted the
  unspaced `"<0.001"` —
  [`mysterycall_nb_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_model.md),
  [`mysterycall_poisson_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_poisson_model.md),
  [`mysterycall_table1()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table1.md),
  [`mysterycall_disparities_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_disparities_table.md),
  [`mysterycall_overdispersion_test()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_overdispersion_test.md),
  and
  [`mysterycall_irr_to_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_irr_to_days.md)
  — now match the majority `"< 0.001"` form used everywhere else.
- P-value *prose* rendering is now consistent too. The package
  convention for in-sentence p-values is `"p < 0.001"` / `"p = 0.043"`
  (spaced, three decimals), as used by
  [`mysterycall_results_paragraph()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_results_paragraph.md),
  [`mysterycall_kaplan_meier()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_kaplan_meier.md),
  and others. Two outliers were brought in line:
  [`mysterycall_caller_drift()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_caller_drift.md)
  emitted the unspaced `"p<0.001"` / `"p=0.03"`, and the
  abstract-sentence builder emitted a spaced `"p < 0.001"` but an
  unspaced `"p=0.043"`.

### Dependencies

- Trimmed unused `Suggests`: removed `easyr`, `htmltools`, and `memoise`
  (no code in the package references them). Moved the dev-tools `covr`
  and `pkgdown` out of `Suggests` into `Config/Needs/coverage` and
  `Config/Needs/website` (they are installed explicitly by CI, not
  needed as runtime suggestions). Net: `Suggests` drops from 62 to 57
  packages, lightening `install.packages(dependencies = TRUE)`.

### Bug fixes

- [`mysterycall_run_analysis()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_run_analysis.md)
  now reconciles the phase-2 column-name contract with
  [`mysterycall_run_workflow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_run_workflow.md).
  The workflow renames incoming columns to short “standard” names
  (e.g. `reason_for_exclusions` → `exclusion_reasons`), while
  `run_analysis()` documents the long names as defaults — so piping the
  workflow’s output straight in used to *silently skip* the
  exclusion-dependent steps (the column simply “wasn’t found”).
  `run_analysis()` now resolves a documented column to its workflow
  alias when the documented name is absent (via a new internal
  `.mc_resolve_col()` helper), and applies the same tolerance to the QC
  physician-name column (`physician_information` / `physician_info`). An
  explicitly-set column still wins whenever it is present.
- Resolved a name collision between two internal
  [`.fmt_pvalue()`](https://mufflyt.github.io/mysterycall/reference/dot-fmt_pvalue.md)
  helpers: the Kaplan-Meier one (`"p = 0.043"` / `"p < 0.001"`, for plot
  annotation) sorted after and silently shadowed the disparities-table
  one, so
  [`mysterycall_disparities_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_disparities_table.md)
  was formatting its p-values with the KM helper’s `"p = "` prefix
  instead of the intended spaced canonical. The KM helper is now
  `.km_fmt_pvalue()`, leaving the disparities helper (which routes
  through `.mc_format_p()`) as the sole
  [`.fmt_pvalue()`](https://mufflyt.github.io/mysterycall/reference/dot-fmt_pvalue.md).
  Disparities-table p-values now read `"< 0.001"` / `"0.043"` as
  documented.
- [`mysterycall_run_analysis()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_run_analysis.md)
  no longer emits a deprecation warning on every run. Its
  `acceptance_rates` step now calls an internal worker
  (`.mc_insurance_acceptance_rates()`) instead of the deprecated
  [`mysterycall_insurance_acceptance_rates()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_insurance_acceptance_rates.md),
  with identical output. The public deprecated function is unchanged
  (still works and still warns for external callers).
- [`mysterycall_compare_waves()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_compare_waves.md)
  now returns an `iqr` (interquartile range) column for continuous
  outcomes, alongside the existing `q1` / `q3`, matching its documented
  headline statistics and the test expectations.
- Refreshed the
  [`mysterycall_overdispersion_sentence()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_overdispersion_sentence.md)
  test snapshot to match the graduated “Mild overdispersion” wording the
  function now emits.
- Added the 68 documented-but-unindexed topics (datasets,
  [`print()`](https://rdrr.io/r/base/print.html) /
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)
  methods, and additional exported functions) to the pkgdown reference
  index so
  [`pkgdown::build_site()`](https://pkgdown.r-lib.org/reference/build_site.html)
  no longer errors on missing topics.

### Error messages

- Bare [`stopifnot()`](https://rdrr.io/r/base/stopifnot.html) input
  checks across ~11 files now carry informative, named messages
  (e.g. `` "`data` must be a data frame" = is.data.frame(data) ``) so an
  invalid argument reports *what* was wrong instead of echoing the raw
  predicate. Covers
  [`mysterycall_caller_drift()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_caller_drift.md),
  [`mysterycall_wait_time_crossover()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_wait_time_crossover.md),
  [`mysterycall_call_productivity()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_call_productivity.md),
  [`mysterycall_caller_reliability()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_caller_reliability.md),
  [`mysterycall_compare_waves()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_compare_waves.md),
  `mysterycall_missingness_mcar()`,
  [`mysterycall_results_paragraph()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_results_paragraph.md),
  [`mysterycall_write_results_paragraph()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_write_results_paragraph.md),
  [`mysterycall_nb_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_power.md),
  [`mysterycall_geocode_address()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_geocode_address.md),
  and the `green_journal` helpers.

### Tests and internals

- Replaced 10 always-skipped “placeholder to register coverage” tests
  with real offline assertions. The relocated map/isochrone/HRR helpers
  ([`create_isochrones()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md),
  [`hrr()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md),
  [`map_create_base()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md),
  …) actually error with a pointer to the `mysterymaps` package — no
  network needed — and are now tested as such; the ACS fetchers are
  tested for their offline year/argument guards; and
  [`mysterycall_geocode_city_state()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_geocode_city_state.md)
  is tested against its bundled lookup table. Removed one placeholder
  for a `scrape_physicians` function that does not exist.
- Cleaned up a stale “KNOWN DEFECT (documented with FIXME)” header in
  `test-call-outcomes-robustness.R`: duplicate options within a call
  (`"a;a"`) already collapse to one everywhere (`mean_options_per_call`
  counts distinct options), and a test already pins that — the comment
  was describing a bug that no longer exists. Verified `calendar_days`
  is a documented *secondary* wait-time column (canonical is
  `business_days_until_appointment`), i.e. working as designed, not a
  defect.
- Enabled `Config/testthat/parallel: true` so the test suite runs across
  multiple cores in CI and locally.

### Packaging / CRAN-readiness

- Set `LazyDataCompression: xz` so the bundled datasets (notably the
  ~32k-row `city_state_to_lat_long` lookup) compress harder, trimming
  installed size.
- Marked seven internal p-value/estimate formatting helpers
  (`.fmt_abstract_pval`, `.fmt_slot_pval`, `.fmt_est_ci`,
  `.build_abstract_sentence`, `.fmt_impute_pval`, `.fmt_logistic_pval`,
  `.fmt_st_pval`) as `@noRd` and removed their stub man pages: they are
  unexported internals, so they no longer generate documentation objects
  with undocumented arguments. A full audit confirmed **no** `\usage`
  vs. formals (codoc) drift remains across the 597 help topics.

### Census geography vintage

The 2020 Census redrew tracts, block groups, and ZCTAs. Several paths
could cross that boundary and fail silently as `NA` rather than
erroring. All four are now closed.

- **Census benchmark and vintage are pinned package-wide** via the new
  internal constants `.MC_CENSUS_BENCHMARK` and `.MC_CENSUS_VINTAGE`
  (`Public_AR_Current` / `Census2020_Current`).
  [`mysterycall_geocode_address()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_geocode_address.md)
  previously defaulted to `vintage = "Current_Current"`, which tracks
  whatever the Bureau currently serves, while its documentation promised
  2020 GEOIDs. Both vintages return identical geography today, so
  results do not change; the pin makes the documented behavior a
  guarantee instead of a coincidence, and keeps the geocoder in step
  with the 2020-vintage bundled datasets.

- **Geography layers are now matched by substring, not exact name.** The
  geocoder renames layers between vintages – the ZCTA layer is
  `"Zip Code Tabulation Areas"` under `Census2020_Current` but
  `"2020 Census ZIP Code Tabulation Areas"` under `Current_Current`. The
  old exact-string lookup would have returned `NA` for every row after a
  rename, silently zeroing ADI and SVI. New internal helper
  [`.mc_geo_layer()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_geo_layer.md).

- **[`mysterycall_assign_area_covariates()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_assign_area_covariates.md)
  now warns** when the geocoder answers successfully but returns no ZCTA
  layer, which distinguishes a vintage or layer-name break from ordinary
  geocoding loss. Previously both looked like uniformly missing
  covariates.

- **ACS pulls warn when the requested year predates the bundled boundary
  vintage.**
  [`mysterycall_get_acs_adults_18_90()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_acs_adults_18_90.md),
  [`mysterycall_get_acs_women_18_90()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_acs_women_18_90.md),
  and
  [`mysterycall_get_payer_mix()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_payer_mix.md)
  accept years back to 2009/2012, but the bundled `adi_zcta`,
  `svi_zcta`, and `zcta_tract_xwalk` are 2020-vintage (2018–2022 ACS).
  Joining a pre-2022 pull at a boundary-sensitive geography to those
  datasets silently drops split, merged, or renumbered areas. Silence
  with `options(mysterycall.quiet_vintage = TRUE)` when the mismatch is
  intended. New internal helper
  [`.mc_check_acs_vintage()`](https://mufflyt.github.io/mysterycall/reference/dot-mc_check_acs_vintage.md).

### Documentation

- [`mysterycall_classify_ruca()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_classify_ruca.md)
  no longer claims a RUCA crosswalk is “bundled in this package” – none
  is, and the same help page already directed users to USDA ERS. Adds a
  vintage warning: 2010 RUCA files are keyed to 2010 tracts, which will
  not join cleanly to the 2020-vintage tract GEOIDs this package
  produces.

- `CITATION.cff` and `codemeta.json` reported version 1.4.0 while
  `DESCRIPTION` and `NEWS.md` were at 1.6.3.9000. Synced.

### New features

- [`mysterycall_census_female_population()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_census_female_population.md):
  fetch the **total female population** denominator by year (ACS table
  B01001, `B01001_026E`) via `tidycensus`, returning a year-named vector
  or `data.frame(year, population)` that plugs straight into the
  `population` argument of the density figures. Handles the missing ACS
  1-year 2020 table via `fill_2020` (substitute 5-year, skip, or error).
- New **“Subspecialist density per 100,000 women”** vignette walks the
  full path (counts + denominator → density → trend/infographic) with
  confidence intervals and provenance, and the three new functions are
  added to the pkgdown reference index.
- Both subspecialist-density figures now carry **detailed provenance**.
  Each records a structured `mysterycall_provenance` object — metric,
  computation, numerator/denominator descriptions and citations,
  denominator vintage, scale, year range, generating call, package
  version, data-access date, and creation timestamp — attached as
  `attr(figure, "provenance")` and printed by a
  `print.mysterycall_provenance` method. A source caption is drawn on
  the figure (auto-built from the citations, overridable or
  suppressible), and saving the image also writes provenance sidecars
  containing the full record plus the per-point value table: a
  human-readable `<output>.provenance.txt` and, when `jsonlite` is
  installed, a machine-readable `<output>.provenance.json` (schema
  `mysterycall/provenance`) for downstream pipelines. New arguments:
  `numerator_source`, `denominator_source` (defaulting to the Census ACS
  `B01001_026E` citation), `denominator_vintage`, `accessed`, `notes`,
  `caption`, `write_provenance`.
- [`mysterycall_subspecialist_trend()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_subspecialist_trend.md)
  gains a `trend_test` argument: fits a per-subspecialty log-linear
  regression of count on year with an offset of `log(population)`
  (Poisson or `"quasipoisson"`) and attaches the tidy result as
  `attr(p, "trend_test")` — annual rate ratio, confidence interval,
  percent change per year and over the span, and the year-term p-value.
  The statistics fold into the `.txt`/`.json` provenance sidecars, and
  (with `label_ends`) each line label shows the rate ratio per year and
  a significance star.
- [`mysterycall_subspecialist_trend()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_subspecialist_trend.md)
  gains a `conf_level` argument: when set (e.g. `0.95`) it computes an
  **exact Poisson confidence interval** for each rate (base R, no new
  dependency), draws it as a shaded band per subspecialty, and adds
  `density_low` / `density_high` to the returned `$data`. The interval
  method is recorded in the provenance.
- [`mysterycall_subspecialist_trend()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_subspecialist_trend.md):
  a multi-year density trend (one line per subspecialty) of
  **subspecialists per 100,000 women**, computed from **raw counts**
  (numerator) divided by the **total female population** (denominator).
  The density is derived from the inputs (`count / population * per`),
  never typed. Accepts counts as a long/wide data frame or a matrix, and
  the female- population denominator as a year-named vector, an ordered
  vector, or a data frame; the docs include the exact Census ACS
  `B01001_026E` call to fetch the denominators. Population figures are
  intentionally **not** bundled (they need to be a cited vintage).
  Returns a `ggplot` whose `$data` carries the computed density table.
- [`mysterycall_subspecialist_infographic()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_subspecialist_infographic.md):
  a workforce-density infographic (titled header bar over one
  accent-coloured panel per subspecialty), styled after the “clinicians
  per unit” figures, repurposed to show **subspecialists per 100,000
  women** at two time points. Defaults to the four ABOG OB-GYN
  subspecialties; takes the density values as `start`/`end` vectors or a
  `data` frame and derives the percent change from them (so the figure
  can never disagree with its own numbers). Returns a `ggplot` object
  and can save via `output_path`.
- [`mysterycall_strobe_flow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_flow.md)
  gains an `engine` argument. The default `engine = "ggplot2"` is
  unchanged. New `engine = "gmisc"` renders the *same* pipeline-derived
  counts with the Gmisc grid engine
  ([`Gmisc::boxGrob()`](https://rdrr.io/pkg/Gmisc/man/box.html) /
  [`Gmisc::connectGrob()`](https://rdrr.io/pkg/Gmisc/man/connect.html)),
  whose boxes auto-size to their text and whose connectors re-route
  automatically – so long per-code exclusion lists no longer overflow
  the fixed-coordinate ggplot2 layout. The count derivation
  ([`mysterycall_prepare_calls()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_prepare_calls.md)
  waterfall, exclusion summary, and the logistic/wait-time analytic
  samples) is shared by both engines, so the diagram cannot disagree
  with the models regardless of renderer. Gmisc is a `Suggests`-only
  dependency; the ggplot2 default needs nothing new. The gmisc engine
  returns a grid `gTree` and supports the same `output_path` saving
  (png/tiff/jpeg/pdf/svg, with raster format pairing).

### Consolidation and deprecation

- [`mysterycall_acceptance_rate_calc()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_acceptance_rate_calc.md)
  gains a `medicaid_screen_group` argument that restricts the
  `medicaid_accept_col` NA-screen to named insurance group(s) instead of
  applying it to all groups. This lets the general calculator reproduce
  the one behavior only the hardcoded two-group helper could – an
  asymmetric Medicaid-only screen, so a Medicaid-accept field that is
  `NA` on non-Medicaid rows no longer zeroes those groups’ rates.
- [`mysterycall_insurance_acceptance_rates()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_insurance_acceptance_rates.md)
  is **deprecated** in favor of
  `mysterycall_acceptance_rate_calc(medicaid_screen_group = "Medicaid")`,
  of which it is the two-group (Medicaid/BCBS) special case. It still
  works and keeps its exact manuscript paragraph.
- Added mutual `@seealso` links across the overlapping ZIP cleaners
  (`clean_zip` / `extract_zip5` / `normalize_zip5`), the wait-time
  summaries (`wait_time_by_group` / `wait_time_summary`), and the
  emmeans plotters (`plot_emmeans` / `plot_emmeans_interaction` /
  `plot_emmeans_full`) to clarify which to use.

### New functions

Generalized from the `isochrones` ENT access study (power/GLM) and the
original urogyn `mystery_shopper_data` study (data prep), which
hand-rolled them – filling the package’s missing power quadrants and
reusable field-cleaning helpers:

- [`mysterycall_adjusted_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_adjusted_power.md):
  Monte Carlo power for a covariate-adjusted negative-binomial GLMM with
  a **cluster ICC** – a rural (exposure) fixed effect, a subspecialty
  fixed effect, nuisance adjustment covariates, and a state-level random
  intercept whose SD is derived from a target ICC
  (`sigma = sqrt(ICC/(1-ICC) * 1/phi)`). Fills the gap left by the
  existing physician-clustered power tools, which cannot express a
  higher-level cluster as an ICC or adjust for confounders (`glmmTMB`).
- [`mysterycall_ttest_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_ttest_power.md):
  analytic two-group **continuous-outcome** power (Cohen’s d) with an
  unequal-allocation solver, for a study with a fixed natural exposure
  fraction (e.g. 15% rural). The package’s other analytic power tools
  are all count/binary (`pwr`).
- [`mysterycall_lm_interaction_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_lm_interaction_power.md):
  analytic Cohen’s f-squared power for each main effect and interaction
  of a saturated factorial model, at small/medium effect sizes (`pwr`).
- [`mysterycall_parse_duration()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_parse_duration.md):
  parse messy free-text call durations (`"1min 45 sec"`, `"1.5min"`,
  `"30sec"`, a bare number, `"O"`) to seconds or minutes – replaces the
  brittle per-study lookup table for hold-time and call-length fields.
- [`mysterycall_clean_zip()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_clean_zip.md):
  take the first ZIP when several are present, strip a ZIP+4 suffix, and
  left-pad to five digits (restoring leading zeros lost to numeric
  parsing).
- [`mysterycall_categorize_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_categorize_wait.md):
  bin a days-to-appointment vector into weekly categories plus a binary
  “\>N-week wait” threshold flag, standardizing the headline-outcome
  convention.
- [`mysterycall_link_physicians()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_link_physicians.md):
  probabilistic record linkage of two physician lists that share no key,
  via `fastLink` Jaro-Winkler name matching with optional blocking – for
  reconciling a called cohort against an external roster when there is
  no NPI (`fastLink`).

Generalized from the `labubu` mystery-caller study, which hand-rolled
them – design-integrity checks, a population-average sensitivity model,
and two matched figures that were previously inline in the study’s
analysis scripts:

- [`mysterycall_scenario_coverage()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_scenario_coverage.md):
  per-cluster scenario-coverage table for a matched multi-scenario audit
  – how many practices were reached under the full set of scenarios
  (complete) versus a partial set or a single scenario, plus a
  missing-count per scenario. A design-integrity guard, since an
  unmatched cluster key silently becomes a one-scenario singleton and
  deflates the paired denominator of
  [`mysterycall_paired_acceptance_mcnemar()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_paired_acceptance_mcnemar.md)
  /
  [`mysterycall_paired_wait_within_practice()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_paired_wait_within_practice.md).
  [`print()`](https://rdrr.io/r/base/print.html) and
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)
  methods.

- [`mysterycall_flag_near_duplicate_keys()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_flag_near_duplicate_keys.md):
  edit-distance (`adist`) near-duplicate detector over cluster keys –
  catches the mistyped grouping value (`"Womens"` vs. `"Women's"`) that
  [`mysterycall_check_duplicates()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_duplicates.md)
  cannot, because the strings differ. Flags a pair when its raw or
  length-normalized edit distance is within threshold; the safety net
  that keeps a typo from splitting one practice into two clusters.

- [`mysterycall_gee()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_gee.md):
  population-average GEE (`geepack`, exchangeable working correlation,
  robust SEs) as a marginal companion to the subject-specific
  [`mysterycall_logistic_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_logistic_model.md)
  GLMM – uses every record including the singletons and dyads a matched
  analysis drops. Returns an odds-ratio table with a complete-separation
  flag; [`print()`](https://rdrr.io/r/base/print.html) and
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)
  methods.

- [`mysterycall_plot_raincloud()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_plot_raincloud.md):
  violin + boxplot + jittered-points figure of a numeric outcome by
  group (the canonical skewed-wait-time-by-scenario plot).

- [`mysterycall_plot_paired_slope()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_plot_paired_slope.md):
  within-cluster slope plot – one line per practice across the scenarios
  it was called under – the visual companion to the matched paired
  analyses.

- [`mysterycall_hurdle_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_hurdle_wait.md):
  a two-part hurdle model for a mystery-caller wait time, generalized
  from the private-equity urogynecology audit. Fits a binary hurdle
  (appointment obtained yes/no) and a zero-truncated negative-binomial
  count model for the wait among obtained appointments, each with an
  optional practice random intercept so the clustered structure of an
  audit is respected – an advantage over `pscl::hurdle()`, which cannot
  cluster. The negative-binomial count part absorbs the skew and
  overdispersion that a normal-outcome selection (Heckman) model cannot;
  it assumes selection on observables, and any residual
  selection-on-unobservables concern is addressed with a sensitivity
  analysis
  ([`mysterycall_outcome_bounds()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_outcome_bounds.md)
  Manski bounds or
  [`mysterycall_leave_one_out()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_leave_one_out.md))
  rather than a Heckman correction. Returns odds-ratio and
  incidence-rate-ratio tables plus both fitted models, with
  [`print()`](https://rdrr.io/r/base/print.html) and
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)
  methods.

## mysterycall 1.6.3

### New functions

Reporting artifacts for supplementary digital content:

- [`mysterycall_crisp_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_crisp_checklist.md):
  a fillable simulated-patient (CRiSP-style) reporting checklist
  covering the covert-methodology items a generic STROBE checklist omits
  (justification of the covert method, caller recruitment and training,
  detection/contamination, ethics of deception, limitations of the
  method). Companion to
  [`mysterycall_strobe_checklist()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_checklist.md).
- [`mysterycall_model_equation()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_model_equation.md):
  render a fitted GLM(M) as a LaTeX equation (link-transformed outcome
  over the fixed-effect terms plus a random intercept), dependency-free
  – reads the family/link, terms, and grouping factor off the fit.
  Symbolic form by default (with a term legend) or with fitted
  coefficients substituted; wraps in `$$...$$` for R Markdown.

Case-control design tooling, generalized from a private-equity-ownership
mystery-caller study:

- [`mysterycall_build_matched_controls()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_build_matched_controls.md):
  builds a propensity-score-matched control cohort – fit a propensity
  model on treated units vs. a candidate pool, then greedily match each
  treated unit 1:1 to its nearest control on the propensity score,
  within an exact stratum (e.g. same state) and an optional geographic
  caliper, without replacement. Returns matched pairs, the matched rows
  from each arm, the propensity model, and a covariate-balance table.
  The “callable control” constraints (same state, short drive) are the
  ones audit teams actually impose and that off-the-shelf matchers do
  not express directly.
- [`mysterycall_geocode_city_state()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_geocode_city_state.md):
  look up latitude/longitude for a city + two-letter state against the
  bundled ~32,000-place table (no network, no API key) – enough to seed
  a distance caliper or QC how far apart matched practices sit. Supports
  a manual-override table for places the bundled data misses.
- [`mysterycall_normalize_org_name()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_normalize_org_name.md):
  normalize organization / practice names to a canonical join key
  (upper-case, expand `&`, drop apostrophes/periods and legal-entity
  suffixes like LLC/PC/PA, squish) so the same practice compares equal
  when matching a caller cohort against an external roster.

### Documentation

- New vignette **“Assembling supplementary digital content”**: generates
  a journal manuscript’s supplementary package from the fitted models
  and call log – model equations in LaTeX, the crude-vs-adjusted model
  table, disparity table, absolute-scale effect, literature comparison,
  a missing-data analysis, a per-caller evaluation, forest /
  cumulative-access figures at journal specification, an interactive
  Leaflet practice map and an ACOG-district choropleth, the STROBE
  **and** CRiSP reporting checklists, non-response bounds and
  leave-one-caller-out sensitivity analyses, and export to workbook /
  Word / CSV.
- New vignette **“Designing a matched-control mystery-caller audit”**:
  an end-to-end case-control workflow (geocode a roster, build a
  propensity-score-matched control cohort inside a geographic caliper,
  assemble the paired calling list, and analyse the completed audit with
  the matched McNemar and paired-wait tests), motivated by a
  private-equity-ownership study.
- New vignette **“A matched-pair mystery-caller analysis”**: a worked,
  end-to-end analysis on a simulated paired call log that exercises the
  tools added in 1.6.2 together – a clustering key, two data-integrity
  passes, the access cascade, non-response bounds, the cumulative-access
  curve, the matched McNemar and paired-wait comparisons, small-sample
  categorical and rank tests, outcome classification and guideline
  concordance, an adjusted model with a joint test and leave-one-out
  sensitivity, and simulation-based power.

## mysterycall 1.6.2

### New functions

Matched-pair within-practice analyses, generalized from the `labubu`
mystery-caller study (which hand-rolled them). The matched-pair design –
the same practice called under two scenarios (insurance types, caller
personas) – is the package’s core paradigm, but the package previously
offered only the unmatched GLMM; these add the matched comparison that
removes each practice’s baseline generosity:

- [`mysterycall_paired_acceptance_mcnemar()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_paired_acceptance_mcnemar.md):
  exact McNemar test on a binary acceptance outcome for each pairwise
  scenario contrast – discordant split, odds ratio, exact p-value, and
  the minimum detectable odds ratio at a chosen power (effective n is
  the discordant count, since only discordant practices carry
  information).
- [`mysterycall_paired_wait_within_practice()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_paired_wait_within_practice.md):
  the continuous analogue – pairs practices called under both scenarios,
  reports the mean within-practice wait difference with a paired-t CI,
  the paired t-test and Wilcoxon signed-rank p-values, and the minimum
  detectable difference in days.

(Scenario-stratified acceptance/wait summaries the same study also
produced are already covered by
[`mysterycall_acceptance_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_acceptance_rate.md)
and
[`mysterycall_wait_time_summary()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_wait_time_summary.md)
with `group_by = "scenario"`, so no new function was added for those.)

A third batch, generalized from `grace-ent`’s reviewer-response analyses
– model-robustness and non-response reporting helpers:

- [`mysterycall_outcome_bounds()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_outcome_bounds.md):
  Manski-style worst-case / best-case bounds on a proportion under
  non-response (assign every incomplete call first to failure, then to
  success, over the full sampling universe), alongside the complete-case
  rate with a Wilson CI. The assumption-free interval reviewers ask for
  so a headline offer/acceptance rate is not quietly conditioned on
  completed calls.
- [`mysterycall_joint_test()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_joint_test.md):
  joint likelihood-ratio test of a multi-level predictor (is
  subspecialty / caller / insurance significant *as a block*?),
  refitting without every term that involves the predictor. The
  statistic is computed from the log-likelihoods (`chi^2 = 2 dlogLik`,
  `df =` parameter-count difference), which sidesteps a real footgun –
  [`lme4::glmer`](https://rdrr.io/pkg/lme4/man/glmer.html) labels the
  LRT degrees-of-freedom column `"Df"` while `glmmTMB` labels it
  `"Chi Df"`, and reading the wrong one yields the total parameter count
  and a wrong p-value.
- [`mysterycall_leave_one_out()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_leave_one_out.md):
  leave-one-group-out refit sensitivity – drop each level of a grouping
  variable (e.g. each caller/site), refit, and tabulate how a target
  coefficient (and, optionally, a factor’s joint p) moves, to show an
  estimate does not hinge on any single group. Composes with
  [`mysterycall_joint_test()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_joint_test.md).

A second batch generalized from the downstream ENT study (`grace-ent`) –
clustering, single-contact time-to-appointment, and simulation-based
power for the two-part / population-marginal designs these studies
actually use:

- [`mysterycall_cluster_id()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_cluster_id.md):
  coalesce a random-intercept/grouping key from an ordered list of
  columns (e.g. CBSA -\> county FIPS), giving each still-missing row its
  own singleton cluster. Closes a footgun – the model fitters require a
  `random_intercept` column but the package previously gave you nothing
  to build one, and blank/`NA` keys silently collapse into one giant
  cluster and corrupt the random-effect variance.
- [`mysterycall_cumulative_access_curve()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_cumulative_access_curve.md):
  the empirical cumulative proportion of calls that had secured an
  appointment by business-day `t` – the correct primitive for a
  single-contact design, where
  [`mysterycall_kaplan_meier()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_kaplan_meier.md)’s
  right-censoring of non-offered calls implies follow-up the design does
  not have. Each curve plateaus at the share obtained within the horizon
  (the offer rate when every wait falls inside it). Optional step-curve
  figure.
- [`mysterycall_twopart_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_twopart_power.md):
  Monte Carlo power for the two-part outcome (offer as a Bernoulli on
  the full sample; wait as a negative binomial on the offered subset)
  that access audits universally have – reports the power for each part
  separately, since a single-outcome calculator understates the wait
  model’s sample (it runs on the offered subset). Depends only on
  `MASS`.
- [`mysterycall_marginal_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_marginal_power.md):
  Monte Carlo power for a post-stratification-weighted,
  population-marginal effect in a paired-call design (each subject
  called under two conditions; a stratum oversampled in the sample but
  reweighted to a target population mix). Reports power for the
  conditional interaction, the unweighted marginal effect, and the
  population-weighted marginal effect. Needs `glmmTMB` +
  `marginaleffects`.
- [`mysterycall_type_i_check()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_type_i_check.md)
  and
  [`mysterycall_find_mde()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_find_mde.md):
  generic companions to any simulation power function – a
  null-calibration self-check (observed type I rate + exact binomial
  CI + verdict) and a minimum-detectable-effect binary search over a
  user-supplied power function.

Generalized from analysis logic that the downstream ENT study
(`grace-ent`) had been hand-rolling in its own scripts, so every
mystery-caller study inherits it:

- [`mysterycall_access_cascade()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_access_cascade.md)
  (+
  [`mysterycall_cascade_stage()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_cascade_stage.md)):
  summarizes a sequence of access constructs across the call pathway
  (reached a live office -\> accepting new patients -\> sees the
  presented complaint -\> appointment offered -\> with whom) as a tidy
  count / denominator / percent table with Wilson confidence intervals,
  plus an optional funnel figure. Denominators may be the full analytic
  sample (`"total"`), a strictly nested previous stage (`"previous"`),
  another named stage (for “share of offers”-style sub-breakdowns), or a
  fixed number – so one call mixes a nested funnel with conditional
  sub-measures. Depends only on base R (+ `ggplot2` for the figure).

- [`mysterycall_reconcile_offer_outcome()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_reconcile_offer_outcome.md):
  finds and optionally fixes rows where a coarse binary “appointment
  offered” flag contradicts a granular disposition field, in both
  directions (flag understates vs. overstates the outcome), treating the
  granular outcome as authoritative and clearing dependent fields (wait
  time, appointment date) when a row flips to “not offered”. Fills a gap
  the `mysterycall_flag_*` family did not cover (they compare exclusion
  reason vs. wait time, never a summary boolean vs. a disposition).

- [`mysterycall_check_consistency()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_consistency.md)
  (+
  [`mysterycall_consistency_rule()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_consistency_rule.md)
  and
  [`mysterycall_default_consistency_rules()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_default_consistency_rules.md)):
  a declarative cross-field rule engine – the general form of the
  one-off `mysterycall_flag_*` checks. Runs a list of rules over a call
  log and returns a single priority-sorted correction worklist (flag /
  priority / description / action per flagged row). Ships a
  study-agnostic starter rule set (appointment date with no answered
  office, taking-new-patients with no appointment date, complete record
  with no call date, missing caller, and `WAIT_NO_OFFER` – a wait time
  recorded when no appointment was offered, the detector companion to
  [`mysterycall_reconcile_offer_outcome()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_reconcile_offer_outcome.md))
  whose column names are configurable and which no-op on logs missing
  those fields.

- [`mysterycall_export_gsheet_caller_list()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_export_gsheet_caller_list.md):
  writes a mystery-caller list in Google-Sheets import format
  (study-title row; name/phone/NPI/`<stage>` header; ordered by state
  with matched pairs kept adjacent; CRLF line endings and minimal
  quoting for clean spreadsheet round-tripping). Depends only on
  `readr`/`checkmate`. (Recovered from a stale feature branch and
  re-landed on current `main`.)

### Manuscript-output improvements

Fixes for issues previously worked around by editing package source or
post-processing in downstream study scripts – now parameters/functions
so every study inherits them:

- [`mysterycall_multi_model_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_multi_model_table.md)
  gains `cell_layout`. The default `"stacked"` keeps the p-value on a
  second line (correct for gt/HTML and the console print method);
  `"inline"` puts the whole cell on one line
  (`"1.45 (1.02-2.05), p=0.038"`) so the table renders correctly in a
  Markdown/pandoc **pipe table**, which cannot hold a multi-line cell
  (the embedded newline otherwise spilled every p-value onto its own
  row).
- [`mysterycall_kaplan_meier()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_kaplan_meier.md)
  gains `ylab` (was a hardcoded label). The default is now the
  plain-language `"Callers still awaiting an appointment (%)"`.
- [`mysterycall_forest_plot()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_forest_plot.md)
  and
  [`mysterycall_irr_plot()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_irr_plot.md)
  gain `show_significance_legend` (default `FALSE`). When `TRUE`, a
  single `"p < 0.05"` / `"n.s."` legend is drawn; the default keeps the
  current legend-free look.
- New
  [`mysterycall_region_labels()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_region_labels.md):
  one row per US state with its AAO-HNS (or ACOG / Census) region and an
  approximate centroid, ready to overlay on a state choropleth as a
  [`geom_text()`](https://ggplot2.tidyverse.org/reference/geom_text.html)
  layer. Dependency-free (base `state.center` +
  [`mysterycall_assign_region()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_assign_region.md)).

### Bug fixes

- Adversarial / semantic / boundary-value test suites for the
  concordance, categorical, and call-outcome modules (211 new tests)
  surfaced and fixed:
  - [`mysterycall_multiresponse_tabulate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_multiresponse_tabulate.md)
    now counts **distinct** options per call, so a call listing the same
    option twice no longer inflates `mean_options_per_call` (prevalence
    and co-occurrence already deduped).
  - [`mysterycall_concordance_kappa()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_concordance_kappa.md)
    now errors when the two rater frames have unequal row counts and no
    `call_id_col` (previously it silently recycled the shorter column
    and misreported `n`); it also validates that the item columns are
    present.
  - [`mysterycall_cmh_test()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_cmh_test.md)
    and
    [`mysterycall_ordinal_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_ordinal_model.md)
    now raise clear, actionable errors for degenerate inputs (a single
    stratum; a fewer-than-3 level outcome) instead of leaking the
    underlying `mantelhaen.test` / `polr` messages.

### New functions

- **Multi-category / multi-response call outcomes**
  (`R/call_outcomes.R`), the third roadmap item, turning the binary “did
  they book?” into the graded, multi-state outcomes these audits
  actually measured:
  - [`mysterycall_multiresponse_tabulate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_multiresponse_tabulate.md)
    summarises a “check-all-that-apply” outcome (e.g. the set of pain
    options a clinic offers): per-option prevalence with Wilson
    intervals, an option co-occurrence matrix, and options-per-call
    summaries, optionally by group. Non-responding calls (`NA`) are
    excluded from denominators; a call that responded but named nothing
    still counts.
  - [`mysterycall_classify_call_outcome()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_classify_call_outcome.md)
    maps raw/free-text dispositions to a standard call-outcome taxonomy
    (appointment offered, declined, insurance-verification / referral /
    records required, new-patient restriction, phone gatekeeping, not
    reached) via an overridable keyword map.
  - [`mysterycall_outcome_gradient()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_outcome_gradient.md)
    summarises an ordered multi-category outcome (an access tier, a
    triage disposition) with per-level Wilson intervals and cumulative
    proportions.
  - [`mysterycall_ordinal_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_ordinal_model.md)
    fits a proportional-odds model (via
    [`MASS::polr`](https://rdrr.io/pkg/MASS/man/polr.html)) for a graded
    ordinal outcome, returning odds ratios with Wald intervals and
    p-values.
- **Small-sample categorical statistics toolkit** (`R/categorical.R`),
  the second roadmap item from the audit-study synthesis. A
  dependency-free layer for the contingency-table designs these studies
  actually use, where the GLMM core is overkill:
  - [`mysterycall_test_categorical()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_test_categorical.md)
    cross-tabulates two variables and tests association, auto-selecting
    between Pearson’s chi-squared and an exact test (Fisher, or
    Fisher-Freeman-Halton for larger tables) by expected cell counts,
    reports Cramer’s V, and can add Benjamini-Hochberg-adjusted post-hoc
    pairwise proportion comparisons for a binary outcome.
  - [`mysterycall_cmh_test()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_cmh_test.md)
    runs a Cochran-Mantel-Haenszel test across a matching stratum
    (within-unit / paired persona designs), with the common odds ratio
    for the 2x2xK case.
  - [`mysterycall_prevalence_ci()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_prevalence_ci.md)
    gives per-category prevalences with Wilson, Clopper-Pearson, or Wald
    intervals, optionally within a grouping variable.
  - [`mysterycall_compare_ranks()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_compare_ranks.md)
    runs Kruskal-Wallis / Mann-Whitney with an effect size and per-group
    medians (IQR) for skewed numeric outcomes.
- **Guideline-concordance scoring engine** (`R/concordance.R`),
  scaffolded from a synthesis of eight mystery-caller audit studies.
  Scores what staff *said* or *did* against a reference standard at the
  item level, then rolls up to call- and study-level summaries:
  - [`mysterycall_concordance_rubric()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_concordance_rubric.md)
    builds the reference standard from four item types — `binary`,
    `expected_present`, `reference_match` (per-row gold standard), and
    `evidence_tier` (named options scored against a date-versioned
    lookup).
  - [`mysterycall_score_concordance()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_score_concordance.md)
    returns per-item concordance rates with Wilson CIs, per-call
    composite scores, an overall summary, and an optional per-group
    breakdown. Item denominators track applicability separately from the
    call count, so within-encounter conversation exits are handled
    natively.
  - [`mysterycall_concordance_kappa()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_concordance_kappa.md)
    computes per-item Cohen’s kappa and percent agreement across two
    raters.
  - [`mysterycall_concordance_sentence()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_concordance_sentence.md)
    emits numbers-locked manuscript prose (overall composite or per
    item), in the existing prose-builder family.

## mysterycall 1.6.1

### Improvements

- [`mysterycall_kaplan_meier()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_kaplan_meier.md)
  figure polish:
  - New `legend_title` argument. The legend title now defaults to a
    prettified `group_col` (e.g. `"sub4"` -\> `"Sub4"`,
    `"insurance_type"` -\> `"Insurance Type"`) instead of the raw
    variable name; pass an explicit string
    (`legend_title = "Subspecialty"`) or `""` to drop it.
  - Empty factor levels in `group_col` are now dropped
    ([`droplevels()`](https://rdrr.io/r/base/droplevels.html)). An
    unused level previously desynced
    [`nlevels()`](https://rdrr.io/r/base/nlevels.html) from the fitted
    strata, which surfaced as stray `-N` suffixes on the risk-table row
    labels (or a hard row-count error).
  - Tightened styling: risk-table columns align with the curve gridlines
    (shared breaks), the first group sits at the top of the risk table,
    the number-at- risk counts at day 0 are no longer clipped, the
    risk-table row labels are bold and colour-matched to the curves, and
    the legend renders on a single row with thicker keys.

### New functions

- [`mysterycall_get_direction()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_direction_words.md)
  and
  [`mysterycall_get_change_verb()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_direction_words.md):
  manuscript/ abstract helpers that pick a direction word
  (“higher”/“lower”, “increasing”/“decreasing”, etc.) from the **sign of
  the data**, so prose can never contradict the numbers it describes.
  Vectorized, NA-safe, with a `tol` no-change band and fully
  configurable words per subspecialty/table.

### Bug fixes

- `mysterycall_clean_phase1(duplicate_rows = FALSE)` no longer
  fabricates an `insurance` label by row-number parity (which made a
  physician’s insurance depend on alphabetical sort position). In
  non-paired mode the `insurance` column is now set to `NA` with a
  warning, so callers assign it from their own data. The default paired
  path (`duplicate_rows = TRUE`) is unchanged. (Bug 21)

### Documentation

- New vignette **“Writing the Results Section”**
  (`writing-results-section`): assembles a ready-to-paste manuscript
  Results narrative from the prose builders
  ([`mysterycall_results_paragraph()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_results_paragraph.md),
  [`mysterycall_write_results_paragraph()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_write_results_paragraph.md),
  [`mysterycall_irr_to_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_irr_to_days.md),
  [`mysterycall_wait_time_sentence()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_wait_time_sentence.md),
  [`mysterycall_get_direction()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_direction_words.md)
  /
  [`mysterycall_get_change_verb()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_direction_words.md)),
  with every direction word tied to the sign of the data so the prose
  can never contradict the tables. Runs on plain data frames, so it
  builds fast and needs no model fitting.

### Covariate reader hardening

- [`mysterycall_get_cms_enrollment()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_cms_enrollment.md)
  and
  [`mysterycall_get_hrsa_ahrf()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_hrsa_ahrf.md)
  now validate their input schema up front and fail with an explicit
  message that names the missing column(s)/table and what was actually
  found, instead of an opaque
  [`dplyr::select()`](https://dplyr.tidyverse.org/reference/select.html)
  or SQL error deep in the call. Both functions’ documentation now
  spells out the exact expected schema (`get_hrsa_ahrf` requires a
  preprocessed `ahrf_county_data` DuckDB table — the raw fixed-width
  AHRF is not read directly; CSV input is not supported).
- [`mysterycall_get_cms_enrollment()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_cms_enrollment.md)
  matches FIPS leading-zero-safe:
  [`read.csv()`](https://rdrr.io/r/utils/read.table.html) parses
  `"08031"` as the integer `8031`, so numeric FIPS (in the CSV and in
  the `county_fips` argument) are now left-padded to five characters
  before matching, and the returned `FIPS` column is a zero-padded
  string.
- Added offline, fixture-based tests (temp CSV / temp DuckDB) for
  [`mysterycall_get_cms_enrollment()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_cms_enrollment.md),
  [`mysterycall_get_hrsa_ahrf()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_hrsa_ahrf.md),
  and
  [`mysterycall_track_clinician_churn()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_track_clinician_churn.md).

### Source-audit bug fixes (wave 4)

- `city_state_to_lat_long` dataset now matches its documented schema:
  columns `city`, `state` (two-letter USPS abbreviation incl. DC/PR),
  `lat`, `long`. It previously shipped `state` full names plus
  `latitude`/`longitude`, so `$lat` / `$long` returned `NULL` and any
  two-letter-`state` join matched zero rows. The `data-raw/` build
  script now performs the rename + abbreviation.
- [`mysterycall_acceptance_waffle()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_acceptance_waffle.md)
  default `bcbs_label` corrected to the package-canonical
  `"Blue Cross/Blue Shield"` (no spaces); the old spaced default
  [`stop()`](https://rdrr.io/r/base/stop.html)ed with “No rows found” on
  canonical data.
- Removed a contradictory (always-FALSE) dead predicate in
  `data-raw/benchmark_name_parser.R`.

### Source-audit bug fixes (waves 1-3)

A full read of `R/` surfaced correctness bugs that fed wrong numbers
into data, models, and manuscript text. Fixed in this version (BUGS.md
[\#5](https://github.com/mufflyt/mysterycall/issues/5)-#20,
[\#22](https://github.com/mufflyt/mysterycall/issues/22)-#47):

- **Data integrity / joins:** missing NPIs no longer stringify to `"NA"`
  in the shared reader (`utils-io.R`) or
  [`clean_phase_1_results()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md),
  which had collapsed every missing-NPI row to a colliding `doctor_id`;
  `flag_repeat_physicians()` /
  [`save_quality_check_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md)
  now key duplicate detection on id only (not id + name);
  [`prepare_calls()`](https://mufflyt.github.io/mysterycall/reference/prepare_calls.md)
  no longer injects phantom all-NA rows in the `na_exclusions = "drop"`
  branch; `exclusion_summary()` reports an explicit `n_unrecognized`
  bucket instead of silently counting unknown reasons as included.

- **Statistics / models:** `nb_power()` and
  `sensitivity_both_insurance()` now treat the paired (within-physician)
  design as paired; `power_analysis()` no longer double-counts calls in
  the unpaired branch;
  [`model_mae_rmse()`](https://mufflyt.github.io/mysterycall/reference/model_mae_rmse.md)
  uses [`expm1()`](https://rdrr.io/r/base/Log.html) (not
  [`exp()`](https://rdrr.io/r/base/Log.html)) to invert `log1p`;
  `univariate_lmm_screen()` returns an additive `Estimate` (renamed from
  the meaningless exponentiated “IRR”); `interaction_screen()` bases
  significance on interaction terms only (not `min(p)` over main
  effects) and uses `<= alpha`; `lmm.R` builds Wald CIs with a t
  quantile matching the Satterthwaite p-value.

- **Reporting / plots:** `wait_time_sentence()` prints `< 0.001` instead
  of `0`; `write_results_paragraph()` only claims significance when a
  level clears alpha; `wait_time_crossover()` reports the correct group
  beyond the crossover; `irr_plot()` no longer permutes significance
  colors; `icc` prints the confidence level (not `n_boot`) in its CI
  label; `plot_emmeans_interaction()` handles Poisson
  (`type = "response"`);
  [`plot_effects()`](https://mufflyt.github.io/mysterycall/reference/plot_effects.md)
  respects `type`; `plot_disparities()` uses a proper
  difference-of-proportions CI; density/scatter plots keep same-day
  (0-day) appointments under `transform = "none"`.

- **Classifiers / parsers / data:** anchored country/brand substrings in
  `classify_medical_school()` and `classify_practice_setting()`
  (Indiana/New Mexico/Nova/Penn no longer misclassified);
  `parse_physician_name()` handles the documented “Last, First” format;
  NANP table adds PR 787 / GU 671 / VI 340; the `fips` dataset docs now
  match the shipped state table; hardcoded “including the District of
  Columbia” clauses are gated on DC actually being present.

  Note: BUGS.md [\#21](https://github.com/mufflyt/mysterycall/issues/21)
  (non-duplicate-mode insurance assignment) was left as-is; the proposed
  change conflicts with the package’s intended and tested
  insurance-assignment behavior and warrants a product decision.

### Bug fixes

- [`mysterycall_irr_to_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_irr_to_days.md):
  the narrative sentences no longer take
  [`abs()`](https://rdrr.io/r/base/MathFun.html) of the day-scale
  confidence-interval bounds. Signs are preserved, so a zero-crossing
  (non-significant) CI such as `[-6.5, +11.4]` is printed with its
  negative lower bound instead of being flipped to a spurious positive
  interval; interval-crossing estimates are now flagged “(difference not
  statistically significant)”.
- [`mysterycall_irr_to_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_irr_to_days.md)
  and
  [`mysterycall_results_paragraph()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_results_paragraph.md):
  report wording is parameterized via new `subject` (default
  `"callers"`) and, for
  [`mysterycall_irr_to_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_irr_to_days.md),
  `exposure_descriptor` (default `"insured"`) arguments. Set
  `exposure_descriptor = NULL` for non-insurance exposures so sentences
  read “Laryngology callers” rather than “Laryngology-insured callers”.
  Defaults preserve existing insurance-study output.
- [`mysterycall_overdispersion_test()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_overdispersion_test.md):
  documented (new “Mixed-effects caveat” section) that
  [`df.residual()`](https://rdrr.io/r/stats/df.residual.html) counts
  only fixed-effect parameters for GLMMs, so phi is an approximation
  there;
  [`DHARMa::testDispersion()`](https://rdrr.io/pkg/DHARMa/man/testDispersion.html)
  is recommended for a formal GLMM dispersion check. The NB/GLMM-aware
  interpretation branch (low residual phi is expected, not overfitting)
  is now shipped in the built package.

### New functions

#### Environment / market covariates

- mysterycall_get_payer_mix(): county payer mix from ACS S2701 +
  coverage-type tables (B27002/B27003/C27006/C27007/B27001) — Private /
  Public / Medicaid / Medicare / Uninsured shares with propagated 90%
  MOEs
- mysterycall_get_county_provider_counts(): distinct providers per
  county FIPS, with optional per-100k density and specialty breakdown
- mysterycall_summarize_county_enrollment(): aggregate county
  Medicare/Medicaid enrollment (e.g. from
  mysterycall_get_cms_enrollment()) into a Medicaid-to- Medicare ratio
  and DOJ/FTC-style access category
- mysterycall_add_medicaid_expansion(): join ACA Medicaid-expansion
  status by state, with an as-of-call-date flag that correctly
  classifies NC (2023-12-01) and SD (2023-07-01) calls made before those
  states expanded
- mysterycall_read_kff_hhi() / mysterycall_add_hhi(): KFF per-MSA
  market- concentration HHI as a covariate (hhi, hhi_k = hhi/1000,
  DOJ/FTC hhi_cat)

#### Covariate lookups (from consolidation / isochrones)

- mysterycall_medicaid_fee_index(): retrieve KFF state-level
  Medicaid-to-Medicare fee index ratios

- mysterycall_calculate_spatial_density(): compute local clinic
  concentration using vectorized Haversine distance

- mysterycall_model_zero_wait(): model same-day appointments (zero wait
  times) via binomial logistic regression

- mysterycall_compare_count_families(): compare Poisson, linear NB, and
  quadratic NB mixed models via AIC/BIC

- mysterycall_model_nonlinear(): fit natural cubic splines or polynomial
  terms for continuous predictors and plot curves

- mysterycall_calculate_hq_distance(): compute Haversine distance to
  private equity platform regional headquarters for instrumental
  variable analysis

- mysterycall_track_clinician_churn(): track longitudinal clinician
  staffing and annual churn rates at the practice level from NPPES
  history in DuckDB

- mysterycall_get_acs_female_insurance(): query Census API for female
  insurance enrollment percentages at the census tract level

- mysterycall_get_hrsa_ahrf(): retrieve county-level health resource and
  clinician metrics from HRSA AHRF

- mysterycall_get_cms_enrollment(): extract monthly Medicare/Medicaid
  enrollment from CMS reports

- mysterycall_run_analysis(): full 9-step pipeline orchestrator

- mysterycall_irr_table() / mysterycall_model_gt(): publication-ready gt
  tables

- mysterycall_dedup_by_insurance(): deduplicate by phone x insurance

- mysterycall_physicians_with_detail(): fetch full rows for flagged IDs

- mysterycall_descriptive_stats(): median / Q1 / Q3 with sentence

- mysterycall_distribution_summary(): modal category with sentence

- mysterycall_demographics_sentence(): prose from
  gender/specialty/credential distributions

- mysterycall_wait_time_by_group(): grouped median / IQR table

- mysterycall_wait_time_sentence(): Poisson p-values woven into prose

- mysterycall_insurance_wait_sentence(): Medicaid vs BCBS IRR paragraph

- mysterycall_scenario_summary(): call counts by scenario with sentence

- mysterycall_sensitivity_both_insurance(): paired-insurance sensitivity
  analysis

- mysterycall_univariate_lmm_screen(): LMM univariate predictor screen
  with IRR

- mysterycall_interaction_screen(): pairwise interaction LMM screen with
  AIC

- mysterycall_univariate_poisson_screen(): simple GLM Poisson predictor
  screen

- mysterycall_r2_sentence(): marginal / conditional R² prose

- mysterycall_random_effect_variance(): ICC + VarCorr table with
  interpretation

- mysterycall_overdispersion_sentence(): Pearson phi dispersion test
  with tiers

- mysterycall_clean_medicaid_col(): recode Medicaid acceptance to 0/1

- mysterycall_facet_histogram(): faceted histogram with stats annotation

- mysterycall_log_histogram(): log-scale faceted histogram

- mysterycall_simple_poisson(): simple Poisson GLM with IRR table and
  manuscript sentence

- mysterycall_flag_repeat_physicians(): QC flag for repeated physician
  entries

- mysterycall_flag_exclusion_discrepancy(): QC flag for excluded rows
  with wait times

- mysterycall_flag_excluded_with_appointments(): QC flag for excluded
  rows with days \> 0

- mysterycall_flag_included_na_appointments(): QC flag for included rows
  with NA days

- mysterycall_sample_demographics(): physician sample summary with
  sentence

- mysterycall_insurance_acceptance_rates(): Medicaid vs BCBS acceptance
  rate computation

### Improvements

- Lme4 singular-fit warnings suppressed in lmm/interaction/r2/randeff
  functions
- NA rows pre-filtered in histogram functions before ggplot construction
- p_adjust_method parameter added to univariate_lmm_screen,
  univariate_poisson_screen, interaction_screen
- Input validation standardised with checkmate across all new functions

### Vignettes

- “Mystery Caller Workflow” vignette added: end-to-end 12-section
  walkthrough

## mysterycall 1.6.0

Released 2026-06-25.

### ✨ New functions

- **[`mysterycall_predict_appointment()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_predict_appointment.md)**
  — generates predicted appointment- acceptance probabilities (plus
  optional delta-method 95% CIs) for new patient or practice profiles
  from a fitted `mysterycall_logistic_model` object. Population-level
  predictions (`re.form = NA`) are the default, appropriate for new
  practices unseen during model training.

- **[`mysterycall_enrich_npi()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_enrich_npi.md)**
  — end-to-end NPI enrichment pipeline: validates NPIs, looks up
  clinician data, genderizes first names, classifies practice setting,
  and assigns ACOG/census regions. Returns a deduplicated data frame.

- **[`mysterycall_parse_redcap_labels()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_parse_redcap_labels.md)**
  — parses REDCap data-dictionary choice labels into tidy `data.frame`s
  matching scenario × insurance × NPI patterns used in mystery-caller
  study designs.

- **[`mysterycall_calendar_sensitivity()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_calendar_sensitivity.md)**
  — side-by-side comparison of wait-time LMMs fit on calendar days
  vs. business days, reporting coefficient deltas and flagging results
  that differ meaningfully between the two timescales.

- **`medicaid_expansion`** data object — 51-row KFF-sourced dataset
  recording each state’s Medicaid expansion status (adopted / not
  adopted) for use in stratified analyses.

### ✨ Improvements

- **broom-compatible
  [`tidy()`](https://generics.r-lib.org/reference/tidy.html) methods**
  added for `mysterycall_lmm`, `mysterycall_logistic_model`, and
  `mysterycall_poisson_model` result objects via the `generics` package
  (now in `Imports`).

- **[`mysterycall_lmm()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_lmm.md)**
  — auto log-transform now reports geometric-mean ratios (GMR) with
  confidence intervals alongside the standard coefficient table.

- **`assign_region()`** — factor inputs are now silently coerced to
  character rather than erroring; non-character, non-factor input gives
  a clear error.

- **[`mysterycall_get_clinician_data()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_clinician_data.md)**
  — duplicate columns are dropped before column-binding to prevent
  `cbind` errors when API responses overlap with base data frame
  columns.

- **`caller_reliability()`** — emits a
  [`warning()`](https://rdrr.io/r/base/warning.html) (not an error) when
  fewer than 30 complete pairs are found, noting that ICC and kappa
  estimates are unreliable at small *n*.

- **[`mysterycall_table1()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_table1.md)**
  — gains an
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) S3
  method so results can be piped directly into `flextable` or
  [`knitr::kable()`](https://rdrr.io/pkg/knitr/man/kable.html).

- **`bizdays` fallback** —
  [`mysterycall_business_days()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_business_days.md)
  now falls back to calendar days with a
  [`message()`](https://rdrr.io/r/base/message.html) instead of
  [`stop()`](https://rdrr.io/r/base/stop.html)-ing when the `bizdays`
  package is not installed.

### 🐛 Bug fixes

- Fixed a namespace-locking bug in the test suite: 37 test files were
  calling
  [`library(mysterycall)`](https://mufflyt.github.io/mysterycall/)
  inside `devtools::test()`, which locked the package namespace and
  silently broke all subsequent `with_mocked_bindings()` calls. All such
  calls have been removed.

- Fixed 11-digit NPI generation in regression-match-rate mocks when *n*
  \> 10 (changed from `paste0("123456789", 0:(n-1))` to
  `sprintf("1%09d", seq_len(n))`).

- Corrected ACOG district for Texas: District XI (not VII).

------------------------------------------------------------------------

## mysterycall 1.5.0

Released 2026-06-15.

### ✨ New functions

- **[`mysterycall_prepare_calls()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_prepare_calls.md)**
  — merges phase-1 provider list with REDCap wave schedule, assigns
  callers, and exports call sheets ready for upload.

- **[`mysterycall_strobe_flow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_strobe_flow.md)**
  — generates a STROBE-compliant participant flow diagram (DiagrammeR /
  Graphviz) from a named list of screening counts.

- **[`mysterycall_logistic_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_logistic_model.md)**
  — fits a mixed-effects logistic regression for binary outcomes (e.g.,
  appointment offered yes/no), returns odds ratios, CIs, and a
  publication-ready OR table.

- **[`mysterycall_forest_plot()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_forest_plot.md)**
  — renders a forest plot from any
  [`tidy()`](https://generics.r-lib.org/reference/tidy.html)- compatible
  model object, with optional reference-line and faceting by outcome
  variable.

- **[`mysterycall_auto_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_auto_model.md)**
  — selects the best GLMM family (Poisson, negative-binomial,
  zero-inflated) by AIC/BIC and overdispersion diagnostics, with an
  optional linear mixed-model evaluation step.

### ✨ Improvements

- [`mysterycall_auto_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_auto_model.md)
  gained an LMM evaluation step that fits a log-transformed LMM as an
  additional candidate and includes it in the AIC comparison table.

- Comprehensive adversarial + semantic test suite for
  `mysterycall_auto_model` (52 passing tests, 1 skip).

------------------------------------------------------------------------

## mysterycall 1.4.0

Released 2026-06-02.

### 💥 Breaking changes

- **Data objects renamed to snake_case** to align with package style:

  - `cityStateToLatLong` → `city_state_to_lat_long`
  - `ACOG_Districts` → `acog_districts` Update code that referenced
    these objects directly. The .rda files in `data/` were renamed
    accordingly.

- **Many internal helpers removed from the public API.** 79 functions
  were demoted from exported to internal as part of rOpenSci submission
  prep — logging helpers (`mysterycall_log_*`), progress-bar primitives
  (`mysterycall_progress_*`, `mysterycall_multi_*`,
  `mysterycall_spinner_*`), address-normalizer field helpers (now
  wrapped by
  [`mysterycall_normalize_address_df()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_normalize_address_df.md)),
  sanity-check internals, and unprefixed deprecation shims. Total
  exports dropped from 230 to 152. If your code used any of these,
  switch to a `mysterycall:::name()` call or refactor to use the
  higher-level wrappers.

- **`provider` package dependency removed.** The optional GitHub-only
  `provider` package is no longer listed in `Suggests`.
  [`mysterycall_get_clinician_data()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_get_clinician_data.md)
  still detects it dynamically if installed.

### ✨ Improvements

- **CRAN-readiness fixes.** `R CMD check --as-cran` now passes with zero
  errors, zero warnings, and only the standard “New submission” NOTE.
  Highlights:

  - Stripped `install.packages('X')` instructions from ~70 error
    messages.
  - Replaced
    [`ggforce::geom_circle`](https://ggforce.data-imaginist.com/reference/geom_circle.html)
    in
    [`mysterycall_plot_source_venn()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_plot_source_venn.md)
    with a base-ggplot2 `geom_polygon` implementation (no `ggforce`
    dep).
  - Replaced
    [`tigris::fips_codes`](https://rdrr.io/pkg/tigris/man/fips_codes.html)
    example with a hardcoded vector (no `tigris` dep).
  - Fixed 301/404 URLs (HERE developer portal, ACGME, USDA ERS).
  - Soft-fail in
    [`mysterycall_preflight_check()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_preflight_check.md)
    when optional Suggests are missing.
  - Vignettes guard chunks that use Suggests-only deps with
    [`requireNamespace()`](https://rdrr.io/r/base/ns-load.html).

- **rOpenSci alignment.** R/ filenames lowercased (`ACOG_Districts.R`,
  `Splitting_dataframe_to_send_to_callers.R`, `cityStateToLatLong.R`,
  `states_where_physicians_were_NOT_contacted.R` → snake_case
  equivalents). All 12 publication/green-journal theme and palette
  functions now carry the `mysterycall_` prefix (e.g.,
  [`mysterycall_theme_green_journal()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_theme_green_journal.md),
  [`mysterycall_palette_publication()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_palette_green_journal.md)).

- **Suggests dependency reduction.** Dropped four unused packages
  (`imager`, `leaflet.extras`, `tmap`, `tigris`) plus `ggforce`.
  Suggests count: 48 → 43.

- **Documentation hygiene.** `devtools::document()` now runs cleanly;
  data documentation converted from the trailing-string-literal pattern
  to the universal `@name + NULL` pattern. New tests added for
  `R/academic_indicators.R` and `R/audit-verify.R`. ORCID and R-version
  badges added to README and pkgdown index.

## mysterycall 1.3.0

Released 2026-05-08.

### 💥 Breaking changes (with backward compatibility)

- Package renamed from `mysterycall` to `mysterycall`.
  [`library(mysterycall)`](https://mufflyt.github.io/mysterycall/) will
  no longer work; use
  [`library(mysterycall)`](https://mufflyt.github.io/mysterycall/).
- All 100 exported functions now carry the `mysterycall_` prefix (e.g.,
  `mysterycall_geocode()`,
  [`mysterycall_search_and_process_npi()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_search_and_process_npi.md)).
  The previous `mysterycall_` prefix names are retained as deprecated
  shims that emit a warning and forward to the new name. The even-older
  unprefixed names (e.g.,
  [`check_normality()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md))
  continue to work as double-deprecated shims.

### ✨ New functions

**Data quality and validation**

- [`mysterycall_validate_phone()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_phone.md)
  — validates US phone numbers against NANP structural rules (NPA/NXX
  first-digit constraints, N11 service codes) and optionally checks that
  the area code belongs to the provider’s reported practice state via a
  bundled lookup table. Returns a tidy data frame with
  `phone_e164_valid`, `phone_npa`, `phone_state_from_npa`,
  `phone_area_code_matches_state`, and `phone_validity_flag` columns.
  Fully vectorised; lookup table is lazy-loaded and cached per session.

- [`mysterycall_parse_physician_name()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_parse_physician_name.md)
  — converts free-text physician name strings (board certification data,
  NPPES, CMS sources) into structured first / middle / last / suffix /
  title fields with confidence scoring (`high` / `medium` / `low`) and
  warning flags. Handles DO credential vs. Vietnamese surname
  disambiguation (`"Robert Smith DO"` → suffix `"DO"`; `"Linda Do"` →
  last name `"Do"`), three-part comma format (`"Smith, John, Jr."`),
  hyphenated names, and name particles.

- [`mysterycall_validate_parsed_names()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_parsed_names.md)
  — extends parse output with quality flags: `has_first`, `has_last`,
  `is_valid`, `last_is_credential`, `last_is_suffix`, `last_too_short`,
  `middle_has_particle`, `quality_issue`.

- [`mysterycall_format_physician_name()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_format_physician_name.md)
  — reassembles parsed components into `"last_first"`, `"first_last"`,
  or `"formal"` display strings; vectorised.

- [`mysterycall_test_name_parser()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_test_name_parser.md)
  — runs a 13-case edge-case accuracy suite and prints a per-case report
  to the console. An extended 30-case benchmark corpus is available in
  `inst/extdata/name_benchmark_corpus.csv`; the evaluation script is in
  `data-raw/benchmark_name_parser.R`.

**Safe join wrappers**

- [`mysterycall_safe_left_join()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_safe_left_join.md)
  — wraps
  [`dplyr::left_join()`](https://dplyr.tidyverse.org/reference/mutate-joins.html)
  with key-type harmonisation, right-side uniqueness assertion, coverage
  threshold enforcement (`min_coverage`, default 0.98),
  row-multiplication guard (`max_duplication`, default 1.02×), and
  optional CSV audit report.

- [`mysterycall_safe_inner_join()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_safe_inner_join.md)
  — wraps
  [`dplyr::inner_join()`](https://dplyr.tidyverse.org/reference/mutate-joins.html)
  with the same guards; default `min_coverage = 0.90`.

- [`mysterycall_safe_semi_join()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_safe_semi_join.md)
  — wraps
  [`dplyr::semi_join()`](https://dplyr.tidyverse.org/reference/filter-joins.html)
  with a keep-rate threshold; default `min_coverage = 0.50`.

- [`mysterycall_safe_anti_join()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_safe_anti_join.md)
  — wraps
  [`dplyr::anti_join()`](https://dplyr.tidyverse.org/reference/filter-joins.html)
  with an over-exclusion cap (`max_matched`, default 1.0).

- [`mysterycall_assert_unique_keys()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_assert_unique_keys.md)
  — asserts that specified columns form a unique key; optionally
  deduplicates (first row kept) instead of erroring.

**Package infrastructure**

- `humaniformat` moved from `Suggests` → `Imports`; the runtime
  [`requireNamespace()`](https://rdrr.io/r/base/ns-load.html) guard has
  been removed.
- 119 new `test_that` blocks across three new test files
  (`test-validate-phone.R`, `test-parse-physician-name.R`,
  `test-join-safety.R`).
- Five new vignettes: `data-quality`, `statistical-analysis`,
  `provider-classification`, `workflow-orchestration`,
  `table-generation`.
- `CITATION.cff` updated with full abstract, keywords, and affiliation.
- `CONTRIBUTING.md` expanded to a full developer guide.

### ✅ rOpenSci compliance

- Replaced all 34 `\dontrun{}` blocks with `@examplesIf interactive()`.
- Replaced 18 live [`print()`](https://rdrr.io/r/base/print.html) calls
  with [`message()`](https://rdrr.io/r/base/message.html) or
  [`invisible()`](https://rdrr.io/r/base/invisible.html).
- Moved `sf` from `Imports` to `Suggests`; added
  [`requireNamespace()`](https://rdrr.io/r/base/ns-load.html) guards in
  8 geospatial functions to avoid forcing GDAL/GEOS/PROJ on all users.
- Bumped minimum R version from 3.5.0 to 4.1.0.
- Removed duplicate `Maintainer:` field from `DESCRIPTION`.
- Added GitHub issue/PR templates and `repostatus.org` badge.

------------------------------------------------------------------------

## mysterycall 1.2.2

Released 2026-05-04.

### 🐛 Bug fixes

- [`library(mysterycall)`](https://mufflyt.github.io/mysterycall/) no
  longer crashes R or causes system memory exhaustion. Seven heavy
  packages (`ggmap`, `ggspatial`, `hereR`, `leaflet`, `leaflet.extras`,
  `lme4`, `censusapi`) were moved from `Imports` to `Suggests` so their
  compiled spatial libraries (GDAL, GEOS, PROJ) are loaded **only when
  the relevant function is first called**, not on package attach. Two
  packages declared in `Imports` but never called (`tigris`, `effects`)
  were removed entirely.

- [`create_isochrones()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md)
  no longer accumulates memoized results in RAM indefinitely. The
  internal memoization object is now exposed through
  `mysterycall_clear_isochrone_cache()`. Call it after processing a
  large batch to reclaim memory.

- [`create_isochrones_for_dataframe()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md)
  and
  [`create_individual_isochrone_plots()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md)
  previously called
  [`beepr::beep()`](https://rdrr.io/pkg/beepr/man/beep.html)
  unconditionally even though `beepr` is a suggested package. Both calls
  are now guarded with
  [`requireNamespace()`](https://rdrr.io/r/base/ns-load.html).

### ✨ New features

- [`mysterycall_search_taxonomy()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_search_taxonomy.md)
  gains three new arguments:
  - **`states`** — loops over each state and deduplicates on NPI,
    bypassing the NPI API’s hard 1,200-record-per-query cap. Pass all 50
    state abbreviations to perform a complete national search.
  - **`city`** — optional city filter passed directly to
    [`npi::npi_search()`](https://docs.ropensci.org/npi/reference/npi_search.html).
  - **`limit`** — controls records per API call (max 1,200).
- All mapping and geospatial functions now emit a clear
  [`stop()`](https://rdrr.io/r/base/stop.html) message with the exact
  [`install.packages()`](https://rdrr.io/r/utils/install.packages.html)
  command if a required optional package is not installed.

------------------------------------------------------------------------

## mysterycall 1.2.1

Released 2025-10-23.

### 📝 Documentation

- Released to align all metadata artifacts with the package website and
  codemeta specification.
- Introduced an **Imotive News & Changelog** vignette centralizing
  release notes.
- Documented how
  [`mysterycall_run_workflow()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_run_workflow.md)
  coordinates roster creation, validation, call preparation, and QA for
  Imotive projects.

### ✨ New features

- [`mysterycall_not_contacted_states()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_not_contacted_states.md)
  now ignores rows without affirmative contact outcomes and reports the
  number of unique physicians reached.

### 🗑️ Deprecated

- [`search_npi()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md)
  → use
  [`mysterycall_search_and_process_npi()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_search_and_process_npi.md)
- [`test_and_process_isochrones()`](https://mufflyt.github.io/mysterycall/reference/mysterycall-deprecated.md)
  → use `mysterycall_isochrones_for_df()`
- `process_and_save_isochrones()` → use
  `mysterycall_isochrones_for_df()`

------------------------------------------------------------------------

## mysterycall 0.0.0.9000

### 🌱 Initial development

- Added `NEWS.md` to track changes.
- Verified R-CMD-check workflows on macOS, Windows, and Ubuntu.
- Moved `provider` to `Suggests`; added runtime checks throughout.
- Refactored
  [`mysterycall_genderize()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_genderize.md)
  to use the Genderize.io API, removing the dependency on the non-CRAN
  `genderdata` package.
- Added `mysterycall_geocode()` to simplify geocoding lists of
  addresses.
- Added vignette skeleton on aggregating provider data.
