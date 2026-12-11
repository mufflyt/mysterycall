# Error class 13: a combined field joined with ", " and split on ",".

test_that("pack/unpack round-trips hostile content exactly", {
  d <- data.frame(
    a = c("Smith, MD", "say \"no\"", "line1\nline2\r\n", "", NA, "100%", "%3B;%25", "Muñoz 東京 ✓", "NA", "%NA"),
    b = c(",", ";", ", ", NA, "", "a,b;c", "\\", "' quote", "x", "y"),
    stringsAsFactors = FALSE)
  p <- mysterycall_pack_fields(d, c("a", "b"))
  expect_false(any(grepl("\n", p)))
  back <- mysterycall_unpack_fields(p, c("a", "b"))
  expect_identical(back, d)
  # The naive scheme breaks on the first row.
  naive <- strsplit(paste(d$a, d$b, sep = ", "), ",")
  expect_false(identical(naive[[1]], c(d$a[1], d$b[1])))
})

test_that("a single column and all-NA rows round-trip", {
  d <- data.frame(x = c(NA, "", ";;", "a"), stringsAsFactors = FALSE)
  expect_identical(mysterycall_unpack_fields(mysterycall_pack_fields(d, "x"), "x"), d)
  d2 <- data.frame(x = c(NA_character_, NA), y = c(NA_character_, NA))
  expect_identical(mysterycall_unpack_fields(mysterycall_pack_fields(d2, c("x", "y")), c("x", "y")), d2)
})

test_that("non-character columns come back as their character form", {
  d <- data.frame(n = c(1.5, NA), f = factor(c("u", "v")))
  back <- mysterycall_unpack_fields(mysterycall_pack_fields(d, c("n", "f")), c("n", "f"))
  expect_identical(back$n, c("1.5", NA))
  expect_identical(back$f, c("u", "v"))
})

test_that("unpack refuses the wrong field count and NA input", {
  expect_error(mysterycall_unpack_fields(c("a;b", "a"), c("x", "y")), "1 element")
  expect_error(mysterycall_unpack_fields(NA_character_, "x"), "never NA")
})
