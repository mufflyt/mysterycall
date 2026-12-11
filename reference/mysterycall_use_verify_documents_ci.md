# Add a CI check that manuscript numbers match the declared results

Writes two files into a study repository:

- `tests/verify-manuscript-numbers.R`:

  An R script that reads the declared claims table
  `results/manuscript_claims.csv` (columns `id`, `printed`, `value`,
  `document`, `pattern`, as for
  [`mysterycall_verify_documents()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_documents.md)),
  runs
  [`mysterycall_verify_documents()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_verify_documents.md)
  on the manuscripts, and stops with an error listing every claim that
  is not found or does not agree with its value. Run it locally with
  `Rscript tests/verify-manuscript-numbers.R`.

- `.github/workflows/verify-manuscript-numbers.yaml`:

  A GitHub Actions workflow that installs mysterycall and runs the
  script on every push and pull request, so a mismatched number fails
  the build.

The claims CSV path can be overridden at run time with the
`MYSTERYCALL_CLAIMS` environment variable.

## Usage

``` r
mysterycall_use_verify_documents_ci(
  path = ".",
  documents = NULL,
  overwrite = FALSE
)
```

## Arguments

- path:

  Root of the study repository. Default `"."`.

- documents:

  Named character vector of manuscript paths relative to `path` (names
  are the `document` values used in the claims table). `NULL` (default)
  makes the script find every `.qmd`, `.Rmd` and `.md` file under the
  repository at run time (skipping `README.md`, `NEWS.md` and hidden or
  `renv` directories), named by file name.

- overwrite:

  Logical. Replace existing files? Default `FALSE`, which stops rather
  than clobber an edited script or workflow.

## Value

The paths of the written files, invisibly.

## Examples

``` r
d <- tempfile("study"); dir.create(d)
mysterycall_use_verify_documents_ci(d, documents = c(ms = "manuscript.qmd"))
list.files(d, recursive = TRUE, all.files = TRUE)
#> [1] ".github/workflows/verify-manuscript-numbers.yaml"
#> [2] "tests/verify-manuscript-numbers.R"               
```
