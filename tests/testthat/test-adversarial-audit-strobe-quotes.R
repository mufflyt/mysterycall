# Adversarial tests for mysterycall_audit_strobe_quotes().
# Rule: every quoted passage (>= min_chars) in the checklist must occur in the
# accepted manuscript text after quote, dash and whitespace normalisation.

sq_docx <- function(body_xml) {
  dir <- tempfile("sqdocx"); dir.create(file.path(dir, "word"), recursive = TRUE)
  writeLines(paste0('<?xml version="1.0" encoding="UTF-8"?>',
                    '<w:document xmlns:w="w"><w:body>', body_xml,
                    '</w:body></w:document>'),
             file.path(dir, "word", "document.xml"), useBytes = TRUE)
  out <- tempfile(fileext = ".docx")
  old <- setwd(dir); on.exit(setwd(old))
  utils::zip(out, "word/document.xml", flags = "-q")
  out
}
sq_p <- function(...) paste0("<w:p><w:r><w:t>", paste0(...), "</w:t></w:r></w:p>")
sq_txt <- function(lines) { f <- tempfile(fileext = ".txt"); writeLines(lines, f, useBytes = TRUE); f }

manuscript <- sq_docx(paste0(
  sq_p("Calls were placed on business days, excluding federal holidays."),
  "<w:p><w:r><w:t>We called </w:t></w:r>",
  "<w:del w:id='1'><w:r><w:delText>every office twice</w:delText></w:r></w:del>",
  "<w:ins w:id='2'><w:r><w:t>each office once per arm</w:t></w:r></w:ins>",
  "<w:r><w:t> during 2026.</w:t></w:r></w:p>",
  sq_p("The ratio was 1.30 (95% CI 1.10\u20131.53) in the \u201cprimary\u201d model."),
  sq_p("Line one ends here"), sq_p("and line two continues.")))

test_that("quotes present in the accepted text are found; deleted text is not", {
  ck <- sq_txt(c(
    'Item 4: "Calls were placed on business days, excluding federal holidays."',
    'Item 5: "We called each office once per arm during 2026."',
    'Item 6: "We called every office twice during 2026."'))
  r <- mysterycall_audit_strobe_quotes(ck, manuscript)
  expect_identical(r$quote, c(
    "Calls were placed on business days, excluding federal holidays.",
    "We called each office once per arm during 2026.",
    "We called every office twice during 2026."))
  expect_identical(r$found, c(TRUE, TRUE, FALSE))
  expect_false(attr(r, "all_ok"))
})

test_that("curly quotes in the checklist and en dashes in the manuscript are normalised", {
  ck <- sq_docx(sq_p("Item 16: \u201cThe ratio was 1.30 (95% CI 1.10-1.53) in the \"primary\u201d"))
  # the curly-quoted passage stops at the straightened inner quote
  r <- mysterycall_audit_strobe_quotes(ck, manuscript)
  expect_true("The ratio was 1.30 (95% CI 1.10-1.53) in the" %in% r$quote)
  expect_true(all(r$found))
  expect_true(attr(r, "all_ok"))
})

test_that("quotes spanning a manuscript paragraph break are found", {
  ck <- sq_txt('"Line one ends here and line two continues."')
  r <- mysterycall_audit_strobe_quotes(ck, manuscript)
  expect_true(r$found)
})

test_that("extra whitespace and non-breaking spaces in a quote do not break matching", {
  ck <- sq_txt('"Calls were placed   on\u00a0business days, excluding federal holidays."')
  r <- mysterycall_audit_strobe_quotes(ck, manuscript)
  expect_identical(r$quote, "Calls were placed on business days, excluding federal holidays.")
  expect_true(r$found)
})

test_that("min_chars drops short labels and is inclusive at the boundary", {
  ck <- sq_txt('Answer "yes". Also "Calls were placed" and "short".')
  r <- mysterycall_audit_strobe_quotes(ck, manuscript)
  expect_identical(r$quote, "Calls were placed")   # 17 chars >= 15
  r2 <- mysterycall_audit_strobe_quotes(ck, manuscript, min_chars = 17L)
  expect_identical(r2$quote, "Calls were placed")
  r3 <- mysterycall_audit_strobe_quotes(ck, manuscript, min_chars = 18L)
  expect_identical(nrow(r3), 0L)
  r4 <- mysterycall_audit_strobe_quotes(ck, manuscript, min_chars = 1L)
  expect_setequal(r4$quote, c("yes", "Calls were placed", "short"))
  expect_identical(r4$found, c(FALSE, TRUE, FALSE))
})

test_that("duplicate quotes are reported once", {
  ck <- sq_txt(c('"Calls were placed on business days" again "Calls were placed on business days"',
                 '"Calls were placed on business days"'))
  r <- mysterycall_audit_strobe_quotes(ck, manuscript)
  expect_identical(nrow(r), 1L)
  expect_true(r$found)
})

test_that("matching is case sensitive and literal (regex characters are not special)", {
  ck <- sq_txt(c('"calls were placed on business days"',
                 '"The ratio was 1.30 (95% CI"',
                 '"The ratio was 1.3. (95% CI"'))
  r <- mysterycall_audit_strobe_quotes(ck, manuscript)
  expect_identical(r$found, c(FALSE, TRUE, FALSE))
})

test_that("a checklist with no quotations gives zero rows, a warning and all_ok NA", {
  # An audit that extracted nothing checked nothing, so it must not pass.
  ck <- sq_txt("Item 1: see Methods, paragraph 2.")
  expect_warning(r <- mysterycall_audit_strobe_quotes(ck, manuscript), "nothing was audited")
  expect_identical(nrow(r), 0L)
  expect_named(r, c("quote", "found"))
  expect_identical(attr(r, "all_ok"), NA)
})

test_that("unicode passages are matched", {
  ms2 <- sq_txt("Patients at the caf\u00e9 r\u00e9sum\u00e9 clinic were na\u00efve to the study.")
  ck <- sq_txt('"caf\u00e9 r\u00e9sum\u00e9 clinic were na\u00efve"')
  expect_true(mysterycall_audit_strobe_quotes(ck, ms2)$found)
})

test_that("results are deterministic and do not depend on file format", {
  ck <- sq_txt(c('"We called each office once per arm during 2026."',
                 '"We called every office twice during 2026."'))
  r1 <- mysterycall_audit_strobe_quotes(ck, manuscript)
  r2 <- mysterycall_audit_strobe_quotes(ck, manuscript)
  expect_identical(r1, r2)
  ms_txt <- sq_txt(c("We called each office once per arm during 2026."))
  expect_identical(mysterycall_audit_strobe_quotes(ck, ms_txt)$found, c(TRUE, FALSE))
})

test_that("missing files are an error", {
  expect_error(mysterycall_audit_strobe_quotes(tempfile(fileext = ".docx"), manuscript),
               "File not found")
  ck <- sq_txt('"Calls were placed on business days"')
  expect_error(mysterycall_audit_strobe_quotes(ck, tempfile(fileext = ".txt")),
               "File not found")
})

test_that("curly quotes in a plain-text checklist are extracted", {
  # Fixed bug: .mc_docx_text() normalises quotes only for .docx input, and the
  # extraction pattern matches straight quotes only, so a .txt/.md checklist
  # quoting with curly quotes yields zero rows and all_ok = TRUE (vacuous pass).
  ck <- tempfile(fileext = ".txt"); ms <- tempfile(fileext = ".txt")
  writeLines("Item 1: \u201cWe called every office twice in random order.\u201d", ck)
  writeLines("Methods. We called every office twice.", ms)
  res <- mysterycall_audit_strobe_quotes(ck, ms)
  expect_equal(nrow(res), 1L)
  expect_false(attr(res, "all_ok"))
})
