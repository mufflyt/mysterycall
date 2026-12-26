# Changelog

## mysterycall 1.7.1.9000 (development version)

### Fielding and analysis guards (lessons from a matched-pair audit)

Each closes a gap that damaged, or nearly damaged, a completed study.
All are additive.

- New
  [`mysterycall_protocol_deviations()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_protocol_deviations.md):
  for a two-call crossover audit, flags per call whether the arm called
  first was the arm assigned to go first, same-day calls, calls closer
  together than the minimum gap, a missing call time, a missing caller,
  and calls outside the calling window, and returns a ledger by arm and
  group. Run it during fielding. In the study it comes from, the
  randomised order was never followed and that was found only at
  analysis.
- New
  [`mysterycall_eligible_pairs()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_eligible_pairs.md):
  the pairs in which every member is eligible, decided on the complete
  data. `rows_per_pair` is required, so data from which calls have
  already been excluded are refused; decided afterwards, a pair whose
  ineligible member has no surviving row is let in (181 pairs admitted
  where the plan declared 156).
- New
  [`mysterycall_apply_adjudication()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_apply_adjudication.md):
  retires a duplicate record or excludes a call only on a signed ledger
  entry (reason, name, date), keeps the original exclusion code, and
  refuses an unresolved duplicate or an unsigned entry. It never chooses
  between records.
- New
  [`mysterycall_check_seeds()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_seeds.md):
  scans R, R Markdown and Quarto sources for random draws not covered by
  a seed (no seed in the file, a top-level draw before the seed, a test
  block without its own seed, a call to a function whose seed defaults
  to `NULL`). Text scan; runs nothing.

### Reporting safeguards

- New
  [`mysterycall_rate_table()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_rate_table.md):
  event rates in every cell of a two-way layout (for example, refusals
  by insurance and practice ownership) over ONE shared logical
  denominator, with a required plain-language `denominator_label` that
  is printed above the table. It refuses an unnamed denominator, an
  event outside the denominator, missing values inside it, and an empty
  cell. It closes the gap that
  [`mysterycall_two_arm_rate()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_two_arm_rate.md)
  leaves for more than two arms: a rate printed for one group beside
  “none” for another, with no denominator stated for the second.
  Additive; nothing existing changes.

### Phone-number validation

- New
  [`mysterycall_live_phone_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_live_phone_status.md):
  a live carrier line-status lookup through the RealPhoneValidation
  (RPV) Turbo API. Unlike
  [`mysterycall_no_longer_in_service()`](https://mufflyt.github.io/mysterycall/reference/mystercall_no_longer_in_service.md),
  which places a short Twilio call, this is a passive carrier query that
  **does not ring the telephone**, making it suitable for validating
  publicly listed physician-office numbers at roster scale without
  disturbing the practice. Vectorized over phone strings; it reduces
  each to 10 US digits, skips the API for anything not a valid 10-digit
  US number, and returns a tidy data frame with the raw `rpv_status`, a
  connected `TRUE`/`FALSE`/`NA` flag, mobile/landline line type,
  carrier, and error text. Inconclusive statuses (`unreachable`, `busy`,
  `unknown`) map to `NA` rather than `FALSE` and are preserved raw, so a
  billed-but-inconclusive lookup stays auditable. Token via the `token`
  argument or the `REALPHONEVALIDATION_TOKEN` environment variable; the
  endpoint is exposed as `base_url`. Tests are fully mocked and the one
  live test is opt-in (`MYSTERYCALL_RPV_LIVE_TEST`), so CI makes no real
  calls and consumes no paid lookup credits.
- New
  [`vignette("phone-live-status")`](https://mufflyt.github.io/mysterycall/articles/phone-live-status.md):
  appendix on the three phone-validation layers (syntax, live status,
  dialing), the RealPhoneValidation-vs-Telesign vendor comparison behind
  the choice, the status contract, and why an inconclusive lookup is
  treated as evidence of nothing.

### Continuous-integration safeguards

- New `.github/workflows/actionlint.yaml`: lints the GitHub Actions
  workflow files on any change to `.github/workflows/**`, catching
  undefined `needs:` jobs, bad runner labels, invalid expressions, and
  shellcheck bugs in `run:` blocks that a plain YAML parse misses.
  shellcheck severity is pinned to `warning` so real bugs gate the build
  while style-only nits do not.
- New `.github/workflows/nightly-watchdog.yaml`: an independent daily
  workflow that opens an issue if the nightly validation suite has not
  completed its expected jobs within a 48-hour window, so a silently
  skipped nightly is detectable even when the workflow reports success.

## mysterycall 1.7.1

### What changes numerically, and when

- Nothing changes when every fit converges: estimates, intervals,
  p-values and power are identical to 1.7.0.
- Power values change only where some simulated fits fail the validity
  check (optimizer code, positive-definite Hessian, finite and not
  separation-sized standard errors). Those fits used to count as
  successes; they now count as failed, and both definitions of power are
  reported with their denominators: over converged fits (`n_valid`) and
  counting failures as non-rejections (`n_sim`).
- [`mysterycall_twopart_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_twopart_power.md)
  counts a replicate as failed when
  [`MASS::glm.nb()`](https://rdrr.io/pkg/MASS/man/glm.nb.html) cannot
  estimate theta, which happens with near-Poisson waits and can be
  common there: 26 of 60 replicates at `phi = 50` in a synthetic check
  (wait power 0.824 over the 34 usable replicates, 0.467 counting
  failures as non-rejections), none at `phi = 1.7`. Read the
  failures-as-non-rejections value alongside the conditional one.
- Outside the power functions the numbers do not move; what changes is
  that a non-converged fit is now flagged or warned about instead of
  being returned as if it were sound. The one exception is the
  [`mysterycall_icc()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_icc.md)
  bootstrap interval, which now leaves out non-converged refits.

### Fit failures are no longer treated as successes

Several functions treated “glmmTMB did not throw an error” as a
successful fit. A fit whose optimizer stopped early, or whose Hessian is
not positive definite, still returns finite standard errors and
p-values, so nothing downstream noticed. One internal check now decides:
optimizer code 0, positive-definite Hessian, finite fixed-effect
standard errors, and no fixed-effect standard error above 100 on the
link scale (a separation signal). No model formula, family, estimand or
default changed; well-identified fits give the same numbers as before.

- [`mysterycall_hurdle_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_hurdle_wait.md)
  warns, naming the part (hurdle or count) and the reason, when a part
  did not converge or shows separation. The object gains `$convergence`
  and [`print()`](https://rdrr.io/r/base/print.html) shows a “NOT
  CONVERGED / UNRELIABLE” line for the affected part. It still returns
  an object.
- [`mysterycall_nb_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_power.md)
  counts a non-converged simulated fit as failed: excluded from the
  power numerator and denominator and counted in `n_failed`. It also
  returns `power_failures_as_nonrejections` (rejections / `n_sim`).
  [`mysterycall_power_curve()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_power_curve.md)
  carries both into `$data`. Power from designs with many non-converged
  fits will change, and the existing “more than 5% failed” warning now
  fires for them.
- [`mysterycall_adjusted_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_adjusted_power.md)
  and
  [`mysterycall_twopart_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_twopart_power.md)
  had the same defect (“a p-value exists” counted as a successful fit)
  and follow the same rule now.
  [`mysterycall_adjusted_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_adjusted_power.md)
  gains `n_valid` and `power_failures_as_nonrejections`; its mean and
  median standard error and mean log effect are over converged fits.
  [`mysterycall_twopart_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_twopart_power.md)
  checks both fits (IRLS convergence, the negative binomial theta
  iteration, standard errors), uses one denominator for `pow_offer` and
  `pow_wait` (replicates where both fits converged and both tests were
  computed), gains `n_valid`, `n_failed` and the two
  `_failures_as_nonrejections` columns, and warns when failures exceed
  5% of `n_sim`. With near-Poisson waits
  [`MASS::glm.nb()`](https://rdrr.io/pkg/MASS/man/glm.nb.html) often
  cannot estimate theta; those replicates now count as failed.
- Every simulation power function now returns the two definitions of
  power together with their denominators: power over converged fits with
  `n_valid`, power counting failed fits as non-rejections with `n_sim`,
  and `n_failed`
  ([`mysterycall_nb_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_nb_power.md),
  [`mysterycall_power_curve()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_power_curve.md),
  [`mysterycall_marginal_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_marginal_power.md),
  [`mysterycall_adjusted_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_adjusted_power.md),
  [`mysterycall_twopart_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_twopart_power.md)).
  The print methods show both.
- [`mysterycall_marginal_power()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_marginal_power.md):
  `convergence_rate` now reflects real convergence (it was 1 for every
  fit that did not error), all three power columns use the same
  denominator (usable fits), the table gains `n_failed`, and a warning
  is issued when failures exceed 5% of `n_sim`.
- [`mysterycall_icc()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_icc.md)
  warns when the supplied model did not converge, drops non-converged
  negative binomial bootstrap refits, and returns `n_boot_failed`.
- [`mysterycall_leave_one_out()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_leave_one_out.md):
  the `converged` column was hard-coded `TRUE` for every refit that did
  not error; for glmmTMB refits it now reports real convergence.
- [`mysterycall_model_metrics()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_model_metrics.md)
  and
  [`mysterycall_check_zero_inflation()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_check_zero_inflation.md)
  warn when the supplied model records `convergence$converged = FALSE`.
- [`mysterycall_auto_model()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_auto_model.md):
  the linear mixed model is no longer called defensible when it did not
  converge or is singular.
- Documentation: with `truncate_zero = TRUE`, the exponentiated count
  coefficient of
  [`mysterycall_hurdle_wait()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_hurdle_wait.md)
  is the ratio of the untruncated mean parameters, not the ratio of
  expected positive waits. The calculation is unchanged.
- Numerical before-and-after evidence for every item above, on synthetic
  data, is in `inst/validation/fit-failure-evidence.md`, generated by
  `inst/validation/fit-failure-evidence.R`.
