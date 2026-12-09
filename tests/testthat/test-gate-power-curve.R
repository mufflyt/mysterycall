# mysterycall_gate_power_curve()

gpc <- mysterycall_gate_power_curve

curve <- data.frame(pairs = c(100, 150, 200),
                    physicians = c(200, 300, 400),
                    calls = c(400, 600, 800),
                    power = c(0.52, 0.71, 0.84))

test_that("a consistent table passes and is returned invisibly and unchanged", {
  expect_invisible(gpc(curve))
  expect_identical(gpc(curve), curve)
})

test_that("power exactly 0 and exactly 1 are valid", {
  c2 <- curve; c2$power <- c(0, 0.5, 1)
  expect_identical(gpc(c2), c2)
})

test_that("power outside [0, 1] fails and names the rows", {
  for (bad in c(-0.0001, 1.0001, 2, -1)) {
    c2 <- curve; c2$power[2] <- bad
    expect_error(gpc(c2), "GATE FAILED \\(power curve\\).*1 row\\(s\\) have power outside \\[0, 1\\]; row\\(s\\): 2",
                 info = bad)
  }
})

test_that("NA, NaN, Inf and -Inf power fail as non-finite", {
  for (bad in list(NA_real_, NaN, Inf, -Inf)) {
    c2 <- curve; c2$power[3] <- bad
    expect_error(gpc(c2), "1 row\\(s\\) have missing or non-finite power; row\\(s\\): 3",
                 info = format(bad))
  }
})

test_that("several bad power rows are all listed", {
  c2 <- curve; c2$power <- c(NA, 0.5, NaN)
  expect_error(gpc(c2), "2 row\\(s\\).*row\\(s\\): 1, 3")
})

test_that("non-numeric power text fails as non-finite", {
  c2 <- curve; c2$power <- c("0.5", "high", "0.8")
  expect_error(gpc(c2), "non-finite power; row\\(s\\): 2")
})

test_that("character numbers are accepted", {
  c2 <- curve; c2[] <- lapply(c2, as.character)
  expect_identical(gpc(c2), c2)
})

test_that("factor columns are read by label, not by level code", {
  c2 <- curve
  c2$pairs <- factor(c("100", "150", "200"))
  c2$power <- factor(c("0.52", "0.71", "0.84"))
  expect_identical(gpc(c2), c2)
  c3 <- curve; c3$physicians <- factor(c("200", "300", "400"))
  expect_identical(gpc(c3), c3)
})

test_that("NA pairs fail instead of passing silently", {
  c2 <- curve; c2$pairs[2] <- NA
  expect_error(gpc(c2), "1 row\\(s\\) have a missing, non-finite, or negative pairs; row\\(s\\): 2")
})

test_that("NA physicians and NA calls fail", {
  c2 <- curve; c2$physicians[1] <- NA
  expect_error(gpc(c2), "negative physicians; row\\(s\\): 1")
  c3 <- curve; c3$calls[3] <- NA
  expect_error(gpc(c3), "negative calls; row\\(s\\): 3")
})

test_that("Inf and negative counts fail", {
  c2 <- curve; c2$pairs[1] <- Inf
  expect_error(gpc(c2), "negative pairs")
  c3 <- curve; c3$pairs[1] <- -100; c3$physicians[1] <- -200; c3$calls[1] <- -400
  expect_error(gpc(c3), "negative pairs; row\\(s\\): 1")
})

test_that("zero counts are consistent", {
  c2 <- data.frame(pairs = 0, physicians = 0, calls = 0, power = 0.05)
  expect_identical(gpc(c2), c2)
})

test_that("physicians != 2 x pairs fails (grid edited, derived not regenerated)", {
  c2 <- curve; c2$pairs[2] <- 175
  expect_error(gpc(c2), "1 row\\(s\\): physicians != 2 x pairs; row\\(s\\): 2")
})

test_that("physicians off by one fails", {
  c2 <- curve; c2$physicians[3] <- 401; c2$calls[3] <- 802
  expect_error(gpc(c2), "physicians != 2 x pairs; row\\(s\\): 3")
})

test_that("calls != arms x physicians fails", {
  c2 <- curve; c2$calls[1] <- 401
  expect_error(gpc(c2), "1 row\\(s\\): calls != 2 x physicians; row\\(s\\): 1")
})

test_that("calls equal to physicians (one arm counted) fails with arms = 2", {
  c2 <- curve; c2$calls <- c2$physicians
  expect_error(gpc(c2), "3 row\\(s\\): calls != 2 x physicians; row\\(s\\): 1, 2, 3")
})

test_that("power is checked before counts", {
  c2 <- curve; c2$power[1] <- NA; c2$pairs[2] <- 1
  expect_error(gpc(c2), "non-finite power")
})

test_that("per_unit and arms change the identities", {
  c2 <- data.frame(pairs = c(10, 20), physicians = c(30, 60), calls = c(90, 180),
                   power = c(0.4, 0.6))
  expect_identical(gpc(c2, per_unit = 3, arms = 3), c2)
  expect_error(gpc(c2), "physicians != 2 x pairs")
  expect_error(gpc(c2, per_unit = 3), "calls != 2 x physicians")
  c3 <- data.frame(pairs = 5, physicians = 5, calls = 5, power = 0.3)
  expect_identical(gpc(c3, per_unit = 1, arms = 1), c3)
})

test_that("tolerance boundary: inside passes, outside fails", {
  c2 <- curve; c2$physicians[1] <- 200 + 5e-9; c2$calls[1] <- 400 + 1e-8
  expect_identical(gpc(c2), c2)
  c3 <- curve; c3$physicians[1] <- 200 + 1e-6; c3$calls[1] <- 2 * c3$physicians[1]
  expect_error(gpc(c3), "physicians != 2 x pairs")
  expect_identical(gpc(c3, tol = 1e-5), c3)
})

test_that("custom column names work and appear in messages", {
  c2 <- setNames(curve, c("Pairs", "Physicians", "Total_Calls", "Power"))
  expect_identical(gpc(c2, "Pairs", "Physicians", "Total_Calls", "Power"), c2)
  c2$Total_Calls[2] <- 1
  expect_error(gpc(c2, "Pairs", "Physicians", "Total_Calls", "Power"),
               "Total_Calls != 2 x Physicians; row\\(s\\): 2")
})

test_that("missing columns fail and are all named", {
  expect_error(gpc(curve[, c("pairs", "power")]),
               "missing column\\(s\\): physicians, calls")
  expect_error(gpc(curve), NA)
  expect_error(gpc(setNames(curve, toupper(names(curve)))), "missing column")
})

test_that("extra columns are ignored", {
  c2 <- cbind(curve, label = c("a", "b", "c"))
  expect_identical(gpc(c2), c2)
})

test_that("more than ten failing rows are truncated to ten in the message", {
  n <- 12
  c2 <- data.frame(pairs = 1:n, physicians = 2 * (1:n), calls = 4 * (1:n), power = NA)
  e <- expect_error(gpc(c2))
  expect_match(conditionMessage(e), "12 row\\(s\\).*1, 2, 3, 4, 5, 6, 7, 8, 9, 10\\. ")
  expect_false(grepl("11", conditionMessage(e)))
})

test_that("idempotent", {
  expect_identical(gpc(gpc(curve)), curve)
})

test_that("arguments are validated", {
  expect_error(gpc(curve[0, ]))
  expect_error(gpc(list(a = 1)))
  expect_error(gpc(curve, pairs_col = c("a", "b")))
  expect_error(gpc(curve, pairs_col = NA_character_))
  expect_error(gpc(curve, per_unit = 0))
  expect_error(gpc(curve, per_unit = Inf))
  expect_error(gpc(curve, arms = NA))
  expect_error(gpc(curve, arms = c(1, 2)))
  expect_error(gpc(curve, tol = -1))
  expect_error(gpc(curve, tol = "a"))
})
