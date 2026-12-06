make_docx <- function(body_xml) {
  dir <- tempfile("fx"); dir.create(file.path(dir, "word"), recursive = TRUE)
  writeLines(paste0('<?xml version="1.0" encoding="UTF-8"?><w:document xmlns:w="w"><w:body>',
                    body_xml, '</w:body></w:document>'),
             file.path(dir, "word", "document.xml"), useBytes = TRUE)
  out <- tempfile(fileext = ".docx")
  old <- setwd(dir); on.exit(setwd(old))
  utils::zip(out, "word/document.xml", flags = "-q")
  out
}
p <- function(...) paste0("<w:p><w:r><w:t>", paste0(...), "</w:t></w:r></w:p>")

ms <- make_docx(paste0(
  "<w:p><w:r><w:t>Wait IRR </w:t></w:r>",
  "<w:del w:id='1'><w:r><w:delText>1.25</w:delText></w:r></w:del>",
  "<w:ins w:id='2'><w:r><w:t>1.30</w:t></w:r></w:ins>",
  "<w:r><w:t> (95% CI 1.10–1.53), P &lt;.001.</w:t></w:r></w:p>",
  p("Calls were placed on business days, excluding federal holidays.")))

test_that("tracked changes are accepted when reading a docx", {
  txt <- mysterycall:::.mc_docx_text(ms)
  expect_match(txt, "IRR 1.30 (95% CI 1.10-1.53), P <.001.", fixed = TRUE)
  expect_false(grepl("1.25", txt, fixed = TRUE))
})

test_that("precision agreement handles rounding and '<'", {
  expect_identical(mysterycall_agrees_at_precision(
    c("1.30", "1.3", "<.001", "< 0.001", "0.18"), c(1.2971, 1.34, 0.0004, 0.002, 0.1851)),
    c(TRUE, TRUE, TRUE, FALSE, FALSE))
})

test_that("claims are found and checked against the analysis", {
  claims <- data.frame(
    id = c("irr", "p", "stale"), printed = c("1.30", "<.001", "1.25"),
    value = c(1.2971, 0.0002, 1.2971), document = "ms",
    pattern = c("IRR 1\\.30", "P <\\.001", "IRR 1\\.25"))
  r <- mysterycall_verify_documents(claims, c(ms = ms))
  expect_identical(r$found, c(TRUE, TRUE, FALSE))   # deleted text does not count
  expect_identical(r$agrees, c(TRUE, TRUE, FALSE))
  expect_false(attr(r, "all_ok"))
  expect_error(mysterycall_verify_documents(claims, c(other = ms)), "No path")
})

test_that("ratio CI identities", {
  r <- mysterycall_check_ratio_ci(c(1.30, 1.30), c(1.10, 0.95), c(1.53, 1.53), p = c(0.002, 0.01))
  expect_identical(r$midpoint_ok, c(TRUE, FALSE))
  expect_identical(r$ci_p_ok, c(TRUE, FALSE))
})

test_that("STROBE quotes are matched after normalising quotes and dashes", {
  ck <- make_docx(paste0(
    p("Item 6: “Calls were placed on business days, excluding federal holidays.”"),
    p("Item 12: “A chi-square test compared the arms.”"),
    p("Done: “yes”")))
  r <- mysterycall_audit_strobe_quotes(ck, ms)
  expect_identical(r$found, c(TRUE, FALSE))
  expect_false(attr(r, "all_ok"))
})
