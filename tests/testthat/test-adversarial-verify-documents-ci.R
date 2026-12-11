# Adversarial tests for mysterycall_use_verify_documents_ci().
# Rules: writes a parseable R script and YAML workflow; the script fails on a
# mismatched or missing number and passes on matching ones; it never
# overwrites existing files unless asked.

ci_repo <- function(ms_text, claims, documents = NULL) {
  d <- tempfile("study"); dir.create(d)
  writeLines(ms_text, file.path(d, "manuscript.qmd"))
  writeLines("# README with 9.99", file.path(d, "README.md"))
  dir.create(file.path(d, "results"))
  utils::write.csv(claims, file.path(d, "results", "manuscript_claims.csv"),
                   row.names = FALSE)
  mysterycall_use_verify_documents_ci(d, documents = documents)
  d
}
run_script <- function(d) {
  old <- setwd(d); on.exit(setwd(old))
  source(file.path("tests", "verify-manuscript-numbers.R"), local = new.env())
}
claim <- function(printed, value) data.frame(
  id = "irr", printed = printed, value = value, document = "manuscript.qmd",
  pattern = paste0("IRR ", gsub(".", "\\.", printed, fixed = TRUE)))

test_that("generated files parse as R and YAML", {
  skip_if_not_installed("yaml")
  d <- ci_repo("IRR 1.30", claim("1.30", 1.2971))
  expect_silent(parse(file.path(d, "tests", "verify-manuscript-numbers.R")))
  wf <- yaml::read_yaml(file.path(d, ".github", "workflows",
                                  "verify-manuscript-numbers.yaml"))
  expect_true("verify" %in% names(wf$jobs))
  runs <- vapply(wf$jobs$verify$steps, function(s) if (is.null(s$run)) "" else s$run, "")
  expect_true(any(grepl("verify-manuscript-numbers.R", runs, fixed = TRUE)))
})

test_that("script passes when the typed number matches", {
  d <- ci_repo("Medicaid wait IRR 1.30 (95% CI 1.10-1.53).", claim("1.30", 1.2971))
  expect_message(run_script(d), "All 1")
})

test_that("script fails when the value disagrees with the typed number", {
  d <- ci_repo("Medicaid wait IRR 1.30.", claim("1.30", 1.41))
  expect_error(suppressMessages(capture.output(run_script(d))), "do not match")
})

test_that("script fails when the typed number is absent from the manuscript", {
  d <- ci_repo("Medicaid wait IRR 1.25.", claim("1.30", 1.2971))
  expect_error(suppressMessages(capture.output(run_script(d))), "do not match")
})

test_that("printed values keep trailing zeros (read as character)", {
  # "1.30" read as numeric would become 1.3 and agree at 1 dp with 1.34
  d <- ci_repo("IRR 1.30.", claim("1.30", 1.34))
  expect_error(suppressMessages(capture.output(run_script(d))), "do not match")
})

test_that("explicit documents are embedded and used", {
  d <- tempfile("study"); dir.create(d)
  writeLines("IRR 1.30", file.path(d, "paper.Rmd"))
  dir.create(file.path(d, "results"))
  cl <- claim("1.30", 1.2971); cl$document <- "ms"
  utils::write.csv(cl, file.path(d, "results", "manuscript_claims.csv"), row.names = FALSE)
  mysterycall_use_verify_documents_ci(d, documents = c(ms = "paper.Rmd"))
  expect_message(run_script(d), "All 1")
})

test_that("existing files are not overwritten without overwrite = TRUE", {
  d <- ci_repo("IRR 1.30", claim("1.30", 1.2971))
  f <- file.path(d, "tests", "verify-manuscript-numbers.R")
  writeLines("# my edits", f)
  expect_error(mysterycall_use_verify_documents_ci(d), "Already exists")
  expect_identical(readLines(f), "# my edits")
  mysterycall_use_verify_documents_ci(d, overwrite = TRUE)
  expect_false(identical(readLines(f), "# my edits"))
})

test_that("bad arguments are rejected", {
  expect_error(mysterycall_use_verify_documents_ci(tempfile("nope")))
  d <- tempfile(); dir.create(d)
  expect_error(mysterycall_use_verify_documents_ci(d, documents = "unnamed.qmd"))
})
