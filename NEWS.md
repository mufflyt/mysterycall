# mysterycall 1.7.1

## Fit failures are no longer treated as successes

Several functions treated "glmmTMB did not throw an error" as a successful fit.
A fit whose optimizer stopped early, or whose Hessian is not positive definite,
still returns finite standard errors and p-values, so nothing downstream
noticed. One internal check now decides: optimizer code 0, positive-definite
Hessian, finite fixed-effect standard errors, and no fixed-effect standard
error above 100 on the link scale (a separation signal). No model formula,
family, estimand or default changed; well-identified fits give the same
numbers as before.

* `mysterycall_hurdle_wait()` warns, naming the part (hurdle or count) and the
  reason, when a part did not converge or shows separation. The object gains
  `$convergence` and `print()` shows a "NOT CONVERGED / UNRELIABLE" line for
  the affected part. It still returns an object.
* `mysterycall_nb_power()` counts a non-converged simulated fit as failed:
  excluded from the power numerator and denominator and counted in
  `n_failed`. It also returns `power_failures_as_nonrejections`
  (rejections / `n_sim`). `mysterycall_power_curve()` carries both into
  `$data`. Power from designs with many non-converged fits will change, and
  the existing "more than 5% failed" warning now fires for them.
* `mysterycall_marginal_power()`: `convergence_rate` now reflects real
  convergence (it was 1 for every fit that did not error), all three power
  columns use the same denominator (usable fits), the table gains `n_failed`,
  and a warning is issued when failures exceed 5% of `n_sim`.
* `mysterycall_icc()` warns when the supplied model did not converge, drops
  non-converged negative binomial bootstrap refits, and returns
  `n_boot_failed`.
* `mysterycall_leave_one_out()`: the `converged` column was hard-coded `TRUE`
  for every refit that did not error; for glmmTMB refits it now reports real
  convergence.
* `mysterycall_model_metrics()` and `mysterycall_check_zero_inflation()` warn
  when the supplied model records `convergence$converged = FALSE`.
* `mysterycall_auto_model()`: the linear mixed model is no longer called
  defensible when it did not converge or is singular.

