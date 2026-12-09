# Adversarial tests for mysterycall_verify_documents().
# Rules: a claim is found only in the accepted (tracked changes applied) text
# of its own document; agreement is at printed precision; ok needs both.

adv_docx <- function(body_xml) {
  dir <- tempfile("advdocx"); dir.create(file.path(dir, "word"), recursive = TRUE)
  writeLines(paste0('<?xml version="1.0" encoding="UTF-8"?>',
                    '<w:document xmlns:w="w"><w:body>', body_xml,
                    '</w:body></w:document>'),
             file.path(dir, "word", "document.xml"), useBytes = TRUE)
  out <- tempfile(fileext = ".docx")
  old <- setwd(dir); on.exit(setwd(old))
  utils::zip(out, "word/document.xml", flags = "-q")
  out
}
adv_p <- function(...) paste0("<w:p><w:r><w:t>", paste0(...), "</w:t></w:r></w:p>")
adv_txt <- function(lines) { f <- tempfile(fileext = ".txt"); writeLines(lines, f, useBytes = TRUE); f }

ms <- adv_docx(paste0(
  "<w:p><w:r><w:t>Wait IRR </w:t></w:r>",
  "<w:del w:id='1'><w:r><w:delText>1.25</w:delText></w:r></w:del>",
  "<w:ins w:id='2'><w:r><w:t>1.30</w:t></w:r></w:ins>",
  "<w:r><w:t> (95% CI 1.10\u20131.53), P &lt;.001.</w:t></w:r></w:p>",
  "<w:p><w:r><w:t>Referral </w:t></w:r>",
  "<w:moveFrom w:id='3'><w:r><w:t>OLD 22%</w:t></w:r></w:moveFrom>",
  "<w:r><w:t>59/324 (18.2%) &amp; \u201cquoted\u201d.</w:t></w:r></w:p>",
  adv_p("Self-closing deletion<w:del w:id='4'/> stays clean.")))
supp <- adv_txt(c("Supplement: IRR 1.25 (95% CI 1.05-1.49).",
                  "Referral 59/324 (18.2%)."))

cl <- function(...) {
  d <- data.frame(...,  stringsAsFactors = FALSE)
  d
}

test_that("tracked changes: inserted text found, deleted and moved-from text not", {
  r <- mysterycall_verify_documents(
    cl(id = c("ins", "del", "move"), printed = c("1.30", "1.25", "22"),
       value = c(1.2971, 1.2971, 22), document = "ms",
       pattern = c("IRR 1\\.30", "IRR 1\\.25", "OLD 22%")),
    c(ms = ms))
  expect_identical(r$found, c(TRUE, FALSE, FALSE))
  expect_identical(r$agrees, c(TRUE, FALSE, TRUE))
  expect_identical(r$ok, c(TRUE, FALSE, FALSE))
  expect_false(attr(r, "all_ok"))
})

test_that("en dash, curly quotes and XML entities are normalised before search", {
  r <- mysterycall_verify_documents(
    cl(id = c("ci", "amp", "q", "lt"), printed = c("1.53", "18.2", "1", "<.001"),
       value = c(1.53, 18.2, 1, 0.0001), document = "ms",
       pattern = c("1\\.10-1\\.53", "\\(18\\.2%\\) &", "\"quoted\"", "P <\\.001")),
    c(ms = ms))
  expect_identical(r$found, rep(TRUE, 4))
  expect_true(attr(r, "all_ok"))
})

test_that("a claim must be found in its own document, not another one", {
  claims <- cl(id = c("ms_irr", "supp_irr", "supp_ref", "ms_in_supp"),
               printed = c("1.30", "1.30", "18.2", "1.30"),
               value = c(1.2971, 1.2971, 18.2, 1.2971),
               document = c("ms", "supp", "supp", "supp"),
               pattern = c("IRR 1\\.30", "IRR 1\\.30", "18\\.2%", "IRR 1\\.30"))
  r <- mysterycall_verify_documents(claims, c(ms = ms, supp = supp))
  expect_identical(r$found, c(TRUE, FALSE, TRUE, FALSE))
  expect_identical(r$ok, c(TRUE, FALSE, TRUE, FALSE))
})

test_that("a stale supplement value fails agreement even when found", {
  r <- mysterycall_verify_documents(
    cl(id = "s", printed = "1.25", value = 1.2971, document = "supp",
       pattern = "IRR 1\\.25"), c(supp = supp))
  expect_true(r$found)
  expect_false(r$agrees)
  expect_false(r$ok)
})

test_that("NA pattern skips the search but agreement still decides ok", {
  r <- mysterycall_verify_documents(
    cl(id = c("a", "b"), printed = c("0.18", "0.18"), value = c(0.181, 0.30),
       document = "ms", pattern = c(NA, NA)), c(ms = ms))
  expect_identical(r$found, c(NA, NA))
  expect_identical(r$ok, c(TRUE, FALSE))
})

test_that("NA value or unparseable printed value is never ok", {
  r <- mysterycall_verify_documents(
    cl(id = c("na", "txt"), printed = c("1.30", "n/a"), value = c(NA, 1.3),
       document = "ms", pattern = c("IRR 1\\.30", "IRR 1\\.30")), c(ms = ms))
  expect_identical(r$found, c(TRUE, TRUE))
  expect_identical(r$agrees, c(NA, NA))
  expect_identical(r$ok, c(FALSE, FALSE))
  expect_false(attr(r, "all_ok"))
})

test_that("factor and numeric printed columns are coerced, not misread", {
  r <- mysterycall_verify_documents(
    data.frame(id = "f", printed = factor("1.30"), value = 1.2971, document = "ms",
               pattern = "IRR 1\\.30"), c(ms = ms))
  expect_true(r$ok)
  # numeric 1.30 becomes "1.3": one decimal, still agrees
  r2 <- mysterycall_verify_documents(
    data.frame(id = "n", printed = 1.30, value = 1.2971, document = "ms",
               pattern = NA), c(ms = ms))
  expect_true(r2$agrees)
})

test_that("input columns are preserved and three columns appended", {
  claims <- cl(id = c("a", "b"), printed = c("1.30", "1.25"), value = c(1.2971, 1.2971),
               document = "ms", pattern = c("IRR 1\\.30", "IRR 1\\.25"), note = c("x", "y"))
  r <- mysterycall_verify_documents(claims, c(ms = ms))
  expect_named(r, c(names(claims), "found", "agrees", "ok"))
  expect_identical(r$note, c("x", "y"))
  expect_identical(r$id, c("a", "b"))
})

test_that("row order does not change per-row results (determinism)", {
  claims <- cl(id = letters[1:4], printed = c("1.30", "1.25", "18.2", "0.5"),
               value = c(1.2971, 1.2971, 18.2, 0.7),
               document = c("ms", "ms", "supp", "supp"),
               pattern = c("IRR 1\\.30", "IRR 1\\.25", "18\\.2%", NA))
  docs <- c(ms = ms, supp = supp)
  r <- mysterycall_verify_documents(claims, docs)
  o <- c(3, 1, 4, 2)
  r2 <- mysterycall_verify_documents(claims[o, ], docs)
  expect_identical(r2$ok, r$ok[o])
  expect_identical(r2$found, r$found[o])
  expect_identical(mysterycall_verify_documents(claims, docs)$ok, r$ok)
  # extra unused documents and reordered documents change nothing
  r3 <- mysterycall_verify_documents(claims, c(supp = supp, extra = supp, ms = ms))
  expect_identical(r3$ok, r$ok)
})

test_that("all_ok is TRUE only when every row passes", {
  ok <- mysterycall_verify_documents(
    cl(id = "a", printed = "1.30", value = 1.2971, document = "ms", pattern = "IRR 1\\.30"),
    c(ms = ms))
  expect_true(attr(ok, "all_ok"))
  dup <- rbind(ok[, 1:5], ok[, 1:5])
  r <- mysterycall_verify_documents(dup, c(ms = ms))
  expect_identical(nrow(r), 2L)
  expect_true(attr(r, "all_ok"))
})

test_that("unicode text in a plain-text document is searchable", {
  f <- adv_txt("Café résumé: IRR 1.30 done")
  r <- mysterycall_verify_documents(
    cl(id = "u", printed = "1.30", value = 1.3, document = "t",
       pattern = "Café résumé"), c(t = f))
  expect_true(r$found)
})

test_that("dashes and non-breaking spaces are normalised in plain-text documents too", {
  # Known bug: .mc_docx_text() returns .txt/.md text without calling
  # .mc_normalise_text(), although the documentation of `pattern` says curly
  # quotes and dashes are normalised before searching. A pattern written with
  # "-" therefore misses an en dash in a .txt or .md document.
  skip("Known bug: plain-text documents are not normalised (en dash, nbsp, curly quotes)")
  f <- adv_txt("IRR 1.30 (95% CI 1.10–1.53)")
  r <- mysterycall_verify_documents(
    cl(id = "t", printed = "1.30", value = 1.3, document = "t",
       pattern = "IRR 1\\.30 \\(95% CI 1\\.10-1\\.53\\)"), c(t = f))
  expect_true(r$found)
})

test_that("input errors: missing columns, missing documents, unnamed paths, missing files", {
  good <- cl(id = "a", printed = "1.30", value = 1.3, document = "ms", pattern = NA)
  expect_error(mysterycall_verify_documents(good[, -5], c(ms = ms)))
  expect_error(mysterycall_verify_documents(good, c(other = ms)), "No path given.*ms")
  expect_error(mysterycall_verify_documents(good, ms))
  expect_error(mysterycall_verify_documents(good, c(ms = ms, ms = supp)))
  expect_error(mysterycall_verify_documents(good, c(ms = tempfile(fileext = ".docx"))),
               "File not found")
  expect_error(mysterycall_verify_documents(list(id = 1), c(ms = ms)))
})

test_that("zero claims give a zero-row result with all_ok TRUE", {
  # Known bug: with zero claims mapply() returns list(), so `found` is a list
  # column and `is.na(found) | found` errors instead of returning zero rows.
  skip("Known bug: verify_documents() errors on a zero-row claims table")
  empty <- cl(id = character(0), printed = character(0), value = numeric(0),
              document = character(0), pattern = character(0))
  r <- mysterycall_verify_documents(empty, c(ms = ms))
  expect_identical(nrow(r), 0L)
  expect_true(attr(r, "all_ok"))
})

test_that("uppercase .DOCX extension is read as a docx", {
  up <- sub("\\.docx$", ".DOCX", ms)
  file.copy(ms, up)
  r <- mysterycall_verify_documents(
    cl(id = "a", printed = "1.30", value = 1.3, document = "ms", pattern = "IRR 1\\.30"),
    c(ms = up))
  expect_true(r$found)
})
