mk_exp <- function() {
  data.frame(npi = c("a", "a", "b", "c", "d"),
             pe = c(1, 1, 1, 0, 0),
             acquired = as.Date(c("2025-01-01", "2025-01-01", "2025-03-01", NA, "2026-01-01")),
             called = as.Date(c("2025-06-01", "2025-06-03", "2025-03-01", "2025-06-01", "2025-06-01")))
}

test_that("valid design passes and returns per-unit audit invisibly", {
  expect_invisible(a <- mysterycall_check_exposure_timing(mk_exp(), "npi", "pe", 1, "acquired", "called"))
  expect_equal(nrow(a), 4L)
  expect_true(all(is.na(a$problem)))
  expect_equal(a$first_call[a$unit == "a"], as.Date("2025-06-01"))
})

test_that("private_equity failure: control acquired before its call is caught", {
  d <- mk_exp()
  d$acquired[d$npi == "d"] <- as.Date("2025-05-01")
  expect_error(mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called"),
               "d: control unit exposed on or before its call")
})

test_that("control acquired on the call date is misclassified", {
  d <- mk_exp()
  d$acquired[d$npi == "d"] <- as.Date("2025-06-01")
  expect_error(mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called"), "d:")
})

test_that("exposed unit acquired after a call, or with no date, fails", {
  d <- mk_exp()
  d$acquired[d$npi == "a"] <- as.Date("2025-06-02")
  expect_error(mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called"),
               "a: exposed unit exposed after its call")
  d <- mk_exp()
  d$acquired[d$npi == "b"] <- NA
  expect_error(mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called"),
               "b: exposed unit has no exposure date")
})

test_that("all failing units are listed together", {
  d <- mk_exp()
  d$acquired[d$npi == "b"] <- NA
  d$acquired[d$npi == "c"] <- as.Date("2024-01-01")
  err <- tryCatch(mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called"),
                  error = conditionMessage)
  expect_match(err, "2 unit")
  expect_match(err, "b:")
  expect_match(err, "c:")
})

test_that("hostile inputs", {
  d <- mk_exp()
  d$called[1] <- NA
  expect_error(mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called"), "missing call date")
  d <- mk_exp()
  d$pe[2] <- 0
  expect_error(mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called"), "both arms")
  d <- mk_exp()
  d$acquired[2] <- as.Date("2024-12-01")
  expect_error(mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called"), "more than one")
  expect_error(mysterycall_check_exposure_timing(mk_exp()[0, ], "npi", "pe", 1, "acquired", "called"))
  expect_error(mysterycall_check_exposure_timing(mk_exp(), "npi", "nope", 1, "acquired", "called"))
  d <- mk_exp()
  d$npi[1] <- NA
  expect_error(mysterycall_check_exposure_timing(d, "npi", "pe", 1, "acquired", "called"), "missing")
})

test_that("factor arm and character dates work", {
  d <- mk_exp()
  d$pe <- factor(ifelse(d$pe == 1, "PE", "ctrl"))
  d$acquired <- as.character(d$acquired)
  d$called <- as.character(d$called)
  expect_silent(mysterycall_check_exposure_timing(d, "npi", "pe", "PE", "acquired", "called"))
})
