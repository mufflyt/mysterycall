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
