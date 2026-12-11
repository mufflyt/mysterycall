# Bug: withr was in Suggests but called unguarded (withr::local_seed etc.)
# from package code, so a user without withr installed hit an error at run
# time. It must be a hard dependency.

desc_deps <- function(field) {
  path <- system.file("DESCRIPTION", package = "mysterycall")
  if (!nzchar(path)) path <- test_path("..", "..", "DESCRIPTION")
  raw <- read.dcf(path, fields = field)[1, 1]
  if (is.na(raw)) return(character())
  trimws(sub("\\(.*", "", strsplit(raw, ",")[[1]]))
}

test_that("withr is in Imports, not Suggests", {
  expect_true("withr" %in% desc_deps("Imports"))
  expect_false("withr" %in% desc_deps("Suggests"))
})

