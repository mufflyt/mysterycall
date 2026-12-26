# Articles

### Getting Started

- [Getting Started with
  mysterycall](https://mufflyt.github.io/mysterycall/articles/getting_started.md):

- [Searching the NPI Database Starting with Taxonomy
  Codes](https://mufflyt.github.io/mysterycall/articles/my-vignette.md):

  A comprehensive guide with examples on searching the NPI Database
  using taxonomy codes.

- [Mystery Caller Workflow: From Raw Data to
  Manuscript](https://mufflyt.github.io/mysterycall/articles/mystery-caller-workflow.md):

- [Aggregating Provider Data for
  Analysis](https://mufflyt.github.io/mysterycall/articles/aggregating_provider_data.md):

  Build an analysis-ready provider table by combining roster,
  enrichment, geography, and call-outcome data.

- [Pipeline
  Guarantees](https://mufflyt.github.io/mysterycall/articles/pipeline-guarantees.md):

- [End-to-End Mystery-Caller Workflow
  Orchestration](https://mufflyt.github.io/mysterycall/articles/workflow-orchestration.md):

  Run the complete mystery-caller pipeline in one call with
  mysterycall_run_workflow(), or step through Phase 1 cleaning,
  caller-list splitting, Phase 2 cleaning, quality-check export, and
  coverage monitoring individually.

### Data Collection

- [Search and Process NPI
  Numbers](https://mufflyt.github.io/mysterycall/articles/search_and_process_npi.md):

  Search the NPI registry from clinician first and last names using the
  current mysterycall interface.

### Data Quality

- [Data Quality: Phone Validation, Name Parsing, and Safe
  Joins](https://mufflyt.github.io/mysterycall/articles/data-quality.md):

  How to validate NANP phone numbers, parse physician names into
  structured components, and perform audited joins that guard against
  row duplication and coverage loss.

- [Appendix: Validating Phone Numbers Without Ringing
  Them](https://mufflyt.github.io/mysterycall/articles/phone-live-status.md):

  Live carrier line-status validation through RealPhoneValidation (RPV)
  Turbo, how it differs from syntactic validation and from Twilio
  dialing, the vendor comparison behind the choice, and the status
  contract the wrapper returns.

- [Appendix: Deciding When Two Records Are the Same
  Place](https://mufflyt.github.io/mysterycall/articles/entity-agreement.md):

  The street-address and organization-name agreement primitives, the
  three-verdict vocabulary they share, and why a missing field is
  recorded as uninformative rather than counted as disagreement.

- [Data Cleaning: A Complete Workflow for Mystery Caller
  Studies](https://mufflyt.github.io/mysterycall/articles/data-cleaning.md):

  End-to-end data cleaning for mystery caller studies: NPI validation,
  phone validation, address normalization, Phase 1 and Phase 2 log
  cleaning, duplicate detection, and clinician data retrieval.

- [Guarding Against a Contaminated Outcome
  Variable](https://mufflyt.github.io/mysterycall/articles/guarding-contaminated-outcomes.md):

  How a wait-time column becomes fill-down contaminated, why the damage
  is invisible in summary statistics, and how to refuse the column
  outright instead of modelling it.

- [Cohort Provenance: Three Populations, One
  Study](https://mufflyt.github.io/mysterycall/articles/cohort-provenance.md):

  Why a mystery-caller study needs a source denominator, an eligible
  cohort and an analytic cohort kept as separate objects, how to audit
  the attrition between them, and how to adjudicate derived files that
  disagree.

- [Decoding the REDCap Transfers
  Dropdown](https://mufflyt.github.io/mysterycall/articles/redcap-transfers.md):

  The REDCap transfers field stores a 1-4 dropdown code, not a count.
  Reading the code as the count is off by one on every row and hides a
  censored top category.

- [Yes/No Columns Without Losing the Missing
  Values](https://mufflyt.github.io/mysterycall/articles/logical-flags.md):

  Converting yes/no columns to logical without turning missing or
  unreadable values into FALSE, which silently changes every rate built
  on the flag.

- [Median Imputation and Standardisation,
  Reported](https://mufflyt.github.io/mysterycall/articles/impute-standardize.md):

  Put continuous covariates on a z-score scale after median imputation,
  and keep the imputed count and the centre and scale a methods section
  has to report.

- [Row Contracts for Calling
  Sheets](https://mufflyt.github.io/mysterycall/articles/row-contracts.md):

  Declare the row-level invariants of a mystery-caller design (row
  counts, uniqueness, pair balance, ID coverage, key agreement) and
  check every file against them.

### Demographics

- [Getting Data from the US Census Bureau for
  Isochrones](https://mufflyt.github.io/mysterycall/articles/get_census_data.md):

  A wrapper on the amazing censusapi package to get US Census Bureau
  data for women only.

- [Provider Classification and Demographic
  Enrichment](https://mufflyt.github.io/mysterycall/articles/provider-classification.md):

  Classify providers by practice setting, urban/rural geography, census
  region, and specialty. Impute physician age from graduation year.
  Backfill gender from the Genderize.io API. Prepare a Table 1-ready
  data frame.

### Analysis and Reporting

- [A matched-pair mystery-caller
  analysis](https://mufflyt.github.io/mysterycall/articles/matched-pair-analysis.md):

- [Designing a matched-control mystery-caller
  audit](https://mufflyt.github.io/mysterycall/articles/matched-control-design.md):

- [Design, power, and cleaning tools from three audit
  studies](https://mufflyt.github.io/mysterycall/articles/audit-study-tools.md):

- [Statistical Analysis of Mystery-Caller
  Data](https://mufflyt.github.io/mysterycall/articles/statistical-analysis.md):

  Poisson mixed-effects regression for wait-time analysis, disparity
  metrics across insurance types, bootstrap confidence intervals, and
  multiple- comparison adjustment for mystery-caller studies.

- [Appendix: Model Objects and Cohort
  Guarantees](https://mufflyt.github.io/mysterycall/articles/model-objects.md):

  What a fitted mysterycall model object contains, the standard R
  accessors it answers, and the invariants the fitters enforce so that
  the cohort size a manuscript reports is the cohort the model actually
  used.

- [Linear Mixed Models for Wait-Time
  Analysis](https://mufflyt.github.io/mysterycall/articles/linear-mixed-models.md):

  When and how to use mysterycall_lmm() for appointment wait-time
  outcomes, including auto-log transforms, geometric mean ratios,
  Poisson sensitivity analysis, and the calendar vs. business-day
  comparison.

- [Logistic Model: Appointment Offered
  (Yes/No)](https://mufflyt.github.io/mysterycall/articles/logistic-model.md):

- [The Two-Part Model and the Denominator
  Trap](https://mufflyt.github.io/mysterycall/articles/two-part-denominators.md):

  Access has two stages, whether an appointment is offered and how long
  the wait is among offers. Each stage needs its own denominator, and
  exclusion criteria that absorb the no-offer outcome will silently
  destroy the first stage.

- [Each Office as Its Own Control: Paired Within-Unit
  Differences](https://mufflyt.github.io/mysterycall/articles/within-unit-difference.md):

  In a crossed audit design every physician is called under both
  insurance arms. mysterycall_within_unit_difference() reports the
  paired difference inside each physician, the contrast a reviewer means
  by “each office serves as its own control”.

- [Physicians Who Share a Practice: Clustering
  Sensitivity](https://mufflyt.github.io/mysterycall/articles/clustering-sensitivity.md):

  Physicians in one practice may share a scheduler and an appointment
  book. mysterycall_clustering_sensitivity() refits an interaction under
  four random-effect structures so you can show the result does not
  depend on treating those physicians as independent.

- [Adding Physician Covariates to the Wait-Time
  Model](https://mufflyt.github.io/mysterycall/articles/adding-covariates.md):

- [Power Analysis and Sample Size for Mystery Caller
  Studies](https://mufflyt.github.io/mysterycall/articles/power-analysis.md):

- [Generating Publication
  Tables](https://mufflyt.github.io/mysterycall/articles/table-generation.md):

  Build Table 1 (baseline characteristics), percentage tables, disparity
  summaries, and export-ready PDFs from mystery-caller study data.

- [Appendix: Statistical Reporting Conventions
  (SAMPL)](https://mufflyt.github.io/mysterycall/articles/reporting-conventions.md):

  How mysterycall prints numbers, and why. The SAMPL guideline items the
  package can enforce mechanically, the two formatters that own the
  convention, and the three checklists that go in a supplementary file.

- [Appendix: A Participant Flow That
  Closes](https://mufflyt.github.io/mysterycall/articles/participant-flow.md):

  Validating a STROBE/CONSORT participant flow before drawing it. Why a
  renderer cannot catch a reporting error, what mysterycall_flow_spec()
  checks, and how to put that check in a test suite.

- [Writing the Results
  Section](https://mufflyt.github.io/mysterycall/articles/writing-results-section.md):

  Assemble a ready-to-paste manuscript Results section from
  mysterycall’s prose builders, with every direction word tied to the
  sign of the data so the narrative can never contradict the tables.

- [Assembling supplementary digital
  content](https://mufflyt.github.io/mysterycall/articles/supplementary-digital-content.md):

- [Subspecialist density per 100,000
  women](https://mufflyt.github.io/mysterycall/articles/subspecialist-density.md):

- [Great-Circle Distance in
  Miles](https://mufflyt.github.io/mysterycall/articles/haversine-distance.md):

  Haversine distance between practices, patients, and matched controls,
  with one documented policy for missing coordinates: NA in, NA out.

- [Freezing the Statistical Analysis
  Plan](https://mufflyt.github.io/mysterycall/articles/frozen-analysis-plan.md):

  Keep the prespecified analysis plan in a hashed lock file and stop the
  analysis when the model about to be fitted is not the one the plan
  names.

- [Estimand Drift Between Plan, Code, and
  Manuscript](https://mufflyt.github.io/mysterycall/articles/estimand-drift.md):

  Check that the reporting scale printed in the manuscript, the scale
  the code reads, and the estimands the plan names still agree, without
  fitting anything.

- [Gating a Power-Curve
  Table](https://mufflyt.github.io/mysterycall/articles/power-curve-gate.md):

  Refuse a power-curve table whose pair, physician, and call counts do
  not multiply together, or whose power values are missing or outside 0
  to 1.

### Reporting Safeguards

- [Simple Effects with a Real Multiplicity
  Adjustment](https://mufflyt.github.io/mysterycall/articles/simple-effects.md):

  emmeans adjusts within each by-group, so a Bonferroni label on one
  contrast per group adjusts nothing. mysterycall_simple_effects()
  adjusts across the whole family and prints raw and adjusted P side by
  side.

- [Screening Interactions with a Count
  Model](https://mufflyt.github.io/mysterycall/articles/interaction-screen-nbinom2.md):

  Business days to appointment are counts.
  mysterycall_interaction_screen() with family = “nbinom2” screens
  interaction pairs with negative binomial GLMMs and likelihood-ratio
  tests, and records the family it used.

- [Naming the Test Next to the P
  Value](https://mufflyt.github.io/mysterycall/articles/format-p-test.md):

  mysterycall_format_p() gains test =, so a sentence prints the P value
  and the test that produced it from the same object, and prose cannot
  claim a test that did not run.

- [Which Test Ran? Chi-Square, Fisher, and the Auto
  Switch](https://mufflyt.github.io/mysterycall/articles/test-categorical-method.md):

  mysterycall_test_categorical() records the method requested, the
  method that actually ran, and whether “auto” switched to an exact
  test, so a report cannot print chi-square where Fisher was planned or
  used.

- [Printing Counts and Percentages
  Together](https://mufflyt.github.io/mysterycall/articles/format-pct-counts.md):

  mysterycall_format_pct(n =, d =) prints “59/324 (18.2%)” from the
  counts themselves, so a numerator, denominator and percentage cannot
  be computed in three places and drift apart.

- [Two Arms, One
  Denominator](https://mufflyt.github.io/mysterycall/articles/two-arm-rate.md):

  mysterycall_two_arm_rate() counts events in two arms over one shared
  logical denominator, runs Fisher’s exact test, and refuses data where
  an event falls outside the denominator.

- [One Number, Every
  Document](https://mufflyt.github.io/mysterycall/articles/verify-documents.md):

  mysterycall_verify_documents() checks that each printed number appears
  in the manuscript, supplement and tables, and agrees with the analysis
  at its printed precision, so a supplement built from an older run is
  caught before submission.

- [Does a Printed Number Match Its
  Value?](https://mufflyt.github.io/mysterycall/articles/agrees-at-precision.md):

  mysterycall_agrees_at_precision() compares a number as printed in a
  document with the value from the analysis, at the precision it was
  printed, including “\<.001” style inequalities.

- [Is This Ratio Consistent with Its
  Interval?](https://mufflyt.github.io/mysterycall/articles/check-ratio-ci.md):

  mysterycall_check_ratio_ci() checks that a ratio sits at the geometric
  midpoint of its confidence interval and that the interval excludes 1
  exactly when P is below alpha, catching numbers copied from different
  models.

- [Keeping the STROBE Checklist in Step with the
  Manuscript](https://mufflyt.github.io/mysterycall/articles/audit-strobe-quotes.md):

  mysterycall_audit_strobe_quotes() extracts every quoted passage in a
  STROBE checklist and confirms it still appears in the revised
  manuscript, with tracked changes accepted and quotes, dashes and
  spaces normalised.

- [Stamping Reported Values with the Run That Produced
  Them](https://mufflyt.github.io/mysterycall/articles/stamp.md):

  mysterycall_stamp() attaches a short hash of the model formula, the
  data snapshot date and the business-day calendar to any reported
  value, so a number in the abstract can later be traced to the analysis
  run behind it.

- [Checking that Reported Values Came from One
  Run](https://mufflyt.github.io/mysterycall/articles/check-stamps.md):

  mysterycall_check_stamps() compares the stamps on values bound for the
  abstract, tables and supplement and stops when any came from a
  different model, data snapshot or calendar, catching a supplement
  built from an older run.

- [Flow Diagrams Without Double
  Counting](https://mufflyt.github.io/mysterycall/articles/exclusive-partition.md):

  mysterycall_exclusive_partition() assigns each call to exactly one
  flow-diagram box by precedence, so a call that was both a refusal and
  a referral cannot be counted twice and the boxes always sum to the
  total.

- [Accounting for Every Planned Cell and Every Completed
  Call](https://mufflyt.github.io/mysterycall/articles/call-grid-accounting.md):

  mysterycall_call_grid_accounting() reconciles a physician by scenario
  call grid with the calls actually made, answering questions like “116
  physicians times 6 scenarios is 696, so why is the number of completed
  calls different?”.

- [Business Days Need Holidays: US Federal Holidays as
  Observed](https://mufflyt.github.io/mysterycall/articles/federal-holidays.md):

  mysterycall_us_federal_holidays() returns the 11 US federal holidays
  as observed, in base R, so business days to appointment exclude
  holidays and fixed-date holidays that fall on a weekend shift to the
  observed weekday.

- [Classify Medicaid Refusal from Codes, Not
  Labels](https://mufflyt.github.io/mysterycall/articles/medicaid-codes.md):

  mysterycall_medicaid_codes() is the codebook for the REDCap Medicaid
  acceptance question. Classifying from stable codes rather than display
  labels means rewording a choice cannot silently turn refusals into
  acceptances.

- [Validating Medicaid Acceptance Codes Before Counting
  Refusals](https://mufflyt.github.io/mysterycall/articles/validate-medicaid-status.md):

  mysterycall_validate_medicaid_status() fails closed on any code the
  codebook does not list, and optionally on an export with no refusal
  code at all, the two symptoms of an instrument that changed under the
  analysis.

- [Scoring Medicaid Refusal: Unknown Is Not
  Accepted](https://mufflyt.github.io/mysterycall/articles/medicaid-refused.md):

  mysterycall_medicaid_refused() turns coded answers into a 1/0 refusal
  indicator, keeps unanswered calls NA rather than 0, and makes explicit
  whether commercial calls are undefined or a zero-refusal reference
  arm.

- [Which Calls Belong in the Refusal
  Denominator](https://mufflyt.github.io/mysterycall/articles/medicaid-definite.md):

  mysterycall_medicaid_definite() flags calls with a determinate
  Medicaid answer, the refusal denominator;
  mysterycall_medicaid_disparity_scope() adds the commercial calls a
  disparity comparison uses. Both return plain logicals.

- [Surfacing Calls Where the Medicaid Code and Insurance Arm
  Disagree](https://mufflyt.github.io/mysterycall/articles/medicaid-conflicts.md):

  mysterycall_medicaid_conflicts() lists calls labelled Medicaid but
  coded “not a Medicaid call”, and commercial calls carrying a Medicaid
  answer, so they are reviewed rather than resolved by whichever field a
  script tests first.

- [Medicaid Refusal Rate on One or Two
  Denominators](https://mufflyt.github.io/mysterycall/articles/medicaid-refusal-rate.md):

  mysterycall_medicaid_refusal_rate() reports the refusal numerator,
  denominator and percentage among Medicaid calls with a determinate
  answer, and optionally among Medicaid calls that reached a live
  person.
