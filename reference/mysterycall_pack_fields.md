# Pack several fields into one string that unpacks exactly

Joining fields with `", "` and splitting on `","` breaks as soon as a
value contains a comma (`"Smith, MD"`). `mysterycall_pack_fields()`
escapes the characters `%`, `;`, `,`, carriage return and newline as
`%XX` codes and joins fields with `;`, marking `NA` as `%NA`, so
`mysterycall_unpack_fields()` returns exactly the original values for
any content, including empty strings and non-ASCII text.

## Usage

``` r
mysterycall_pack_fields(df, cols)

mysterycall_unpack_fields(x, cols)
```

## Arguments

- df:

  A data frame.

- cols:

  Character vector of columns to pack. Values are converted with
  [`as.character()`](https://rdrr.io/r/base/character.html).

- x:

  Character vector produced by `mysterycall_pack_fields()`.

## Value

`mysterycall_pack_fields()`: a character vector, one element per row.
`mysterycall_unpack_fields()`: a data frame of character columns named
`cols`; an element with the wrong number of fields is an error.

## Examples

``` r
d <- data.frame(name = "Smith, MD", note = "said \"no\"; call back")
p <- mysterycall_pack_fields(d, c("name", "note"))
identical(mysterycall_unpack_fields(p, c("name", "note")), d)
#> [1] TRUE
```
