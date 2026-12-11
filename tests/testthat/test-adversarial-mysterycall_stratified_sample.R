# Adversarial tests for mysterycall_stratified_sample() (multi-column strata,
# dedup_col, shortfall attribute, RNG handling, backward compatibility)

make_df <- function() {
  data.frame(
    id        = 1:240,
    specialty = rep(c("Oto", "Uro", "Derm"), c(100, 80, 60)),
    region    = rep(c("West", "East"), 120),
    npi       = rep(1:200, length.out = 240),
    aux       = rep(c(NA, 1), 120),
    stringsAsFactors = FALSE
  )
}

test_that("single group_col is unchanged from the original implementation", {
  original <- function(data, group_col, n_per_group, seed = NULL) {
    if (!is.null(seed)) withr::local_seed(seed)
    groups <- split(seq_len(nrow(data)), data[[group_col]])
    idx <- unlist(lapply(groups, function(rows) {
      if (length(rows) <= n_per_group) rows else sample(rows, as.integer(n_per_group))
    }), use.names = FALSE)
    data[sort(idx), , drop = FALSE]
  }
  d <- make_df()
  d$fac <- factor(d$specialty, levels = c("Uro", "Zzz", "Derm", "Oto"))
  for (s in 1:5) for (col in c("specialty", "fac", "region")) {
    new <- mysterycall_stratified_sample(d, col, 30L, seed = s)
    expect_identical(new$id, original(d, col, 30L, seed = s)$id)
  }
  set.seed(9); a <- mysterycall_stratified_sample(d, "specialty", 30L)
  set.seed(9); b <- original(d, "specialty", 30L)
  expect_identical(a$id, b$id)
})

test_that("multiple strata columns sample within each combination", {
  out <- mysterycall_stratified_sample(make_df(), c("specialty", "region"), 25L, seed = 1)
  tab <- table(out$specialty, out$region)
  expect_true(all(tab == 25L))
  expect_identical(nrow(attr(out, "shortfall")), 0L)
})

test_that("shortfall: small strata returned whole, not topped up, and recorded", {
  out <- mysterycall_stratified_sample(make_df(), c("specialty", "region"), 40L, seed = 1)
  tab <- table(out$specialty, out$region)
  expect_identical(as.integer(tab["Derm", ]), c(30L, 30L))
  expect_identical(as.integer(tab["Oto", ]), c(40L, 40L))
  sf <- attr(out, "shortfall")
  expect_identical(sf$specialty, c("Derm", "Derm"))
  expect_setequal(sf$region, c("East", "West"))
  expect_identical(sf$available, c(30L, 30L))
  expect_identical(sf$requested, c(40L, 40L))
})

test_that("labels that would collide when pasted are different strata", {
  d <- data.frame(a = c("x.y", "x.y", "x", "x"), b = c("z", "z", "y.z", "y.z"), id = 1:4)
  out <- mysterycall_stratified_sample(d, c("a", "b"), 1L, seed = 1)
  expect_identical(nrow(out), 2L)
})

test_that("dedup_col keeps one row per id, chosen at random, NA ids kept", {
  d <- make_df()
  out <- mysterycall_stratified_sample(d, "specialty", 1000L, seed = 1, dedup_col = "npi")
  expect_false(anyDuplicated(out$npi) > 0)
  expect_identical(nrow(out), 200L)
  picks <- vapply(1:20, function(s) {
    o <- mysterycall_stratified_sample(d, "specialty", 1000L, seed = s, dedup_col = "npi")
    o$id[o$npi == 1]
  }, integer(1))
  expect_true(length(unique(picks)) > 1L)
  d$npi[1:5] <- NA
  out <- mysterycall_stratified_sample(d, "specialty", 1000L, seed = 1, dedup_col = "npi")
  expect_true(all(1:5 %in% out$id))
})

test_that("sampling does not prefer rows with non-missing auxiliaries", {
  d <- make_df()
  share <- mean(vapply(1:200, function(s) {
    o <- mysterycall_stratified_sample(d, "specialty", 10L, seed = s)
    mean(is.na(o$aux))
  }, numeric(1)))
  expect_gt(share, 0.42)
  expect_lt(share, 0.58)
})

test_that("seed is reproducible and restores the caller RNG", {
  d <- make_df()
  set.seed(11); before <- .Random.seed
  a <- mysterycall_stratified_sample(d, c("specialty", "region"), 10L, seed = 3, dedup_col = "npi")
  expect_identical(.Random.seed, before)
  b <- mysterycall_stratified_sample(d, c("specialty", "region"), 10L, seed = 3, dedup_col = "npi")
  expect_identical(a, b)
})

test_that("rows with NA strata are dropped with a warning", {
  d <- make_df(); d$region[1:3] <- NA
  expect_warning(out <- mysterycall_stratified_sample(d, c("specialty", "region"), 500L, seed = 1),
                 "3 row")
  expect_false(any(1:3 %in% out$id))
  expect_identical(nrow(out), 237L)
})

test_that("output keeps original row order and columns", {
  out <- mysterycall_stratified_sample(make_df(), c("region", "specialty"), 7L, seed = 2)
  expect_false(is.unsorted(out$id))
  expect_identical(names(out), names(make_df()))
})

test_that("edge cases: one row, n larger than data, unicode strata", {
  d <- make_df()[1, ]
  out <- mysterycall_stratified_sample(d, "specialty", 5L, seed = 1)
  expect_identical(nrow(out), 1L)
  expect_identical(attr(out, "shortfall")$available, 1L)
  d <- make_df(); d$specialty <- ifelse(d$specialty == "Oto", "é", d$specialty)
  out <- mysterycall_stratified_sample(d, "specialty", 5L, seed = 1)
  expect_identical(nrow(out), 15L)
})

test_that("bad arguments are refused", {
  d <- make_df()
  expect_error(mysterycall_stratified_sample(d, c("specialty", "nope"), 5L), "not found")
  expect_error(mysterycall_stratified_sample(d, character(0), 5L), "not found")
  expect_error(mysterycall_stratified_sample(d, "specialty", 0), "positive")
  expect_error(mysterycall_stratified_sample(d, "specialty", NA), "positive")
  expect_error(mysterycall_stratified_sample(d, "specialty", 5L, dedup_col = "nope"))
  expect_error(mysterycall_stratified_sample(d, "specialty", 5L, dedup_col = c("npi", "id")))
  expect_error(mysterycall_stratified_sample(as.list(d), "specialty", 5L))
})
