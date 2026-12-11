# Validate datasets against a YAML row contract

A column dictionary says what each column means. It cannot say anything
about rows: how many there should be, which values must be unique, that
every matched pair holds exactly one row per arm, that the planned call
slots cover `1..n` exactly once, or that two files describe the same
people. Those are the invariants that carry a mystery-caller design. A
calling sheet that silently gained a row, a pair that lost its control,
or a record ID issued twice is not a column-level defect, and each one
quietly changes what the study is.

## Usage

``` r
mysterycall_validate_row_contract(contract, root = ".", data = NULL)
```

## Arguments

- contract:

  Path to a YAML contract (needs the yaml package) or the equivalent
  nested list.

- root:

  Directory that relative `path` entries are resolved against. Default
  `"."`.

- data:

  Optional named list of data frames, keyed by dataset name. A supplied
  data frame is used instead of reading that dataset's `path`.

## Value

A data frame with columns `dataset` and `violation`, one row per
violation. Zero rows means the contract holds.

## Details

The contract is a YAML file (or the equivalent list) with a `datasets`
block, one entry per dataset, and an optional `cross_dataset` block.

Every column is compared as character after converting, so `"7"` and `7`
are the same value; CSV files are read with all columns as character and
a literal `"NA"` kept as a value, because blankness is tested
explicitly. Values are trimmed of surrounding whitespace for the
`domains` and cross-dataset checks.

## Rules

Each dataset entry has a `path` (CSV, relative to `root`) unless the
data frame is supplied through `data`, plus any of:

- `rows`:

  Exact row count.

- `unique`:

  Columns whose values must not repeat.

- `non_empty`:

  Columns with no `NA` or blank values.

- `domains`:

  Map of column to allowed values.

- `group_size`:

  `column` and `size`: every group has exactly `size` rows.

- `balanced_groups`:

  `group` and `arm`: every group holds exactly one row per arm value
  (the invariant that makes a matched pair a pair).

- `id_coverage`:

  `columns` and `max`: the values of the named columns, pooled, are the
  integers `1..max` exactly once each.

- `columns_differ`:

  Two columns that must differ on every row (for example the first and
  second insurance arm of a crossover).

- `complete_form`:

  `dictionary` (path to a REDCap data dictionary CSV) and `form_column`
  (default `"Form Name"`): every `*_complete` column must name a form in
  that dictionary. REDCap silently ignores a completion column for a
  form it does not have.

Each `cross_dataset` entry has `left` and `right`, each with `dataset`
(a name from `datasets`) or `path`, and `column`; the two key sets must
be identical.

A rule that cannot be evaluated (missing column, unreadable file) is
reported as a violation rather than skipped, and an unknown rule name is
an error, because a silently skipped rule is a green check that means
nothing.

## Examples

``` r
sheet <- data.frame(
  npi  = c("1", "2", "3", "4"),
  pair = c("p1", "p1", "p2", "p2"),
  arm  = c("PE", "Non-PE", "PE", "PE")
)
contract <- list(datasets = list(sheet = list(
  rows = 4, unique = "npi",
  balanced_groups = list(group = "pair", arm = "arm")
)))
mysterycall_validate_row_contract(contract, data = list(sheet = sheet))
#>   dataset                                                            violation
#> 1   sheet 1 group(s) in 'pair' do not hold exactly one row per 'arm' (e.g. p2)
```
