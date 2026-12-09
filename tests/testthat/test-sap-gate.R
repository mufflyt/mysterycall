# mysterycall_read_sap(), mysterycall_sap_hash(), mysterycall_gate_sap()

write_lock <- function(lines) {
  p <- tempfile(fileext = ".lock")
  writeLines(lines, p, useBytes = TRUE)
  p
}

base_lines <- c(
  "# frozen plan",
  "",
  "primary_formula  = days ~ arm * insurance + (1 | pair)",
  "primary_family   = nbinom2",
  "primary_subset   = obtained == 1",
  "primary_estimand = arm:insurance",
  "primary_scale    = incidence rate ratio",
  "secondary_formula = obtained ~ arm + (1 | pair)"
)

freeze <- function(lines) {
  p <- write_lock(lines)
  h <- mysterycall_sap_hash(p)
  writeLines(c(lines, paste0("# sha256 = ", h)), p, useBytes = TRUE)
  p
}

# ---- read_sap: parsing --------------------------------------------------------

test_that("read_sap parses key = value into a named character list", {
  sap <- mysterycall_read_sap(write_lock(base_lines))
  expect_type(sap, "list")
  expect_named(sap, c("primary_formula", "primary_family", "primary_subset",
                      "primary_estimand", "primary_scale", "secondary_formula"))
  expect_identical(sap$primary_family, "nbinom2")
  expect_identical(sap$primary_estimand, "arm:insurance")
  expect_identical(sap$primary_scale, "incidence rate ratio")
  expect_true(all(vapply(sap, is.character, logical(1))))
})

test_that("read_sap splits on the first '=' only, so values may contain '='", {
  sap <- mysterycall_read_sap(write_lock(base_lines))
  expect_identical(sap$primary_subset, "obtained == 1")
  sap2 <- mysterycall_read_sap(write_lock("a = b = c"))
  expect_identical(sap2$a, "b = c")
})

test_that("read_sap trims whitespace around keys and values, including tabs", {
  sap <- mysterycall_read_sap(write_lock(c("   k1   =   v1   ", "\tk2\t=\tv2\t")))
  expect_identical(sap$k1, "v1")
  expect_identical(sap$k2, "v2")
})

test_that("read_sap ignores comment lines, indented comments and blank lines", {
  sap <- mysterycall_read_sap(write_lock(c("# a = b", "   # c = d", "", "   ", "x = 1")))
  expect_named(sap, "x")
  expect_identical(sap$x, "1")
})

test_that("read_sap keeps an empty value as an empty string", {
  sap <- mysterycall_read_sap(write_lock("k ="))
  expect_identical(sap$k, "")
})

test_that("read_sap preserves unicode values", {
  sap <- mysterycall_read_sap(write_lock("note = café ≤ 5"))
  expect_identical(enc2utf8(sap$note), "café ≤ 5")
})

test_that("read_sap on a file of only comments returns an empty list", {
  sap <- mysterycall_read_sap(write_lock(c("# nothing", "")))
  expect_length(sap, 0L)
})

test_that("read_sap fails on a missing file with a gate error", {
  expect_error(mysterycall_read_sap(file.path(tempdir(), "no-such.lock")),
               "GATE FAILED \\(sap\\).*no frozen analysis plan")
})

test_that("read_sap rejects lines without '='", {
  expect_error(mysterycall_read_sap(write_lock(c("a = 1", "just text"))),
               "without 'key = value'.*just text")
})

test_that("read_sap rejects an empty key", {
  expect_error(mysterycall_read_sap(write_lock(" = value")), "empty key")
})

test_that("read_sap rejects duplicated keys and names them", {
  expect_error(mysterycall_read_sap(write_lock(c("a = 1", "b = 2", "a = 3"))),
               "defined more than once: a")
})

test_that("read_sap validates its arguments", {
  expect_error(mysterycall_read_sap(c("a", "b")))
  expect_error(mysterycall_read_sap(NA_character_))
  expect_error(mysterycall_read_sap(1))
  expect_error(mysterycall_read_sap(write_lock("a = 1"), verify = NA))
  expect_error(mysterycall_read_sap(write_lock("a = 1"), verify = "yes"))
})

# ---- sap_hash -----------------------------------------------------------------

test_that("sap_hash is a 64-character lowercase hex string and is deterministic", {
  skip_if_not_installed("digest")
  p <- write_lock(base_lines)
  h <- mysterycall_sap_hash(p)
  expect_match(h, "^[0-9a-f]{64}$")
  expect_identical(mysterycall_sap_hash(p), h)
  expect_identical(mysterycall_sap_hash(write_lock(base_lines)), h)
})

test_that("sap_hash equals sha256 of the body joined by newlines", {
  skip_if_not_installed("digest")
  p <- write_lock(c("a = 1", "b = 2"))
  expect_identical(mysterycall_sap_hash(p),
                   digest::digest("a = 1\nb = 2", algo = "sha256", serialize = FALSE))
})

test_that("sap_hash excludes the sha256 line itself", {
  skip_if_not_installed("digest")
  p1 <- write_lock(base_lines)
  p2 <- write_lock(c(base_lines, "# sha256 = deadbeef"))
  p3 <- write_lock(c(base_lines, "#sha256=whatever"))
  expect_identical(mysterycall_sap_hash(p1), mysterycall_sap_hash(p2))
  expect_identical(mysterycall_sap_hash(p1), mysterycall_sap_hash(p3))
})

test_that("sap_hash changes on a one-character edit, a comment edit, and whitespace", {
  skip_if_not_installed("digest")
  h <- mysterycall_sap_hash(write_lock(base_lines))
  edited <- base_lines; edited[4] <- "primary_family   = nbinom1"
  expect_false(identical(mysterycall_sap_hash(write_lock(edited)), h))
  com <- base_lines; com[1] <- "# frozen plan!"
  expect_false(identical(mysterycall_sap_hash(write_lock(com)), h))
  ws <- base_lines; ws[4] <- "primary_family    = nbinom2"
  expect_false(identical(mysterycall_sap_hash(write_lock(ws)), h))
})

test_that("sap_hash errors on a missing file", {
  expect_error(mysterycall_sap_hash(file.path(tempdir(), "absent.lock")))
})

# ---- read_sap: hash verification ----------------------------------------------

test_that("a frozen, unedited plan verifies and reads", {
  skip_if_not_installed("digest")
  p <- freeze(base_lines)
  sap <- mysterycall_read_sap(p)
  expect_identical(sap$primary_family, "nbinom2")
  expect_false(any(grepl("sha256", names(sap))))
})

test_that("a one-character edit after freezing fails verification", {
  skip_if_not_installed("digest")
  p <- freeze(base_lines)
  ln <- readLines(p)
  ln[4] <- sub("nbinom2", "nbinom1", ln[4])
  writeLines(ln, p)
  expect_error(mysterycall_read_sap(p), "GATE FAILED \\(sap\\).*edited after it was frozen")
})

test_that("appending a line after freezing fails verification", {
  skip_if_not_installed("digest")
  p <- freeze(base_lines)
  cat("extra = 1\n", file = p, append = TRUE)
  expect_error(mysterycall_read_sap(p), "edited after it was frozen")
})

test_that("verify = FALSE reads an edited frozen plan", {
  skip_if_not_installed("digest")
  p <- freeze(base_lines)
  cat("extra = 1\n", file = p, append = TRUE)
  sap <- mysterycall_read_sap(p, verify = FALSE)
  expect_identical(sap$extra, "1")
})

test_that("an uppercase recorded hash still verifies", {
  skip_if_not_installed("digest")
  p <- write_lock(base_lines)
  h <- toupper(mysterycall_sap_hash(p))
  writeLines(c(base_lines, paste0("# sha256 = ", h)), p)
  expect_identical(mysterycall_read_sap(p)$primary_estimand, "arm:insurance")
})

test_that("a bogus recorded hash fails and reports both hashes", {
  skip_if_not_installed("digest")
  p <- write_lock(c(base_lines, "# sha256 = 0000"))
  expect_error(mysterycall_read_sap(p), "recorded sha256 0000, actual [0-9a-f]{64}")
})

test_that("the hash line may sit anywhere in the file", {
  skip_if_not_installed("digest")
  p <- write_lock(base_lines)
  h <- mysterycall_sap_hash(p)
  writeLines(c(paste0("# sha256 = ", h), base_lines), p)
  expect_identical(mysterycall_read_sap(p)$primary_family, "nbinom2")
})

test_that("a plan without a hash line is read unverified", {
  sap <- mysterycall_read_sap(write_lock(base_lines))
  expect_length(sap, 6L)
})

# ---- gate_sap -----------------------------------------------------------------

sap <- list(
  primary_formula  = "days ~ arm * insurance + (1 | pair)",
  primary_family   = "nbinom2",
  primary_estimand = "arm:insurance",
  nofam_formula    = "y ~ x"
)

test_that("gate_sap passes a matching formula and returns the estimand invisibly", {
  expect_invisible(mysterycall_gate_sap(days ~ arm * insurance + (1 | pair), "primary", sap = sap))
  out <- mysterycall_gate_sap(days ~ arm * insurance + (1 | pair), "primary", sap = sap)
  expect_identical(out, "arm:insurance")
})

test_that("gate_sap returns NULL when the plan has no estimand", {
  expect_null(mysterycall_gate_sap(y ~ x, "nofam", sap = sap))
})

test_that("gate_sap accepts a string formula and whitespace reformatting", {
  expect_identical(mysterycall_gate_sap("days ~ arm * insurance + (1 | pair)", "primary", sap = sap),
                   "arm:insurance")
  expect_identical(mysterycall_gate_sap("  days   ~  arm * insurance +\n (1 | pair) ", "primary",
                                        sap = sap), "arm:insurance")
  expect_identical(mysterycall_gate_sap(days~arm*insurance+(1|pair), "primary", sap = sap),
                   "arm:insurance")
})

test_that("gate_sap fails on reordered terms", {
  expect_error(mysterycall_gate_sap(days ~ insurance * arm + (1 | pair), "primary", sap = sap),
               "GATE FAILED \\(sap\\).*does not match")
})

test_that("gate_sap fails on an added covariate and shows plan and code", {
  e <- expect_error(mysterycall_gate_sap(days ~ arm * insurance + age + (1 | pair), "primary",
                                         sap = sap))
  expect_match(conditionMessage(e), "plan: days ~ arm \\* insurance \\+ \\(1 \\| pair\\)")
  expect_match(conditionMessage(e), "code: days ~ arm \\* insurance \\+ age")
})

test_that("gate_sap fails on main effects in place of the interaction", {
  expect_error(mysterycall_gate_sap(days ~ arm + insurance + (1 | pair), "primary", sap = sap),
               "does not match")
})

test_that("gate_sap fails on a different outcome", {
  expect_error(mysterycall_gate_sap(wait ~ arm * insurance + (1 | pair), "primary", sap = sap),
               "does not match")
})

test_that("gate_sap is case sensitive", {
  expect_error(mysterycall_gate_sap(Days ~ arm * insurance + (1 | pair), "primary", sap = sap),
               "does not match")
})

test_that("gate_sap fails when the key is absent", {
  expect_error(mysterycall_gate_sap(y ~ x, "tertiary", sap = sap),
               "no entry 'tertiary_formula'")
})

test_that("gate_sap checks family when both sides name one", {
  expect_identical(mysterycall_gate_sap(days ~ arm * insurance + (1 | pair), "primary",
                                        family = "nbinom2", sap = sap), "arm:insurance")
  expect_identical(mysterycall_gate_sap(days ~ arm * insurance + (1 | pair), "primary",
                                        family = " nbinom2 ", sap = sap), "arm:insurance")
  expect_error(mysterycall_gate_sap(days ~ arm * insurance + (1 | pair), "primary",
                                    family = "poisson", sap = sap),
               "family: plan says nbinom2, code uses poisson")
})

test_that("gate_sap does not check family when the plan names none", {
  expect_null(mysterycall_gate_sap(y ~ x, "nofam", family = "anything", sap = sap))
})

test_that("gate_sap reads a plan from a path", {
  p <- write_lock(base_lines)
  expect_identical(mysterycall_gate_sap(days ~ arm * insurance + (1 | pair), "primary",
                                        "nbinom2", sap = p), "arm:insurance")
  expect_error(mysterycall_gate_sap(days ~ arm + (1 | pair), "primary", sap = p), "does not match")
})

test_that("gate_sap reads a frozen plan from a path and refuses an edited one", {
  skip_if_not_installed("digest")
  p <- freeze(base_lines)
  expect_identical(mysterycall_gate_sap(days ~ arm * insurance + (1 | pair), "primary", sap = p),
                   "arm:insurance")
  cat("x = 1\n", file = p, append = TRUE)
  expect_error(mysterycall_gate_sap(days ~ arm * insurance + (1 | pair), "primary", sap = p),
               "edited after it was frozen")
})

test_that("gate_sap is idempotent: repeated calls give the same result", {
  a <- mysterycall_gate_sap(days ~ arm * insurance + (1 | pair), "primary", sap = sap)
  b <- mysterycall_gate_sap(days ~ arm * insurance + (1 | pair), "primary", sap = sap)
  expect_identical(a, b)
})

test_that("gate_sap validates its arguments", {
  f <- days ~ arm * insurance + (1 | pair)
  expect_error(mysterycall_gate_sap(f, "", sap = sap))
  expect_error(mysterycall_gate_sap(f, NA_character_, sap = sap))
  expect_error(mysterycall_gate_sap(f, c("a", "b"), sap = sap))
  expect_error(mysterycall_gate_sap(f, "primary", family = 1, sap = sap))
  expect_error(mysterycall_gate_sap(f, "primary", sap = list(1, 2)))
  expect_error(mysterycall_gate_sap(1, "primary", sap = sap), "formula")
  expect_error(mysterycall_gate_sap(c("a ~ b", "c ~ d"), "primary", sap = sap), "formula")
  expect_error(mysterycall_gate_sap(f, "primary"))
})
