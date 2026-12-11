# mysterycall_validate_row_contract()

vrc <- mysterycall_validate_row_contract

sheet <- data.frame(
  npi  = c("1", "2", "3", "4"),
  pair = c("p1", "p1", "p2", "p2"),
  arm  = c("PE", "Non-PE", "PE", "Non-PE"),
  first_arm  = c("Medicaid", "BCBS", "Medicaid", "BCBS"),
  second_arm = c("BCBS", "Medicaid", "BCBS", "Medicaid"),
  id1 = c(1, 2, 3, 4),
  id2 = c(5, 6, 7, 8),
  stringsAsFactors = FALSE
)
one <- function(spec, df = sheet) {
  vrc(list(datasets = list(s = spec)), data = list(s = df))
}

test_that("a satisfied contract returns zero rows with the right columns", {
  v <- one(list(rows = 4, unique = "npi", non_empty = c("npi", "pair"),
                domains = list(arm = c("PE", "Non-PE")),
                group_size = list(column = "pair", size = 2),
                balanced_groups = list(group = "pair", arm = "arm"),
                id_coverage = list(columns = c("id1", "id2"), max = 8),
                columns_differ = c("first_arm", "second_arm")))
  expect_s3_class(v, "data.frame")
  expect_identical(nrow(v), 0L)
  expect_named(v, c("dataset", "violation"))
  expect_type(v$violation, "character")
})

# ---- rows -----------------------------------------------------------------------

test_that("rows: exact count required", {
  expect_identical(nrow(one(list(rows = 4))), 0L)
  v <- one(list(rows = 5))
  expect_identical(v$violation, "row count is 4, contract says 5")
  expect_identical(v$dataset, "s")
  expect_identical(one(list(rows = 3))$violation, "row count is 4, contract says 3")
})

test_that("rows: a zero-row data frame against rows = 0 passes", {
  expect_identical(nrow(one(list(rows = 0), sheet[0, ])), 0L)
  expect_identical(one(list(rows = 1), sheet[0, ])$violation, "row count is 0, contract says 1")
})

# ---- unique ---------------------------------------------------------------------

test_that("unique: duplicates are counted per column", {
  df <- sheet; df$npi[2] <- "1"; df$npi[3] <- "1"
  expect_identical(one(list(unique = "npi"), df)$violation, "'npi' has 2 duplicate value(s)")
  v <- one(list(unique = c("npi", "pair")), df)
  expect_identical(v$violation, c("'npi' has 2 duplicate value(s)",
                                  "'pair' has 2 duplicate value(s)"))
})

test_that("unique: numeric and character spellings of a value collide", {
  df <- sheet; df$npi <- c("7", "8", "9", "10")
  df2 <- data.frame(npi = c(7, 7))
  expect_identical(nrow(one(list(unique = "npi"), df)), 0L)
  expect_identical(one(list(unique = "npi"), df2)$violation, "'npi' has 1 duplicate value(s)")
})

test_that("unique: a missing column is reported, not skipped", {
  expect_identical(one(list(unique = "nope"))$violation, "unique: no column(s) nope")
})

test_that("unique: case and whitespace variants are distinct values", {
  df <- data.frame(k = c("a", "A", "a "))
  expect_identical(nrow(one(list(unique = "k"), df)), 0L)
})

# ---- non_empty ------------------------------------------------------------------

test_that("non_empty: NA, empty and whitespace-only are blank", {
  df <- sheet; df$pair <- c(NA, "", "   ", "p2")
  expect_identical(one(list(non_empty = "pair"), df)$violation, "'pair' is blank in 3 row(s)")
})

test_that("non_empty: the literal string 'NA' is a value, not blank", {
  df <- sheet; df$pair <- "NA"
  expect_identical(nrow(one(list(non_empty = "pair"), df)), 0L)
})

test_that("non_empty: missing column reported", {
  expect_identical(one(list(non_empty = c("npi", "zzz")))$violation,
                   "non_empty: no column(s) zzz")
})

# ---- domains --------------------------------------------------------------------

test_that("domains: out-of-domain values listed; trimmed values allowed", {
  df <- sheet; df$arm <- c("PE", " Non-PE ", "pe", "Other")
  v <- one(list(domains = list(arm = c("PE", "Non-PE"))), df)
  expect_identical(v$violation, "'arm' has value(s) outside its domain: pe, Other")
})

test_that("domains: NA is outside a domain that does not list it", {
  df <- sheet; df$arm[1] <- NA
  expect_match(one(list(domains = list(arm = c("PE", "Non-PE"))), df)$violation, "NA")
})

test_that("domains: numeric domains compare as character", {
  df <- data.frame(code = c(1, 2, 3))
  expect_identical(nrow(one(list(domains = list(code = 1:3)), df)), 0L)
  expect_match(one(list(domains = list(code = 1:2)), df)$violation, "outside its domain: 3")
})

test_that("domains: factor columns are compared by label", {
  df <- data.frame(arm = factor(c("PE", "Non-PE")))
  expect_identical(nrow(one(list(domains = list(arm = c("PE", "Non-PE"))), df)), 0L)
})

test_that("domains: unicode values compare exactly", {
  df <- data.frame(city = c("San José", "Bogotá"))
  expect_identical(nrow(one(list(domains = list(city = c("San José", "Bogotá"))), df)), 0L)
  expect_match(one(list(domains = list(city = "San Jose")), df)$violation, "outside its domain")
})

test_that("domains: missing column reported", {
  expect_identical(one(list(domains = list(zz = "a")))$violation, "domains: no column(s) zz")
})

# ---- group_size -----------------------------------------------------------------

test_that("group_size: wrong-size groups named", {
  df <- rbind(sheet, sheet[1, ])
  v <- one(list(group_size = list(column = "pair", size = 2)), df)
  expect_identical(v$violation, "1 group(s) in 'pair' are not size 2 (e.g. p1)")
})

test_that("group_size: NA forms its own group and is flagged", {
  df <- sheet; df$pair[4] <- NA
  v <- one(list(group_size = list(column = "pair", size = 2)), df)
  expect_match(v$violation, "^2 group\\(s\\)")
})

test_that("group_size: incomplete spec and missing column reported", {
  expect_identical(one(list(group_size = list(column = "pair")))$violation,
                   "group_size: needs `column` and `size`")
  expect_identical(one(list(group_size = list(column = "zz", size = 2)))$violation,
                   "group_size: no column(s) zz")
})

# ---- balanced_groups ------------------------------------------------------------

test_that("balanced_groups: a pair with two PE members fails", {
  df <- sheet; df$arm[2] <- "PE"
  v <- one(list(balanced_groups = list(group = "pair", arm = "arm")), df)
  expect_identical(v$violation,
                   "1 group(s) in 'pair' do not hold exactly one row per 'arm' (e.g. p1)")
})

test_that("balanced_groups: a pair missing its control fails", {
  df <- sheet[-4, ]
  v <- one(list(balanced_groups = list(group = "pair", arm = "arm")), df)
  expect_match(v$violation, "e\\.g\\. p2")
})

test_that("balanced_groups: a third arm level unbalances every group lacking it", {
  df <- rbind(sheet, data.frame(npi = "5", pair = "p3", arm = "Other", first_arm = "a",
                                second_arm = "b", id1 = 9, id2 = 10))
  v <- one(list(balanced_groups = list(group = "pair", arm = "arm")), df)
  expect_match(v$violation, "^3 group\\(s\\)")
})

test_that("balanced_groups: missing columns and incomplete spec reported", {
  expect_identical(one(list(balanced_groups = list(group = "pair", arm = "zz")))$violation,
                   "balanced_groups: no column(s) zz")
  expect_identical(one(list(balanced_groups = list(group = "pair")))$violation,
                   "balanced_groups: needs `group` and `arm`")
})

# ---- id_coverage ----------------------------------------------------------------

test_that("id_coverage: duplicates and gaps both reported", {
  df <- sheet; df$id2[4] <- 1
  v <- one(list(id_coverage = list(columns = c("id1", "id2"), max = 8)), df)
  expect_identical(v$violation, c("id_coverage: 1 duplicate id(s)",
                                  "id_coverage: 1 id(s) never issued"))
})

test_that("id_coverage: too few ids for the range", {
  v <- one(list(id_coverage = list(columns = "id1", max = 8)))
  expect_identical(v$violation, c("id_coverage: 4 ids for a range of 8",
                                  "id_coverage: 4 id(s) never issued"))
})

test_that("id_coverage: an id outside 1..max is reported", {
  df <- sheet; df$id2[4] <- 99
  v <- one(list(id_coverage = list(columns = c("id1", "id2"), max = 8)), df)
  expect_true("id_coverage: 1 id(s) outside 1..8" %in% v$violation)
  expect_true("id_coverage: 1 id(s) never issued" %in% v$violation)
})

test_that("id_coverage: zero and negative ids are outside the range", {
  df <- data.frame(id = c(0, 1, 2))
  v <- one(list(id_coverage = list(columns = "id", max = 3)), df)
  expect_true("id_coverage: 1 id(s) outside 1..3" %in% v$violation)
})

test_that("id_coverage: non-integer, text, and blank ids are refused", {
  for (bad in list(c(1, 2.5), c("1", "x"), c("1", ""), c("1", NA))) {
    df <- data.frame(id = bad, stringsAsFactors = FALSE)
    expect_identical(one(list(id_coverage = list(columns = "id", max = 2)), df)$violation,
                     "id_coverage: non-integer or blank id present", info = paste(bad))
  }
})

test_that("id_coverage: whitespace-padded and '2.0' ids are accepted", {
  df <- data.frame(id = c(" 1 ", "2.0"), stringsAsFactors = FALSE)
  expect_identical(nrow(one(list(id_coverage = list(columns = "id", max = 2)), df)), 0L)
})

test_that("id_coverage: order does not matter", {
  df <- data.frame(id = c(3, 1, 2))
  expect_identical(nrow(one(list(id_coverage = list(columns = "id", max = 3)), df)), 0L)
})

test_that("id_coverage: missing column and incomplete spec reported", {
  expect_identical(one(list(id_coverage = list(columns = "zz", max = 2)))$violation,
                   "id_coverage: no column(s) zz")
  expect_identical(one(list(id_coverage = list(columns = "id1")))$violation,
                   "id_coverage: needs `columns` and `max`")
})

# ---- columns_differ -------------------------------------------------------------

test_that("columns_differ: equal rows counted", {
  df <- sheet; df$second_arm[1:2] <- df$first_arm[1:2]
  expect_identical(one(list(columns_differ = c("first_arm", "second_arm")), df)$violation,
                   "'first_arm' equals 'second_arm' in 2 row(s)")
})

test_that("columns_differ: NA rows neither error nor count", {
  df <- sheet; df$second_arm[1] <- NA
  expect_identical(nrow(one(list(columns_differ = c("first_arm", "second_arm")), df)), 0L)
  df$second_arm[2] <- df$first_arm[2]
  expect_match(one(list(columns_differ = c("first_arm", "second_arm")), df)$violation, "in 1 row")
})

test_that("columns_differ: needs exactly two columns; missing reported", {
  expect_identical(one(list(columns_differ = "first_arm"))$violation,
                   "columns_differ: needs exactly two columns")
  expect_identical(one(list(columns_differ = c("first_arm", "zz")))$violation,
                   "columns_differ: no column(s) zz")
})

# ---- engine ---------------------------------------------------------------------

test_that("unknown rule names are an error that names them", {
  expect_error(one(list(rows = 4, uniqe = "npi")), "unknown rule\\(s\\): uniqe")
})

test_that("a contract with neither block is an error", {
  expect_error(vrc(list(version = 1)), "neither")
})

test_that("multiple violations accumulate across datasets in order", {
  v <- vrc(list(datasets = list(a = list(rows = 1), b = list(rows = 2))),
           data = list(a = sheet, b = sheet))
  expect_identical(v$dataset, c("a", "b"))
  expect_identical(nrow(v), 2L)
})

test_that("a dataset with no data and no path is reported", {
  v <- vrc(list(datasets = list(x = list(rows = 1))))
  expect_identical(v$violation, "no data supplied and no path for 'x'")
})

test_that("a missing file is reported", {
  v <- vrc(list(datasets = list(x = list(path = "nope.csv", rows = 1))), root = tempdir())
  expect_identical(v$violation, "file not found: nope.csv")
})

test_that("CSV files are read as character with literal NA kept", {
  d <- tempfile(); dir.create(d)
  writeLines(c("id,flag", "01,NA", "02,x"), file.path(d, "f.csv"))
  v <- vrc(list(datasets = list(f = list(path = "f.csv", rows = 2, non_empty = "flag",
                                         domains = list(id = c("01", "02"))))), root = d)
  expect_identical(nrow(v), 0L)
})

test_that("supplied data overrides the path", {
  v <- vrc(list(datasets = list(s = list(path = "nope.csv", rows = 4))), data = list(s = sheet))
  expect_identical(nrow(v), 0L)
})

test_that("idempotent: same input, same output", {
  spec <- list(rows = 9, unique = "pair")
  expect_identical(one(spec), one(spec))
})

test_that("arguments are validated", {
  expect_error(vrc(1))
  expect_error(vrc(file.path(tempdir(), "absent.yml")))
  expect_error(vrc(list(datasets = list()), root = c("a", "b")))
  expect_error(vrc(list(datasets = list(s = list())), data = list(s = 1)))
  expect_error(vrc(list(datasets = list(s = list())), data = list(sheet)))
})

# ---- cross_dataset --------------------------------------------------------------

test_that("cross_dataset by dataset name: equal key sets pass, trimmed", {
  other <- data.frame(NPI = c(" 1", "2 ", "3", "4", "4"))
  v <- vrc(list(datasets = list(a = list(), b = list()),
                cross_dataset = list(ab = list(left = list(dataset = "a", column = "npi"),
                                               right = list(dataset = "b", column = "NPI")))),
           data = list(a = sheet, b = other))
  expect_identical(nrow(v), 0L)
})

test_that("cross_dataset: disagreement counts each side", {
  other <- data.frame(NPI = c("1", "2", "9"))
  v <- vrc(list(datasets = list(a = list(), b = list()),
                cross_dataset = list(ab = list(left = list(dataset = "a", column = "npi"),
                                               right = list(dataset = "b", column = "NPI")))),
           data = list(a = sheet, b = other))
  expect_identical(v$dataset, "ab")
  expect_match(v$violation, "2 only in left, 1 only in right")
})

test_that("cross_dataset by path", {
  d <- tempfile(); dir.create(d)
  writeLines(c("k", "a", "b"), file.path(d, "l.csv"))
  writeLines(c("k", "b", "a"), file.path(d, "r.csv"))
  writeLines(c("k", "a"), file.path(d, "r2.csv"))
  ok <- vrc(list(cross_dataset = list(x = list(left = list(path = "l.csv", column = "k"),
                                                right = list(path = "r.csv", column = "k")))),
            root = d)
  expect_identical(nrow(ok), 0L)
  bad <- vrc(list(cross_dataset = list(x = list(left = list(path = "l.csv", column = "k"),
                                                 right = list(path = "r2.csv", column = "k")))),
             root = d)
  expect_match(bad$violation, "1 only in left, 0 only in right")
})

test_that("cross_dataset: missing pieces are reported", {
  v <- vrc(list(datasets = list(a = list()),
                cross_dataset = list(
                  nocol = list(left = list(dataset = "a"), right = list(dataset = "a", column = "npi")),
                  badcol = list(left = list(dataset = "a", column = "zz"),
                                right = list(dataset = "a", column = "npi")),
                  nods = list(left = list(dataset = "ghost", column = "npi"),
                              right = list(dataset = "a", column = "npi")),
                  nofile = list(left = list(path = "absent.csv", column = "k"),
                                right = list(dataset = "a", column = "npi")))),
           data = list(a = sheet), root = tempdir())
  expect_identical(v$violation, c("key_agreement: a side has no `column`",
                                  "key_agreement: no column 'zz'",
                                  "key_agreement: dataset 'ghost' is not available",
                                  "file not found: absent.csv"))
})

# ---- YAML input -----------------------------------------------------------------

test_that("a YAML contract file is read and enforced", {
  skip_if_not_installed("yaml")
  d <- tempfile(); dir.create(d)
  utils::write.csv(sheet, file.path(d, "sheet.csv"), row.names = FALSE)
  y <- file.path(d, "contract.yml")
  writeLines(c(
    "datasets:",
    "  sheet:",
    "    path: sheet.csv",
    "    rows: 4",
    "    unique: [npi]",
    "    balanced_groups:",
    "      group: pair",
    "      arm: arm",
    "    id_coverage:",
    "      columns: [id1, id2]",
    "      max: 8"
  ), y)
  expect_identical(nrow(vrc(y, root = d)), 0L)
  writeLines(sub("rows: 4", "rows: 5", readLines(y)), y)
  expect_identical(vrc(y, root = d)$violation, "row count is 4, contract says 5")
})

# ---- complete_form --------------------------------------------------------------

test_that("complete_form: a completion column must name a dictionary form", {
  d <- tempfile(); dir.create(d)
  utils::write.csv(data.frame(`Variable / Field Name` = c("a", "b"),
                              `Form Name` = c("call_log", "call_log"), check.names = FALSE),
                   file.path(d, "dict.csv"), row.names = FALSE)
  good <- data.frame(record_id = 1, call_log_complete = 2)
  bad  <- data.frame(record_id = 1, calls_complete = 2)
  spec <- list(complete_form = list(dictionary = "dict.csv"))
  expect_identical(nrow(vrc(list(datasets = list(s = spec)), root = d, data = list(s = good))), 0L)
  v <- vrc(list(datasets = list(s = spec)), root = d, data = list(s = bad))
  expect_match(v$violation, "names form 'calls'.*forms: call_log")
})

test_that("complete_form: absent completion column, dictionary, or form column reported", {
  d <- tempfile(); dir.create(d)
  utils::write.csv(data.frame(Form = "x"), file.path(d, "dict.csv"), row.names = FALSE)
  df <- data.frame(x_complete = 1)
  expect_identical(one(list(complete_form = list(dictionary = "dict.csv")),
                       data.frame(a = 1))$violation,
                   "complete_form: no *_complete column present")
  expect_identical(one(list(complete_form = list()), df)$violation,
                   "complete_form: needs `dictionary`")
  v <- vrc(list(datasets = list(s = list(complete_form = list(dictionary = "none.csv")))),
           root = d, data = list(s = df))
  expect_identical(v$violation, "complete_form: dictionary not found: none.csv")
  v2 <- vrc(list(datasets = list(s = list(complete_form = list(dictionary = "dict.csv")))),
            root = d, data = list(s = df))
  expect_identical(v2$violation, "complete_form: dictionary has no column 'Form Name'")
  v3 <- vrc(list(datasets = list(s = list(complete_form = list(dictionary = "dict.csv",
                                                                form_column = "Form")))),
            root = d, data = list(s = df))
  expect_identical(nrow(v3), 0L)
})
