# Row Contracts for Calling Sheets

## The problem

A column dictionary says what each column means. It cannot say anything
about rows: how many there should be, which values must be unique, that
every matched pair holds one physician per arm, that the planned call
slots cover 1 to *n* exactly once, or that two files describe the same
people.

Those row invariants carry the design. A calling sheet that silently
gained a row, a pair that lost its control, or a record ID issued twice
is not a column-level defect, and each one quietly changes what the
study is.

## A simulated calling sheet

Four matched pairs, one private-equity (PE) and one independent
physician each, two calls per physician:

``` r

sheet <- data.frame(
  npi  = c("1001", "1002", "1003", "1004", "1005", "1006", "1007", "1008"),
  pair = rep(c("p1", "p2", "p3", "p4"), each = 2),
  arm  = rep(c("PE", "Non-PE"), 4),
  first_record_id  = 1:8,
  second_record_id = 9:16,
  first_ins  = rep(c("Medicaid", "Commercial"), 4),
  second_ins = rep(c("Commercial", "Medicaid"), 4)
)
crosswalk <- data.frame(npi = sheet$npi)
```

## The contract

The contract is a nested list, or the same structure in a YAML file:

``` r

contract <- list(
  datasets = list(
    sheet = list(
      rows = 8,
      unique = "npi",
      non_empty = c("npi", "pair", "arm"),
      domains = list(arm = c("PE", "Non-PE")),
      group_size = list(column = "pair", size = 2),
      balanced_groups = list(group = "pair", arm = "arm"),
      id_coverage = list(columns = c("first_record_id", "second_record_id"),
                         max = 16),
      columns_differ = c("first_ins", "second_ins")
    ),
    crosswalk = list(unique = "npi")
  ),
  cross_dataset = list(
    sheet_vs_crosswalk = list(left  = list(dataset = "sheet", column = "npi"),
                              right = list(dataset = "crosswalk", column = "npi"))
  )
)
mysterycall_validate_row_contract(contract,
                                  data = list(sheet = sheet, crosswalk = crosswalk))
#> [1] dataset   violation
#> <0 rows> (or 0-length row.names)
```

Zero rows: every invariant holds.

## Breaking it

Now simulate three ordinary editing accidents: pair `p2` loses its
control to a second PE physician, a record ID is typed twice, and the
crosswalk misses a physician.

``` r

bad <- sheet
bad$arm[4] <- "PE"
bad$second_record_id[8] <- 15
mysterycall_validate_row_contract(
  contract, data = list(sheet = bad, crosswalk = crosswalk[-8, , drop = FALSE])
)
#>              dataset
#> 1              sheet
#> 2              sheet
#> 3              sheet
#> 4 sheet_vs_crosswalk
#>                                                              violation
#> 1 1 group(s) in 'pair' do not hold exactly one row per 'arm' (e.g. p2)
#> 2                                       id_coverage: 1 duplicate id(s)
#> 3                                    id_coverage: 1 id(s) never issued
#> 4       key sets disagree: 1 only in left, 0 only in right (e.g. 1008)
```

## Reading the output

One row per violation, named by dataset. `balanced_groups` names the
pair that no longer holds one row per arm; `id_coverage` reports the
duplicate and the slot that was never issued (a double-booked call and a
planned call with no slot); the cross-dataset check reports how many
keys sit on only one side. None of these would fail a column check.

## From YAML

In a project the contract lives next to the data, and `path` entries are
read as CSV relative to `root`. Reading YAML needs the **yaml** package.

``` r

if (requireNamespace("yaml", quietly = TRUE)) {
  dir <- tempfile(); dir.create(dir)
  utils::write.csv(sheet, file.path(dir, "sheet.csv"), row.names = FALSE)
  writeLines(c(
    "datasets:",
    "  sheet:",
    "    path: sheet.csv",
    "    rows: 8",
    "    unique: [npi]",
    "    balanced_groups: {group: pair, arm: arm}"
  ), file.path(dir, "row_contract.yml"))
  mysterycall_validate_row_contract(file.path(dir, "row_contract.yml"), root = dir)
}
#> [1] dataset   violation
#> <0 rows> (or 0-length row.names)
```

## Pitfalls

- **Write rules from the data, not from the design document.** Verify an
  invariant holds before adding it, or CI turns red on a true artifact
  (two physicians can share a name; two can share a practice line).
- **An unknown rule name is an error**, so a typo such as `uniqe` cannot
  pass silently. A rule that cannot be evaluated (missing column,
  missing file) is reported as a violation, never skipped.
- Values are compared as character, so `7` and `"7"` are the same ID.
