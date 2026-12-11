# Check that unit identifiers mean one physician each

Two identifier errors silently change a mixed model or a paired
analysis: a unit called twice in the same arm (a duplicated call), and a
name column that does not map one-to-one onto the unit ID. Clustering on
last name merges different physicians who share it; one NPI recorded
under two spellings splits one physician into two clusters.

## Usage

``` r
mysterycall_check_unit_ids(
  data,
  unit_col,
  name_col = NULL,
  arm_col = NULL,
  action = c("error", "report")
)
```

## Arguments

- data:

  A data frame, one row per call.

- unit_col:

  Character. The unit identifier (for example `"npi"`).

- name_col:

  Optional character. A name column that should map one-to-one onto
  `unit_col`. Names are compared after trimming, collapsing spaces and
  lower-casing.

- arm_col:

  Optional character. With an arm, a duplicate is a second row for the
  same unit and arm; without one, any repeated unit is a duplicate.

- action:

  `"error"` (default) stops when any problem is found; `"report"`
  returns the problems.

## Value

Invisibly, a data frame with `problem`, `n` and `examples`, one row per
problem found (zero rows when the identifiers are clean).

## Examples

``` r
d <- data.frame(npi = c("1", "2", "3"), last = c("Lee", "Lee", "Ng"))
mysterycall_check_unit_ids(d, "npi", name_col = "last", action = "report")
```
