# Manuscript certification contract

Status: NOT CERTIFIED. A successful Quarto render is not certification.

All gates require executable evidence tied to the same immutable run and
input hashes. Missing evidence blocks certification. Do not substitute
manually entered counts or a passing unit test for production evidence.

| Gate | Required evidence |
|---|---|
| Reference study | Independently verified cohort IDs, counts, estimates and tables from a completed study; compare against frozen expected values |
| Prospective power | Prespecified estimand, assumptions, clustering, planned sample and reproducible power calculation |
| Recruitment | Planned vs achieved by stratum; explicit PI decision for shortfalls; never silently revise target |
| Identity | Provider, practice, telephone, call and analytical IDs; explicit shared-phone and repeated-call handling |
| Flow | Exclusive exclusions, independent endpoints, unit-specific ledgers, actual cohort membership and strict arithmetic |
| Models | Actual model-frame IDs and denominators, missingness, paired/clustered structure, convergence and sensitivity analyses |
| Reporting | Applicable STROBE, SAMPL and CRiSP items mapped to manuscript evidence, with justified nonapplicability |
| Consistency | Abstract, prose, tables and figures derived from one validated artifact set |
| Reproducibility | Two clean runs with identical input/configuration hashes; compare cohort IDs and scientific values, excluding timestamps |
| Adversarial tests | Inject duplicate IDs, shared phones, incorrect exclusions, missing outcomes, denominator drift and stale run IDs; each invalid case must block certification |
| Independent review | Separate reviewer examines executable code, estimands, selection, missingness and conclusions; unresolved critical/major findings block certification |

## Implementation status

The Quarto skeleton invokes the strict ledger-based flow function.
Other gates above are acceptance requirements, not implemented checks.
Reuse existing production validators and test suites rather than duplicate
them. The canonical ledger producer, independent endpoint derivation,
reference study selection, automated gate runner, reporting integration,
comparative rendering tests and independent review remain outstanding.
Do not merge as a certified workflow until these are completed.
