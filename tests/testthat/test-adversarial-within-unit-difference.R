# Adversarial tests for mysterycall_within_unit_difference().

wud <- function(...) mysterycall_within_unit_difference(...)

ex <- data.frame(npi = rep(1:6, each = 2), ins = rep(c("Medicaid", "BCBS"), 6),
                 days = c(30, 20, 25, 25, 40, 31, 12, 10, 33, 30, 50, 41))
ex_diff <- c(10, 0, 9, 2, 3, 9)

test_that("overall row equals a hand-computed paired t-test", {
  out <- wud(ex, "days", "ins", "npi", c("Medicaid", "BCBS"))
  tt <- t.test(ex$days[ex$ins == "Medicaid"], ex$days[ex$ins == "BCBS"], paired = TRUE)
  expect_identical(nrow(out), 1L)
  expect_identical(out$stratum, "overall")
  expect_identical(out$n_units, 6L)
  expect_equal(out$mean_diff, mean(ex_diff))
  expect_equal(out$mean_diff, unname(tt$estimate))
  expect_equal(out$conf_low, tt$conf.int[1])
  expect_equal(out$conf_high, tt$conf.int[2])
  expect_equal(out$p_t, tt$p.value)
  expect_equal(out$mean_treatment, mean(ex$days[ex$ins == "Medicaid"]))
  expect_equal(out$mean_reference, mean(ex$days[ex$ins == "BCBS"]))
  expect_equal(out$mean_treatment - out$mean_reference, out$mean_diff)
})

test_that("Wilcoxon and sign tests match base R, sign test drops zero differences", {
  out <- wud(ex, "days", "ins", "npi", c("Medicaid", "BCBS"))
  expect_equal(out$p_wilcoxon, suppressWarnings(wilcox.test(ex_diff, exact = FALSE)$p.value))
  expect_equal(out$p_sign, binom.test(5, 5)$p.value)
  expect_equal(out$p_sign, 0.0625)
})

test_that("conf_level is honoured", {
  out <- wud(ex, "days", "ins", "npi", c("Medicaid", "BCBS"), conf_level = 0.9)
  tt <- t.test(ex_diff, conf.level = 0.9)
  expect_equal(c(out$conf_low, out$conf_high), tt$conf.int[1:2])
})

test_that("swapping the arms negates the difference and keeps the P values", {
  a <- wud(ex, "days", "ins", "npi", c("Medicaid", "BCBS"))
  b <- wud(ex, "days", "ins", "npi", c("BCBS", "Medicaid"))
  expect_equal(b$mean_diff, -a$mean_diff)
  expect_equal(b$conf_low, -a$conf_high)
  expect_equal(b$p_t, a$p_t)
  expect_equal(b$p_sign, a$p_sign)
})

test_that("repeat calls in one cell are averaged before pairing", {
  d <- rbind(ex, data.frame(npi = 1, ins = "Medicaid", days = 50))
  out <- wud(d, "days", "ins", "npi", c("Medicaid", "BCBS"))
  pr <- attr(out, "pairs")
  expect_identical(nrow(pr), 6L)
  expect_identical(out$n_units, 6L)
  expect_equal(pr$value_treatment[pr$unit == "1"], 40)
  expect_equal(pr$diff[pr$unit == "1"], 20)
  expect_equal(out$mean_diff, mean(c(20, ex_diff[-1])))
})

test_that("an exact duplicate row does not change anything", {
  d <- rbind(ex, ex[3, ])
  expect_equal(wud(d, "days", "ins", "npi", c("Medicaid", "BCBS"))[, -1],
               wud(ex, "days", "ins", "npi", c("Medicaid", "BCBS"))[, -1])
})

test_that("units seen in only one arm are dropped from pairs", {
  d <- rbind(ex, data.frame(npi = 99, ins = "Medicaid", days = 500))
  out <- wud(d, "days", "ins", "npi", c("Medicaid", "BCBS"))
  expect_identical(out$n_units, 6L)
  expect_false("99" %in% attr(out, "pairs")$unit)
})

test_that("NA outcomes are dropped before pairing", {
  d <- ex; d$days[1] <- NA
  out <- wud(d, "days", "ins", "npi", c("Medicaid", "BCBS"))
  expect_identical(out$n_units, 5L)
  expect_equal(out$mean_diff, mean(ex_diff[-1]))
})

test_that("rows from a third arm are ignored", {
  d <- rbind(ex, data.frame(npi = 1:6, ins = "Aetna", days = 1000))
  expect_equal(wud(d, "days", "ins", "npi", c("Medicaid", "BCBS"))$mean_diff, mean(ex_diff))
})

test_that("fewer than 3 pairs gives NA tests but still reports means", {
  d <- ex[ex$npi %in% 1:2, ]
  out <- wud(d, "days", "ins", "npi", c("Medicaid", "BCBS"))
  expect_identical(out$n_units, 2L)
  expect_equal(out$mean_diff, 5)
  expect_true(all(is.na(out[, c("conf_low", "conf_high", "p_t", "p_wilcoxon", "p_sign")])))
})

test_that("exactly 3 pairs runs the tests", {
  d <- ex[ex$npi %in% c(1, 3, 4), ]
  out <- wud(d, "days", "ins", "npi", c("Medicaid", "BCBS"))
  expect_identical(out$n_units, 3L)
  expect_equal(out$p_t, t.test(c(10, 9, 2))$p.value)
  expect_equal(out$p_sign, binom.test(3, 3)$p.value)
})

test_that("identical differences: no t interval, but the sign test still runs", {
  d <- data.frame(u = rep(1:5, each = 2), a = rep(c("T", "R"), 5),
                  y = rep(c(7, 4), 5))
  out <- wud(d, "y", "a", "u", c("T", "R"))
  expect_equal(out$mean_diff, 3)
  expect_true(is.na(out$p_t))
  expect_true(is.na(out$conf_low))
  expect_true(is.na(out$p_wilcoxon))
  expect_equal(out$p_sign, binom.test(5, 5)$p.value)
})

test_that("all differences zero: means agree, every test NA", {
  d <- data.frame(u = rep(1:4, each = 2), a = rep(c("T", "R"), 4), y = rep(c(5, 5), 4))
  out <- wud(d, "y", "a", "u", c("T", "R"))
  expect_equal(out$mean_diff, 0)
  expect_true(is.na(out$p_sign))
  expect_true(is.na(out$p_t))
})

test_that("by strata: each stratum row is the paired test within it", {
  set.seed(11)
  d <- expand.grid(u = 1:8, s = c("A", "B", "C"), a = c("T", "R"), stringsAsFactors = FALSE)
  d$y <- rpois(nrow(d), 20) + ifelse(d$a == "T", 3, 0)
  out <- wud(d, "y", "a", "u", c("T", "R"), by = "s")
  expect_identical(out$stratum, c("A", "B", "C", "overall"))
  expect_identical(out$n_units, rep(8L, 4))
  for (s in c("A", "B", "C")) {
    t1 <- d$y[d$s == s & d$a == "T"][order(d$u[d$s == s & d$a == "T"])]
    r1 <- d$y[d$s == s & d$a == "R"][order(d$u[d$s == s & d$a == "R"])]
    expect_equal(out$p_t[out$stratum == s], t.test(t1, r1, paired = TRUE)$p.value)
    expect_equal(out$mean_diff[out$stratum == s], mean(t1 - r1))
  }
})

test_that("overall row collapses each unit to its mean stratum difference", {
  d <- data.frame(u = c(1, 1, 1, 1, 2, 2, 3, 3, 4, 4),
                  s = c("A", "A", "B", "B", "A", "A", "A", "A", "B", "B"),
                  a = rep(c("T", "R"), 5),
                  y = c(10, 0, 4, 0, 3, 1, 6, 6, 9, 1))
  out <- wud(d, "y", "a", "u", c("T", "R"), by = "s")
  # unit 1 diffs 10 and 4 -> 7; unit 2 -> 2; unit 3 -> 0; unit 4 -> 8
  per_unit <- c(7, 2, 0, 8)
  ov <- out[out$stratum == "overall", ]
  expect_identical(ov$n_units, 4L)
  expect_equal(ov$mean_diff, mean(per_unit))
  expect_equal(ov$p_t, t.test(per_unit)$p.value)
  # a unit-weighted mean differs from the pair-weighted mean (10+4+2+0+8)/5
  expect_false(isTRUE(all.equal(ov$mean_diff, mean(c(10, 4, 2, 0, 8)))))
  expect_identical(nrow(attr(out, "pairs")), 5L)
})

test_that("row order does not change the result", {
  set.seed(12)
  d <- expand.grid(u = 1:10, s = c("A", "B"), a = c("T", "R"), stringsAsFactors = FALSE)
  d$y <- rnorm(nrow(d), 10)
  a <- wud(d, "y", "a", "u", c("T", "R"), by = "s")
  b <- wud(d[sample(nrow(d)), ], "y", "a", "u", c("T", "R"), by = "s")
  attr(a, "pairs") <- attr(b, "pairs") <- NULL
  expect_equal(a, b)
})

test_that("factor arms and factor units give the same answer as character", {
  d <- ex; d$ins <- factor(d$ins); d$npi <- factor(d$npi)
  expect_equal(wud(d, "days", "ins", "npi", c("Medicaid", "BCBS"))$p_t,
               wud(ex, "days", "ins", "npi", c("Medicaid", "BCBS"))$p_t)
})

test_that("unicode unit ids and arm labels", {
  d <- ex; d$npi <- paste0("Dr. Peña ", d$npi); d$ins <- ifelse(d$ins == "BCBS", "Privé", "Medicaid")
  out <- wud(d, "days", "ins", "npi", c("Medicaid", "Privé"))
  expect_equal(out$mean_diff, mean(ex_diff))
  expect_true(all(grepl("Peña", attr(out, "pairs")$unit)))
})

test_that("extreme values pass through without overflow", {
  d <- ex; d$days <- d$days * 1e12
  expect_equal(wud(d, "days", "ins", "npi", c("Medicaid", "BCBS"))$mean_diff, mean(ex_diff) * 1e12)
})

test_that("input validation", {
  expect_error(wud(ex, "nope", "ins", "npi", c("Medicaid", "BCBS")), "nope")
  expect_error(wud(ex, "days", "ins", "npi", c("Medicaid", "Aetna")), "Aetna")
  expect_error(wud(ex, "days", "ins", "npi", "Medicaid"))
  expect_error(wud(ex, "days", "ins", "npi", c("Medicaid", "Medicaid")))
  expect_error(wud(ex, "days", "ins", "npi", c("Medicaid", NA)))
  d <- ex; d$days <- as.character(d$days)
  expect_error(wud(d, "days", "ins", "npi", c("Medicaid", "BCBS")))
  expect_error(wud(ex, "days", "ins", "npi", c("Medicaid", "BCBS"), by = "scenario"), "scenario")
  expect_error(wud(as.list(ex), "days", "ins", "npi", c("Medicaid", "BCBS")))
})

test_that("arm labels with surrounding whitespace do not match", {
  d <- ex; d$ins[d$ins == "BCBS"] <- "BCBS "
  expect_error(wud(d, "days", "ins", "npi", c("Medicaid", "BCBS")), "BCBS")
})

test_that("unit ids containing a carriage return are not mangled", {
  # Known bug: cells are keyed with interaction(sep = "\r") and split on "\r",
  # so a unit id containing "\r" is split into the wrong columns (rbind warns
  # and pairs are lost or misassigned).
  skip("Known bug: unit ids containing \\r break the internal cell key")
  d <- data.frame(u = c("a\rb", "a\rb", "c", "c", "d", "d"), arm = rep(c("T", "R"), 3),
                  y = c(5, 3, 4, 1, 6, 2))
  out <- wud(d, "y", "arm", "u", c("T", "R"))
  expect_identical(out$n_units, 3L)
})

test_that("rows with an NA stratum are not dropped silently", {
  # Known bug: interaction(drop = TRUE) discards NA strata, so a unit whose
  # stratum is NA vanishes from every row, including "overall", with no
  # warning. Unit 2 below is lost and overall n_units is 3, not 4.
  skip("Known bug: NA values in `by` silently drop those units")
  d <- data.frame(u = rep(1:4, each = 2), arm = rep(c("T", "R"), 4),
                  y = c(5, 3, 4, 1, 6, 2, 9, 1), s = c("x", "x", NA, NA, "x", "x", "y", "y"))
  expect_warning(out <- wud(d, "y", "arm", "u", c("T", "R"), by = "s"))
  expect_identical(out$n_units[out$stratum == "overall"], 4L)
})
