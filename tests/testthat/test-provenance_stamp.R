test_that("stamp keeps the value and adds a stable hash", {
  a <- mysterycall_stamp(1.30, days ~ insurance + (1 | npi), "2026-08-01", "us_federal")
  expect_equal(as.numeric(a), 1.30)
  s <- attr(a, "mysterycall_stamp")
  expect_match(s$hash, "^[0-9a-f]{12}$")
  b <- mysterycall_stamp("18%", "days ~ insurance + (1 | npi)", as.Date("2026-08-01"), "us_federal")
  expect_identical(attr(b, "mysterycall_stamp")$hash, s$hash)
})

test_that("check passes for one run and names the stale value otherwise", {
  a <- mysterycall_stamp(1.30, "days ~ insurance", "2026-08-01")
  b <- mysterycall_stamp(data.frame(x = 1), "days ~ insurance", "2026-08-01")
  old <- mysterycall_stamp(1.25, "days ~ insurance", "2026-05-01")
  expect_identical(mysterycall_check_stamps(abstract = a, table2 = b),
                   attr(a, "mysterycall_stamp")$hash)
  expect_silent(mysterycall_check_stamps(list(abstract = a, table2 = b)))
  expect_error(mysterycall_check_stamps(abstract = a, sdc1 = old), "sdc1: .*2026-05-01")
  expect_error(mysterycall_check_stamps(abstract = a, sdc2 = 1.3), "Unstamped value\\(s\\): sdc2")
})
