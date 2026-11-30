# Find a grid path connecting two H3 cells

Given a starting H3 cell and a destination H3 cell, returns a
minimal-length contiguous path of cells between them (inclusive).

## Usage

``` r
ddbh3_grid_path_cells(
  x,
  h3start = "h3string",
  h3end,
  new_column = "h3path",
  nested = FALSE,
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)
```

## Arguments

- x:

  Input data. One of:

  `duckspatial_df`

  :   A lazy spatial data frame via dbplyr.

  `sf`

  :   A spatial data frame.

  `tbl_lazy`

  :   A lazy data frame from dbplyr.

  `data.frame`

  :   A standard R data frame.

  character string

  :   A table or view name in `conn`.

  character vector

  :   A vector of values to operate on in vectorized mode (requires
      `conn = NULL`).

- h3start:

  The name of a column in `x` containing the H3 strings or H3 unsigned
  64-bit integers (`UBIGINT`). The path starts on this cell

- h3end:

  The name of a column in `x` containing the H3 strings or H3 unsigned
  64-bit integers (`UBIGINT`). It's the destination cell of the path

- new_column:

  Character. Name of the new column to be created. Defaults to
  `"h3path"`.

- nested:

  Logical. If `TRUE`, the result is returned as a list column (one row
  per input row). If `FALSE` (default), the list is unnested so each
  element occupies its own row (rows with an empty result are dropped).
  Ignored in vectorized mode, which always returns a list with one
  element per input index.

- conn:

  A connection object to a DuckDB database. Required when `x` is a table
  name. If `NULL` (the default), the connection of a lazy input
  (`tbl_lazy` or `duckspatial_df`) is used when there is one; otherwise
  the default connection from
  [`ddbh3_default_conn()`](https://cidree.github.io/duckh3/reference/ddbh3_default_conn.md)
  is used.

- name:

  A character string of length one specifying the name of the table to
  create in `conn`. Use `"schema.table"` to create it in a schema other
  than `main`. If `NULL` (the default), no table is written and the
  result is returned as described in the Value section.

- mode:

  Character. Controls the return type. Options:

  - `"duckspatial"` (default): Lazy spatial data frame backed by
    dbplyr/DuckDB

  - `"sf"`: Eagerly collected sf object (uses memory)

  Can be set globally via
  [`ddbs_options`](https://cidree.github.io/duckspatial/reference/ddbs_options.html)`(mode = "...")`
  or per-function via this argument. Per-function overrides global
  setting. It only applies when the output has a geometry column, and is
  ignored otherwise. In vectorized mode, `*_to_spatial()` and
  [`ddbh3_h3_to_points()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  return a `duckspatial_df` (`"duckspatial"`) or an `sf` (`"sf"`) with
  the indexes and their geometry.

- overwrite:

  Boolean. whether to overwrite the existing table if it exists.
  Defaults to `FALSE`. This argument is ignored when `name` is `NULL`.

- quiet:

  A logical value. If `TRUE`, suppresses any informational messages.
  Defaults to `FALSE`.

## Value

One of the following, depending on the inputs:

- `tbl_lazy`:

  If the output has no geometry, i.e. `x` is not spatial and the
  function adds a column. `mode` is ignored in this case.

- `duckspatial_df`:

  If the output has geometry (`x` is spatial, e.g. an `sf` or
  `duckspatial_df` object, or the function builds geometries, as
  `*_to_spatial()` and
  [`ddbh3_h3_to_points()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  do) and `mode = "duckspatial"` (default).

- `sf`:

  If the output has geometry and `mode = "sf"`.

- `TRUE` (invisibly):

  If `name` is provided, a table is created in the connection and `TRUE`
  is returned invisibly.

- vector:

  If `x` is a vector of indexes (character, or
  [`bit64::integer64`](https://bit64.r-lib.org/reference/bit64-package.html))
  and `conn = NULL`, the function operates in vectorized mode, returning
  a vector (or a list, for functions returning several cells per index)
  of the same length as `x`. Not every function has a vectorized mode.
  The `*_to_spatial()` functions and
  [`ddbh3_h3_to_points()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  follow `mode` instead: a `duckspatial_df` (`mode = "duckspatial"`) or
  an `sf` (`mode = "sf"`), both with the indexes and their geometry in
  EPSG:4326, one row per element of `x`.

## Examples

``` r
## Load packages
library(duckh3)
library(duckspatial)
ddbh3_default_conn(threads = 1)

## Create a data frame with the start and end of the path
h3_tbl <- data.frame(
  h3start = "883923059bfffff",
  h3end   = "883923d04dfffff"
)

## Get the cells of the path between them
h3path_tbl <- ddbh3_grid_path_cells(
  h3_tbl,
  h3start = "h3start",
  h3end = "h3end"
)

## Convert path to spatial
h3path_sf <- ddbh3_h3_to_spatial(h3path_tbl, "h3path") |>
  ddbs_collect()

## Convert start and end to spatial
start_sf <- ddbh3_h3_to_spatial(h3_tbl, "h3start") |>
  ddbs_collect()

end_sf <- ddbh3_h3_to_spatial(h3_tbl, "h3end") |>
  ddbs_collect()

## Visualize the path
if (requireNamespace("sf", quietly = TRUE)) {
  plot(sf::st_geometry(h3path_sf))
  plot(sf::st_geometry(start_sf), add = TRUE, col = "red")
  plot(sf::st_geometry(end_sf), add = TRUE, col = "blue")
}
```
