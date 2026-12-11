# Error class 11: samples drawn without a seed, and arms joined on physician
# name.

rng_untouched <- function(expr) {
  set.seed(99); before <- .Random.seed
  force(expr)
  identical(.Random.seed, before)
}

test_that("assignment and matching helpers leave the global RNG alone", {
  pair <- rep(1:6, each = 2); group <- rep(c("A", "B"), 6)
  expect_true(rng_untouched(mysterycall_assign_blinded_slots(pair, group, seed = 3)))
  expect_identical(mysterycall_assign_blinded_slots(pair, group, seed = 3),
                   mysterycall_assign_blinded_slots(pair, group, seed = 3))
})

test_that("split_and_save is reproducible from its seed and leaves the RNG alone", {
  skip_if_not_installed("openxlsx")
  d <- data.frame(for_redcap = 1:8, id = 1:8, doctor_id = as.character(1:8),
                  insurance = rep(c("Medicaid", "Blue Cross/Blue Shield"), 4))
  dir1 <- withr::local_tempdir(); dir2 <- withr::local_tempdir()
  ok <- rng_untouched(suppressMessages(mysterycall_split_and_save(d, dir1, c("ann", "bo"), seed = 5)))
  expect_true(ok)
  suppressMessages(mysterycall_split_and_save(d, dir2, c("ann", "bo"), seed = 5))
  read <- function(dir) openxlsx::read.xlsx(list.files(dir, "^ann_", full.names = TRUE))$doctor_id
  expect_identical(read(dir1), read(dir2))
})

test_that("safe joins refuse a name-only key unless allowed", {
  a <- data.frame(last = c("Lee", "Ng"), x = 1:2)
  b <- data.frame(last = c("Lee", "Ng"), y = 3:4)
  expect_error(mysterycall_safe_left_join(a, b, by = "last"), "name only")
  expect_error(mysterycall_safe_inner_join(a, b, by = c(last = "last")), "name only")
  expect_no_error(suppressMessages(mysterycall_safe_left_join(a, b, by = "last",
                                                              allow_name_key = TRUE)))
  a$npi <- c("1", "2"); b$npi <- c("1", "2")
  expect_no_error(suppressMessages(mysterycall_safe_left_join(a, b, by = c("npi", "last"))))
})
