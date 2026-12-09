# mysterycall_estimand_drift()

tf <- function(lines, ext = ".R") {
  p <- tempfile(fileext = ext)
  writeLines(lines, p, useBytes = TRUE)
  p
}

plan <- list(
  obt_formula  = "y ~ arm",
  obt_estimand = "arm",
  obt_scale    = "odds ratio",
  obt_family   = "binomial",
  obt_subset   = "medicaid == 1",
  wait_formula  = "d ~ arm * ins",
  wait_estimand = "arm:ins",
  wait_scale    = "incidence rate ratio"
)
code_ok <- tf(c('a <- SAP[["obt_scale"]]', 'b <- SAP[["wait_formula"]]'))

test_that("no findings when code reads every analysis and labels match", {
  ms <- tf(c("Obtainment OR 0.81 (0.6 to 1.1).", "Wait IRR 1.42."), ".md")
  d <- mysterycall_estimand_drift(plan, source = code_ok, manuscript = ms)
  expect_s3_class(d, "data.frame")
  expect_identical(nrow(d), 0L)
  expect_named(d, c("severity", "item", "detail"))
})

test_that("plan attribute has one row per analysis with all declarations", {
  d <- mysterycall_estimand_drift(plan)
  p <- attr(d, "plan")
  expect_identical(sort(p$analysis), c("obt", "wait"))
  expect_identical(p$estimand[p$analysis == "wait"], "arm:ins")
  expect_identical(p$scale[p$analysis == "obt"], "odds ratio")
  expect_identical(p$family[p$analysis == "obt"], "binomial")
  expect_identical(p$subset[p$analysis == "obt"], "medicaid == 1")
  expect_true(is.na(p$family[p$analysis == "wait"]))
  expect_true(is.na(p$subset[p$analysis == "wait"]))
})

test_that("with no source and no manuscript there are no findings", {
  d <- mysterycall_estimand_drift(plan)
  expect_identical(nrow(d), 0L)
  expect_identical(nrow(attr(d, "manuscript")), 0L)
})

test_that("a plan with no estimands yields an empty plan table", {
  d <- mysterycall_estimand_drift(list(a_formula = "y ~ x"), source = code_ok)
  expect_identical(nrow(attr(d, "plan")), 0L)
  expect_identical(nrow(d), 0L)
})

# ---- orphaned estimand --------------------------------------------------------

test_that("an analysis the code never reads is an orphaned estimand", {
  code <- tf('a <- SAP[["obt_scale"]]')
  d <- mysterycall_estimand_drift(plan, source = code)
  expect_identical(d$severity, "orphaned estimand")
  expect_identical(d$item, "wait")
})

test_that("reading any declaration key counts as reading the analysis", {
  for (k in c("formula", "family", "subset", "estimand", "scale", "function", "horizon")) {
    code <- tf(c('SAP[["obt_scale"]]', sprintf('SAP[["wait_%s"]]', k)))
    d <- mysterycall_estimand_drift(plan, source = code)
    expect_identical(nrow(d), 0L, info = k)
  }
})

test_that("single quotes and inner whitespace in the index are recognised", {
  code <- tf(c("SAP[['obt_scale']]", 'SAP[[ "wait_scale" ]]'))
  expect_identical(nrow(mysterycall_estimand_drift(plan, source = code)), 0L)
})

test_that("code that reads nothing orphans every analysis", {
  d <- mysterycall_estimand_drift(plan, source = tf("x <- 1"))
  expect_identical(sort(d$item), c("obt", "wait"))
  expect_true(all(d$severity == "orphaned estimand"))
})

test_that("an empty source file orphans every analysis", {
  d <- mysterycall_estimand_drift(plan, source = tf(character(0)))
  expect_identical(nrow(d), 2L)
})

test_that("a different symbol does not count unless sap_symbol says so", {
  code <- tf(c('PLAN[["obt_scale"]]', 'PLAN[["wait_scale"]]'))
  expect_identical(nrow(mysterycall_estimand_drift(plan, source = code)), 2L)
  expect_identical(nrow(mysterycall_estimand_drift(plan, source = code, sap_symbol = "PLAN")), 0L)
})

test_that("the symbol must be whole: mySAP is not SAP", {
  code <- tf(c('mySAP[["obt_scale"]]', 'SAP_x[["wait_scale"]]'))
  d <- mysterycall_estimand_drift(plan, source = code)
  expect_identical(sort(d$item), c("obt", "wait"))
})

test_that("a dotted sap_symbol is matched literally", {
  code <- tf(c('my.sap[["obt_scale"]]', 'myXsap[["wait_scale"]]'))
  d <- mysterycall_estimand_drift(plan, source = code, sap_symbol = "my.sap")
  expect_identical(d$item, "wait")
})

test_that("several source files are pooled", {
  a <- tf('SAP[["obt_scale"]]'); b <- tf('SAP[["wait_scale"]]', ".Rmd")
  expect_identical(nrow(mysterycall_estimand_drift(plan, source = c(a, b))), 0L)
  expect_identical(nrow(mysterycall_estimand_drift(plan, source = a)), 1L)
})

# ---- hard-coded scale ---------------------------------------------------------

test_that("a literal scale string in code is a hard-coded scale", {
  code <- tf(c('SAP[["obt_scale"]]', 'SAP[["wait_scale"]]',
               'tab <- report(fit, scale = "odds ratio")'))
  d <- mysterycall_estimand_drift(plan, source = code)
  expect_identical(d$severity, "hard-coded scale")
  expect_identical(d$item, "odds ratio")
})

test_that("single-quoted and spaced literals are caught; duplicates reported once", {
  code <- tf(c('SAP[["obt_scale"]]', 'SAP[["wait_scale"]]',
               "f(scale='risk ratio')", "g(scale   =   'risk ratio')"))
  d <- mysterycall_estimand_drift(plan, source = code)
  expect_identical(d$item, "risk ratio")
})

test_that("scale read from the plan, numeric scale, and scales= are not literals", {
  code <- tf(c('SAP[["obt_scale"]]', 'SAP[["wait_scale"]]',
               'f(scale = SAP[["obt_scale"]])', "g(scale = 2)",
               'facet_wrap(~x, scales = "free")'))
  expect_identical(nrow(mysterycall_estimand_drift(plan, source = code)), 0L)
})

# ---- scale drift ---------------------------------------------------------------

test_that("an OR label when the plan has no odds-ratio analysis is scale drift", {
  p2 <- plan[c("wait_formula", "wait_estimand", "wait_scale")]
  ms <- tf("The interaction was OR 1.31 (1.02 to 1.68).", ".md")
  d <- mysterycall_estimand_drift(p2, manuscript = ms)
  expect_identical(d$severity, "scale drift")
  expect_identical(d$item, "OR 1.31")
  expect_match(d$detail, "odds ratio scale")
  expect_match(d$detail, "Plan scales: incidence rate ratio")
})

test_that("label formats: '=', ':', brackets, negatives, leading dot", {
  p2 <- list(a_estimand = "x", a_scale = "risk ratio")
  ms <- tf(c("OR = 0.81", "HR: 2.5", "IRR [1.42]", "OR -0.5", "HR .9"), ".md")
  d <- mysterycall_estimand_drift(p2, manuscript = ms)
  m <- attr(d, "manuscript")
  expect_identical(m$label, c("OR", "HR", "IRR", "OR", "HR"))
  expect_identical(m$value, c("0.81", "2.5", "1.42", "-0.5", ".9"))
  expect_identical(m$reported_scale, c("odds ratio", "hazard ratio", "incidence rate ratio",
                                       "odds ratio", "hazard ratio"))
  expect_identical(nrow(d), 5L)
})

test_that("RR is recognised as risk ratio and IRR is not split into RR", {
  p2 <- list(a_estimand = "x", a_scale = "risk ratio")
  ms <- tf("RR 1.1 and IRR 1.2", ".md")
  d <- mysterycall_estimand_drift(p2, manuscript = ms)
  m <- attr(d, "manuscript")
  expect_identical(m$label, c("RR", "IRR"))
  expect_identical(d$item, "IRR 1.2")
})

test_that("the English word 'or' and labels without numbers are not read", {
  p2 <- list(a_estimand = "x", a_scale = "risk ratio")
  ms <- tf(c("Patients with or without 2 visits.", "Odds ratio (OR) was reported.",
             "The OR was large.", "OR"), ".md")
  d <- mysterycall_estimand_drift(p2, manuscript = ms)
  expect_identical(nrow(attr(d, "manuscript")), 0L)
  expect_identical(nrow(d), 0L)
})

test_that("labels embedded in words are not read", {
  p2 <- list(a_estimand = "x", a_scale = "risk ratio")
  ms <- tf(c("COLOR 3", "FORHR 2", "ORR 1.5"), ".md")
  expect_identical(nrow(attr(mysterycall_estimand_drift(p2, manuscript = ms), "manuscript")), 0L)
})

test_that("a declared derived scale is allowed", {
  p2 <- list(a_estimand = "x", a_scale = "incidence rate ratio")
  ms <- tf("OR 1.31", ".md")
  expect_identical(nrow(mysterycall_estimand_drift(p2, manuscript = ms)), 1L)
  der <- data.frame(reported_as = "commercial arm", scale = "odds ratio")
  d <- mysterycall_estimand_drift(p2, manuscript = ms, derived = der)
  expect_identical(nrow(d), 0L)
  expect_identical(attr(d, "derived")$reported_as, "commercial arm")
})

test_that("derived may be read from a CSV path", {
  p2 <- list(a_estimand = "x", a_scale = "incidence rate ratio")
  csv <- tempfile(fileext = ".csv")
  utils::write.csv(data.frame(scale = "odds ratio", term = "NA"), csv, row.names = FALSE)
  d <- mysterycall_estimand_drift(p2, manuscript = tf("OR 1.31", ".md"), derived = csv)
  expect_identical(nrow(d), 0L)
  expect_identical(attr(d, "derived")$term, "NA")
})

test_that("derived without a scale column is an error", {
  expect_error(mysterycall_estimand_drift(plan, derived = data.frame(x = 1)), "scale")
})

test_that("custom scale_labels extend recognition", {
  p2 <- list(a_estimand = "x", a_scale = "mean difference")
  ms <- tf(c("MD 3.2", "OR 1.1"), ".md")
  d <- mysterycall_estimand_drift(p2, manuscript = ms,
                                  scale_labels = c(MD = "mean difference"))
  expect_identical(attr(d, "manuscript")$label, "MD")
  expect_identical(nrow(d), 0L)
})

test_that("several manuscript files are pooled", {
  p2 <- list(a_estimand = "x", a_scale = "odds ratio")
  a <- tf("OR 1.1", ".md"); b <- tf("HR 2.0", ".txt")
  d <- mysterycall_estimand_drift(p2, manuscript = c(a, b))
  expect_identical(attr(d, "manuscript")$label, c("OR", "HR"))
  expect_identical(d$item, "HR 2.0")
})

test_that("an analysis with no scale cannot license any label", {
  p2 <- list(a_estimand = "x")
  d <- mysterycall_estimand_drift(p2, manuscript = tf("OR 1.1", ".md"))
  expect_identical(d$severity, "scale drift")
})

test_that("all three severities can appear together", {
  p2 <- list(a_estimand = "x", a_scale = "risk ratio", b_estimand = "y", b_scale = "risk ratio")
  code <- tf(c('SAP[["a_scale"]]', 'f(scale = "hazard ratio")'))
  ms <- tf("HR 1.5", ".md")
  d <- mysterycall_estimand_drift(p2, source = code, manuscript = ms)
  expect_setequal(d$severity, c("orphaned estimand", "hard-coded scale", "scale drift"))
  expect_identical(nrow(d), 3L)
})

test_that("unicode text around labels does not break parsing", {
  p2 <- list(a_estimand = "x", a_scale = "odds ratio")
  ms <- tf("Café — OR 1.2 ± 0.1", ".md")
  d <- mysterycall_estimand_drift(p2, manuscript = ms)
  expect_identical(attr(d, "manuscript")$value, "1.2")
  expect_identical(nrow(d), 0L)
})

test_that("the plan may be given as a lock-file path", {
  lock <- tf(c("a_estimand = x", "a_scale = odds ratio"), ".lock")
  d <- mysterycall_estimand_drift(lock, manuscript = tf("OR 1.1", ".md"))
  expect_identical(nrow(d), 0L)
  expect_identical(attr(d, "plan")$analysis, "a")
})

test_that("the function is idempotent", {
  ms <- tf("OR 1.31", ".md")
  expect_identical(mysterycall_estimand_drift(plan, source = code_ok, manuscript = ms),
                   mysterycall_estimand_drift(plan, source = code_ok, manuscript = ms))
})

test_that("arguments are validated", {
  expect_error(mysterycall_estimand_drift(list(1, 2)))
  expect_error(mysterycall_estimand_drift(plan, source = file.path(tempdir(), "absent.R")))
  expect_error(mysterycall_estimand_drift(plan, manuscript = file.path(tempdir(), "absent.md")))
  expect_error(mysterycall_estimand_drift(plan, source = NA_character_))
  expect_error(mysterycall_estimand_drift(plan, sap_symbol = "1bad"))
  expect_error(mysterycall_estimand_drift(plan, sap_symbol = c("A", "B")))
  expect_error(mysterycall_estimand_drift(plan, scale_labels = c("odds ratio")))
  expect_error(mysterycall_estimand_drift(plan, scale_labels = character(0)))
  expect_error(mysterycall_estimand_drift(plan, derived = file.path(tempdir(), "absent.csv")))
  expect_error(mysterycall_estimand_drift(plan, derived = 1))
})
